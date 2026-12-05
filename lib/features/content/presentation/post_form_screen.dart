import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/l10n/l10n_context.dart';
import '../../../core/network/api_failure.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/multi_image_picker.dart';
import 'own_content_provider.dart';
import '../../subscriptions/domain/storage_quota_error.dart';
import '../../subscriptions/presentation/providers/subscription_providers.dart';
import '../../subscriptions/presentation/storage_quota_handler.dart';
import '../../../core/widgets/cavallo_app_bar.dart';

/// Part P-044 scope: `lib/features/content/presentation/
/// post_form_screen.dart` — the Post creation form (caption + optional
/// image), calling `OwnContentNotifier.createPost` (STEP 4 of this
/// part) — one multipart request when an image is attached, plain JSON
/// otherwise, exactly matching `content.serializers.PostSerializer`'s
/// own `image` field being optional (`Post.image` — `null=True,
/// blank=True` on `content/models.py`).
///
/// Create-only, no edit mode — unlike `ProductFormScreen` (Part P-033),
/// which is shared create/edit. This part's own spec asks only for
/// "Creation screens for both [Post and Reel]" — `PostDetailView`'s
/// PATCH (Part P-041) already exists server-side but has no Flutter
/// caller anywhere in this part's scope, so a `existingPost` parameter
/// would be dead code here. A future part can add edit mode the same
/// way `ProductFormScreen` already does it, without changing this
/// file's create path.
///
/// ### Upload UX pattern — reused from `ProductFormScreen` (Part
/// P-033), per this part's own spec ("reusing the image/video-upload
/// UX pattern established in P-033")
/// * `image_picker`'s `pickImage(source: ImageSource.gallery,
///   imageQuality: 85)` — identical call.
/// * A square preview box that shows the locally-picked [File] once
///   chosen, a neutral "add a photo" placeholder before that — same
///   shape as `ProductFormScreen._buildImagePicker`. There is no
///   "existing image" branch here (create-only, see above), so the
///   preview only ever has the two states just described, never a
///   pre-existing network image.
/// * Field-level backend errors read from a [ValidationFailure]'s
///   `fields` map, keyed by `content.serializers.PostSerializer`'s own
///   field names (`caption`, `image`) — same `switch (failure)` shape
///   as `ProductFormScreen._submit`'s catch block.
///
/// ### Navigation — same deliberate, flagged choice as
/// `ProductFormScreen` (Part P-033)
///
/// `RouteNames` has no entry yet for this screen (STEP 8 of this part
/// wires it in); this screen never imports `RouteNames` or navigates
/// anywhere by name. On success it calls `Navigator.of(context).pop
/// (true)`, leaving the caller (eventually `app_router.dart`)
/// responsible for pushing this screen and reacting to the popped
/// `true`. `ContentListScreen`'s own `onCreatePost` callback (Part
/// P-044 STEP 5) is exactly that seam.
class PostFormScreen extends ConsumerStatefulWidget {
  /// Part IM6: up to 10 images via [MultiImagePicker]; this supersedes the
  /// single-image upload notes above.
  const PostFormScreen({super.key, this.imagePicker});

  /// Tests inject this; the default uses `pickMultiImage(imageQuality: 85)`.
  final Future<List<XFile>> Function()? imagePicker;

  @override
  ConsumerState<PostFormScreen> createState() => _PostFormScreenState();
}

class _PostFormScreenState extends ConsumerState<PostFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _captionController = TextEditingController();

  static const int _maxImages = 10;
  static const _imageStrings = {
    'ar': {
      'maxImages': 'يمكنك إضافة 10 صور كحد أقصى.',
      'remove': 'إزالة الصورة',
    },
    'en': {
      'maxImages': 'You can add at most 10 images.',
      'remove': 'Remove image',
    },
  };

  List<File> _images = [];
  bool _isSubmitting = false;

  /// Backend-driven, field-specific error text — set only from a
  /// [ValidationFailure]'s `fields` map (Part P-004), keyed by the
  /// exact field names `PostRepositoryImpl` already sends (`caption`,
  /// `image`) — same convention as `ProductFormScreen`'s own
  /// `_nameError`/`_imageError` pair.
  String? _captionError;
  String? _imageError;

  /// Any failure that doesn't map onto a specific field above.
  String? _generalError;

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  String _imageText(String key) {
    final lang = Localizations.localeOf(context).languageCode;
    return (_imageStrings[lang] ?? _imageStrings['en']!)[key]!;
  }

  Future<void> _pickImages() async {
    final Future<List<XFile>> Function() picker =
        widget.imagePicker ??
        (() => ImagePicker().pickMultiImage(imageQuality: 85));
    final picked = await picker();
    if (!mounted || picked.isEmpty) return;
    final room = _maxImages - _images.length;
    setState(() {
      _imageError = picked.length > room ? _imageText('maxImages') : null;
      _images = [..._images, ...picked.take(room).map((x) => File(x.path))];
    });
  }

  void _removeImage(int index) {
    if (_isSubmitting) return;
    setState(() {
      _images = [..._images]..removeAt(index);
      _imageError = null;
    });
  }

  Future<void> _submit() async {
    setState(() {
      _captionError = null;
      _imageError = null;
      _generalError = null;
    });

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final notifier = ref.read(ownContentProvider.notifier);
      final caption = _captionController.text.trim();
      if (_images.isEmpty) {
        await notifier.createPost(caption: caption);
      } else {
        await notifier.createPostWithImages(
          caption: caption,
          imageFiles: List.of(_images),
        );
      }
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
            final imageErrors = [...?fields['image'], ...?fields['images']];
            _imageError = imageErrors.isEmpty ? null : imageErrors.join(' ');
            if (_captionError == null && _imageError == null) {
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

  Widget _buildImagePicker(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.contentFormImageLabel),
        const SizedBox(height: 8),
        MultiImagePicker(
          keyPrefix: 'postForm',
          files: _images,
          maxImages: _maxImages,
          onAdd: _isSubmitting ? null : _pickImages,
          onRemove: _removeImage,
          errorText: _imageError,
          addLabel: context.l10n.contentFormChooseImage,
          removeTooltip: _imageText('remove'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CavalloAppBar(title: Text(context.l10n.postFormTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  key: const Key('postForm_captionField'),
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
                _buildImagePicker(context),
                const SizedBox(height: 8),
                Text(
                  context.l10n.postFormReviewNote,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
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
                  key: const Key('postForm_submitButton'),
                  label: context.l10n.postFormSubmit,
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
