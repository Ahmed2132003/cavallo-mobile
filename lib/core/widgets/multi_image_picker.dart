import 'dart:io';

import 'package:flutter/material.dart';

/// Multi-image form field. The caller owns the list, the limit logic and
/// all strings. Keys are built from [keyPrefix].
class MultiImagePicker extends StatelessWidget {
  const MultiImagePicker({
    super.key,
    required this.files,
    required this.maxImages,
    required this.onAdd,
    required this.onRemove,
    this.errorText,
    this.addLabel,
    this.removeTooltip,
    this.keyPrefix = 'multiImage',
  });

  final List<File> files;
  final int maxImages;
  final VoidCallback? onAdd;
  final void Function(int index) onRemove;
  final String? errorText;
  final String? addLabel;
  final String? removeTooltip;
  final String keyPrefix;

  static const double _tileSize = 96;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canAdd = onAdd != null && files.length < maxImages;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            TextButton.icon(
              key: Key('${keyPrefix}_addButton'),
              onPressed: canAdd ? onAdd : null,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(addLabel ?? ''),
            ),
            const SizedBox(width: 8),
            Text('${files.length}/$maxImages', key: Key('${keyPrefix}_count')),
          ],
        ),
        if (files.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < files.length; i++) _tile(theme, i),
            ],
          ),
        ],
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              errorText!,
              key: Key('${keyPrefix}_error'),
              style: TextStyle(color: theme.colorScheme.error, fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget _tile(ThemeData theme, int index) {
    return SizedBox(
      key: Key('${keyPrefix}_tile_$index'),
      width: _tileSize,
      height: _tileSize,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(
                files[index],
                fit: BoxFit.cover,
                errorBuilder:
                    (context, error, stackTrace) => ColoredBox(
                      color: theme.colorScheme.surfaceContainerHighest,
                      child: const Icon(Icons.broken_image_outlined),
                    ),
              ),
            ),
          ),
          PositionedDirectional(
            top: 2,
            end: 2,
            child: IconButton(
              key: Key('${keyPrefix}_remove_$index'),
              tooltip: removeTooltip,
              iconSize: 16,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              style: IconButton.styleFrom(
                backgroundColor: theme.colorScheme.surface,
              ),
              icon: const Icon(Icons.close),
              onPressed: () => onRemove(index),
            ),
          ),
        ],
      ),
    );
  }
}
