import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

import '../../../core/l10n/l10n_context.dart';
import '../../../core/network/api_failure.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import 'own_content_provider.dart';
import '../../subscriptions/domain/storage_quota_error.dart';
import '../../subscriptions/presentation/providers/subscription_providers.dart';
import '../../subscriptions/presentation/storage_quota_handler.dart';
import '../../../core/widgets/cavallo_app_bar.dart';

/// Part P-044 scope: `lib/features/content/presentation/
/// reel_form_screen.dart` - the Reel creation form (caption + required
/// video), calling `OwnContentNotifier.createReel` (STEP 4 of this
/// part) - always a multipart request, since `content.models.Reel.video`
/// is REQUIRED (no `null=True`/`blank=True`, unlike `Post.image`) and
/// `content.serializers.ReelSerializer.validate_video` always runs.
///
/// Create-only, same reasoning as `PostFormScreen` - this part's spec
/// asks only for creation screens, and `ReelDetailView`'s PATCH (Part
/// P-042) has no Flutter caller in this part's scope either.
///
/// ### Upload UX pattern - reused/adapted from `ProductFormScreen`
/// (Part P-033), per this part's own spec, adapted for video:
/// * `image_picker`'s `pickVideo(source: ImageSource.gallery)` - the
///   same package already used for Post's/Product's image picking,
///   just its video-picking method instead of `pickImage`. No new
///   dependency added.
/// * The picked video gets a real inline preview (tap to play/pause,
///   looping, muted) built on `video_player` - the same package the Reel
///   viewer uses - plus the file size. If the preview cannot be created on a
///   device it falls back to a static "video selected" box; uploading is
///   never blocked by the preview.
/// * Large uploads can take minutes: `ReelRepositoryImpl.createReel` uses long
///   per-request timeouts and this screen shows an "uploading" hint.
/// * A Reel has no "existing video" branch to preview either
///   (create-only, same as Post) - the preview only ever has the two
///   states just described (none picked yet / one picked).
/// * Field-level backend errors read from a [ValidationFailure]'s
///   `fields` map, keyed by `content.serializers.ReelSerializer`'s own
///   field names (`caption`, `video`) - same `switch (failure)` shape
///   as `PostFormScreen._submit`'s catch block. A missing video is
///   additionally caught client-side, before ever calling the
///   repository - see [_submit]'s own guard, since `video` has no
///   [TextEditingController]/[FormField] for `Form.validate()` to run
///   against the way [AppTextField]'s caption does.
///
/// ### Navigation - same deliberate, flagged choice as
/// `PostFormScreen`/`ProductFormScreen`
///
/// No `RouteNames` dependency (STEP 8 of this part wires the route
/// in). On success, calls `Navigator.of(context).pop(true)`;
/// `ContentListScreen`'s `onCreateReel` callback (Part P-044 STEP 5)
/// is the seam that will eventually push this screen.
///
/// ### Why the created Reel doesn't need to be polled from here
///
/// A successful `createReel` returns the raw, just-uploaded Reel
/// (`processing_status: "uploaded"`) - this screen pops immediately
/// after that, on success, without waiting for transcoding.
/// `ContentListScreen`'s own polling (Part P-044 STEP 5, already
/// implemented) is what observes the status progress to `"ready"` once
/// the user is back on that screen - this file has no polling logic of
/// its own.
class ReelFormScreen extends ConsumerStatefulWidget {
  const ReelFormScreen({super.key});

  @override
  ConsumerState<ReelFormScreen> createState() => _ReelFormScreenState();
}

class _ReelFormScreenState extends ConsumerState<ReelFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _captionController = TextEditingController();

  File? _videoFile;
  int? _videoBytes;
  bool _isSubmitting = false;

  /// Backend-driven, field-specific error text - same convention as
  /// `PostFormScreen`'s own `_captionError`/`_imageError` pair, keyed
  /// by `ReelSerializer`'s field names (`caption`, `video`).
  String? _captionError;

  /// Covers BOTH a backend-reported `video` validation error (e.g. an
  /// unsupported format/oversized file, from `ReelSerializer.
  /// validate_video`) AND the purely local "you haven't picked a video
  /// yet" case - shown in the same place either way, see
  /// [_buildVideoPicker].
  String? _videoError;

  /// Any failure that doesn't map onto a specific field above.
  String? _generalError;

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickVideo() async {
    final picked = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if (picked == null) return;
    final file = File(picked.path);
    int? bytes;
    try {
      bytes = await file.length();
    } catch (_) {
      bytes = null;
    }
    if (!mounted) return;
    setState(() {
      _videoFile = file;
      _videoBytes = bytes;
      _videoError = null;
    });
  }

  void _removeVideo() {
    setState(() {
      _videoFile = null;
      _videoBytes = null;
    });
  }

  String _formatSize(int bytes) {
    const mb = 1024 * 1024;
    if (bytes >= mb) return '${(bytes / mb).toStringAsFixed(1)} MB';
    return '${(bytes / 1024).toStringAsFixed(0)} KB';
  }

  Future<void> _submit() async {
    setState(() {
      _captionError = null;
      _videoError = null;
      _generalError = null;
    });

    final formValid = _formKey.currentState?.validate() ?? false;
    // `video` has no Form-registered field to carry this error the way
    // `AppTextField`'s `validator` does for `caption` - checked here,
    // explicitly, before ever calling the repository. See this class's
    // module docstring.
    final videoMissing = _videoFile == null;
    if (videoMissing) {
      setState(() => _videoError = context.l10n.reelVideoRequired);
    }
    if (!formValid || videoMissing) {
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      await ref
          .read(ownContentProvider.notifier)
          .createReel(
            caption: _captionController.text.trim(),
            videoFile: _videoFile!,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      final failure = switch (error) {
        DioException(error: final ApiFailure f) => f,
        ApiFailure() => error,
        _ => null,
      };
      if (!mounted) return;
      if (isStorageQuotaExceeded(failure)) {
        ref.invalidate(mySubscriptionProvider);
        await showStorageQuotaDialog(context, kind: StorageContentKind.content);
        return;
      }
      setState(() {
        if (failure == null) {
          _generalError = context.l10n.commonGenericError;
          return;
        }
        switch (failure) {
          case ValidationFailure(:final fields):
            _captionError = fields['caption']?.join(' ');
            _videoError = fields['video']?.join(' ');
            if (_captionError == null && _videoError == null) {
              _generalError = failure.message;
            }
          case AuthFailure() ||
              NetworkFailure() ||
              ServerFailure() ||
              UnknownFailure():
            _generalError = failure.message;
        }
      });
      _formKey.currentState?.validate();
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Widget _buildVideoPicker(BuildContext context) {
    final theme = Theme.of(context);
    const previewWidth = 160.0;
    const previewHeight = 240.0;

    Widget preview;
    final videoFile = _videoFile;
    if (videoFile != null) {
      preview = SizedBox(
        width: previewWidth,
        height: previewHeight,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: _PickedVideoPreview(
            key: ValueKey(videoFile.path),
            file: videoFile,
          ),
        ),
      );
    } else {
      preview = Container(
        width: previewWidth,
        height: previewHeight,
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.video_call_outlined),
      );
    }

    final bytes = _videoBytes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.contentFormVideoLabel),
        const SizedBox(height: 8),
        preview,
        if (videoFile != null) ...[
          const SizedBox(height: 6),
          Text(
            [
              videoFile.uri.pathSegments.last,
              if (bytes != null) _formatSize(bytes),
            ].join(' - '),
            style: theme.textTheme.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        const SizedBox(height: 8),
        Row(
          children: [
            TextButton.icon(
              key: const Key('reelForm_pickVideoButton'),
              onPressed: _isSubmitting ? null : _pickVideo,
              icon: const Icon(Icons.video_library_outlined),
              label: Text(
                _videoFile == null
                    ? context.l10n.contentFormChooseVideo
                    : context.l10n.contentFormChangeVideo,
              ),
            ),
            if (_videoFile != null)
              TextButton(
                key: const Key('reelForm_removeVideoButton'),
                onPressed: _isSubmitting ? null : _removeVideo,
                child: Text(context.l10n.commonRemove),
              ),
          ],
        ),
        if (_videoError != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              _videoError!,
              style: TextStyle(color: theme.colorScheme.error, fontSize: 12),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CavalloAppBar(title: Text(context.l10n.reelFormTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  key: const Key('reelForm_captionField'),
                  label: context.l10n.contentFormCaption,
                  controller: _captionController,
                  maxLines: 4,
                  validator: (value) {
                    if (_captionError != null) return _captionError;
                    if ((value ?? '').trim().isEmpty) {
                      return context.l10n.validationCaptionRequired;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                _buildVideoPicker(context),
                const SizedBox(height: 8),
                Text(
                  context.l10n.reelFormReviewNote,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                if (_isSubmitting) ...[
                  const SizedBox(height: 12),
                  Text(
                    context.l10n.reelFormUploading,
                    key: const Key('reelForm_uploadingHint'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                if (_generalError != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _generalError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                AppButton(
                  key: const Key('reelForm_submitButton'),
                  label: context.l10n.reelFormSubmit,
                  isLoading: _isSubmitting,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small looping, muted inline preview of the picked local video file.
/// Tap toggles play/pause. Falls back to a static "video selected" tile when
/// the platform cannot create the preview - it only ever affects this
/// preview, never the upload.
class _PickedVideoPreview extends StatefulWidget {
  const _PickedVideoPreview({super.key, required this.file});

  final File file;

  @override
  State<_PickedVideoPreview> createState() => _PickedVideoPreviewState();
}

class _PickedVideoPreviewState extends State<_PickedVideoPreview> {
  VideoPlayerController? _controller;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final controller = VideoPlayerController.file(widget.file);
    _controller = controller;
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      if (!mounted) return;
      setState(() {});
      await controller.play();
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _toggle() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (controller.value.isPlaying) {
      controller.pause();
    } else {
      controller.play();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = _controller;

    if (_failed || controller == null) {
      return _fallback(theme);
    }
    if (!controller.value.isInitialized) {
      return ColoredBox(
        color: theme.colorScheme.surfaceContainerHighest,
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    final size = controller.value.size;
    return GestureDetector(
      onTap: _toggle,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Colors.black),
          FittedBox(
            fit: BoxFit.cover,
            clipBehavior: Clip.hardEdge,
            child: SizedBox(
              width: size.width <= 0 ? 1 : size.width,
              height: size.height <= 0 ? 1 : size.height,
              child: VideoPlayer(controller),
            ),
          ),
          if (!controller.value.isPlaying)
            const Center(
              child: Icon(
                Icons.play_circle_outline,
                color: Colors.white,
                size: 48,
              ),
            ),
        ],
      ),
    );
  }

  Widget _fallback(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(8),
      color: theme.colorScheme.surfaceContainerHighest,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.play_circle_outline,
            size: 40,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          Text(
            widget.file.uri.pathSegments.last,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
