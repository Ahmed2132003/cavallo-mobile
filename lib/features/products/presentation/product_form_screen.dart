import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/l10n/l10n_context.dart';
import '../../../core/network/api_failure.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/gallery_image.dart';
import '../../categories/domain/category_entity.dart';
import '../../categories/presentation/category_tree_provider.dart';
import '../data/product_variant_repository_impl.dart';
import '../domain/product_entity.dart';
import '../domain/product_variant_entity.dart';
import 'own_products_provider.dart';
import '../../subscriptions/domain/storage_quota_error.dart';
import '../../subscriptions/presentation/providers/subscription_providers.dart';
import '../../subscriptions/presentation/storage_quota_handler.dart';
import '../../../core/widgets/cavallo_app_bar.dart';

/// Part P-033 scope: `lib/features/products/presentation/
/// product_form_screen.dart` — the shared create/edit form
/// (`existingProduct == null` → create, non-null → edit), calling
/// `OwnProductsNotifier.createProduct`/`updateProduct` (STEP 7) for the
/// scalar fields + image (one multipart request, per
/// `ProductRepository`'s own docstring), then [_syncVariants] for the
/// variant add/remove/edit rows via `ProductVariantRepository`
/// (Part P-032B) — a separate write path that needs a real, already-
/// persisted `productId`.
///
/// See this part's own STEP 9 message for the three explicitly-flagged
/// scope decisions this file makes (shared create/edit, no
/// `RouteNames` dependency — plain `Navigator.pop` on success instead,
/// and variant sync happening strictly after the product itself is
/// saved).
class ProductFormScreen extends ConsumerStatefulWidget {
  const ProductFormScreen({super.key, this.existingProduct, this.imagePicker});

  /// Tests inject this; the default uses `ImagePicker().pickMultiImage(imageQuality: 85)`.
  final Future<List<XFile>> Function()? imagePicker;

  /// `null` for create mode. Non-null for edit mode — every field below
  /// is pre-filled from it.
  final Product? existingProduct;

  bool get isEditing => existingProduct != null;

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final List<_VariantRow> _variantRows;

  Currency? _currency;
  int? _categoryId;
  bool _isActive = true;
  static const int _maxImages = 10;
  final List<File> _newImages = [];
  late List<GalleryImage> _existingImages;
  final Set<int> _removedImageIds = {};

  bool _isSubmitting = false;

  /// Backend-driven, field-specific error text — set only from a
  /// [ValidationFailure]'s `fields` map (Part P-004), keyed by the
  /// exact field names `ProductRepositoryImpl` already sends
  /// (`name`, `description`, `price`, `currency`, `category`, `image`).
  String? _nameError;
  String? _descriptionError;
  String? _priceError;
  String? _currencyError;
  String? _categoryError;
  String? _imageError;

  /// Any failure that doesn't map onto a specific field above, or a
  /// local (non-backend) validation problem such as an incomplete
  /// variant row.
  String? _generalError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingProduct;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _descriptionController = TextEditingController(
      text: existing?.description ?? '',
    );
    _priceController = TextEditingController(text: existing?.price ?? '');
    _currency = existing?.currency;
    _categoryId = existing?.categoryId;
    _isActive = existing?.isActive ?? true;
    _existingImages = List<GalleryImage>.of(
      existing?.images ?? const <GalleryImage>[],
    );
    _variantRows = [
      for (final variant in existing?.variants ?? const <ProductVariant>[])
        _VariantRow(id: variant.id, name: variant.name, value: variant.value),
    ];
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    for (final row in _variantRows) {
      row.dispose();
    }
    super.dispose();
  }

  static const Map<String, Map<String, String>> _imageStrings = {
    'ar': {
      'maxImages': 'يمكنك إضافة 10 صور كحد أقصى.',
      'remove': 'إزالة الصورة',
    },
    'en': {
      'maxImages': 'You can add at most 10 images.',
      'remove': 'Remove image',
    },
  };

  String _imageText(String key) {
    final lang = Localizations.localeOf(context).languageCode;
    return (_imageStrings[lang] ?? _imageStrings['en']!)[key]!;
  }

  int get _imageCount =>
      _existingImages.where((i) => !_removedImageIds.contains(i.id)).length +
      _newImages.length;

  Future<void> _pickImages() async {
    final Future<List<XFile>> Function() picker =
        widget.imagePicker ??
        (() => ImagePicker().pickMultiImage(imageQuality: 85));
    final picked = await picker();
    if (!mounted || picked.isEmpty) return;
    final room = (_maxImages - _imageCount).clamp(0, _maxImages);
    final overflow = picked.length > room;
    final message = overflow ? _imageText('maxImages') : null;
    setState(() {
      _newImages.addAll(picked.take(room).map((x) => File(x.path)));
      _imageError = message;
    });
  }

  void _removeExistingImage(int id) {
    setState(() {
      _removedImageIds.add(id);
      _imageError = null;
    });
  }

  void _removeNewImage(int index) {
    setState(() {
      _newImages.removeAt(index);
      _imageError = null;
    });
  }

  void _addVariantRow() {
    setState(() => _variantRows.add(_VariantRow()));
  }

  void _removeVariantRow(int index) {
    setState(() {
      _variantRows[index].dispose();
      _variantRows.removeAt(index);
    });
  }

  /// Reconciles [_variantRows] against `widget.existingProduct?.variants`
  /// (empty for create mode, so every row is a plain create there) via
  /// `ProductVariantRepository` (Part P-032B): rows whose original id is
  /// no longer present are deleted, rows with no id yet are created,
  /// and rows whose id is still present but whose text changed are
  /// updated. A row whose name/value didn't change from its original is
  /// left untouched — no pointless PATCH for it.
  Future<void> _syncVariants(int productId) async {
    final variantRepository = ref.read(productVariantRepositoryProvider);
    final originalVariants =
        widget.existingProduct?.variants ?? const <ProductVariant>[];
    final originalIds =
        originalVariants.map((v) => v.id).whereType<int>().toSet();
    final currentIds = _variantRows.map((r) => r.id).whereType<int>().toSet();

    for (final removedId in originalIds.difference(currentIds)) {
      await variantRepository.deleteVariant(
        productId: productId,
        variantId: removedId,
      );
    }

    for (final row in _variantRows) {
      final name = row.nameController.text.trim();
      final value = row.valueController.text.trim();

      if (row.id == null) {
        await variantRepository.createVariant(
          productId: productId,
          name: name,
          value: value,
        );
        continue;
      }

      ProductVariant? original;
      for (final variant in originalVariants) {
        if (variant.id == row.id) {
          original = variant;
          break;
        }
      }
      if (original != null &&
          (original.name != name || original.value != value)) {
        await variantRepository.updateVariant(
          productId: productId,
          variantId: row.id!,
          name: name,
          value: value,
        );
      }
    }
  }

  Future<void> _submit() async {
    setState(() {
      _nameError = null;
      _descriptionError = null;
      _priceError = null;
      _currencyError = null;
      _categoryError = null;
      _imageError = null;
      _generalError = null;
    });

    // Drop rows the user opened via "Add variant" but left completely
    // untouched — a harmless leftover, not something to validate.
    _variantRows.removeWhere(
      (row) =>
          row.nameController.text.trim().isEmpty &&
          row.valueController.text.trim().isEmpty,
    );

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    for (final row in _variantRows) {
      final hasName = row.nameController.text.trim().isNotEmpty;
      final hasValue = row.valueController.text.trim().isNotEmpty;
      if (hasName != hasValue) {
        setState(
          () =>
              _generalError =
                  'Each variant needs both a name and a value, or remove it.',
        );
        return;
      }
    }

    setState(() => _isSubmitting = true);

    try {
      final name = _nameController.text.trim();
      final description = _descriptionController.text.trim();
      final price = _priceController.text.trim();
      final useGallery = _newImages.isNotEmpty || _removedImageIds.isNotEmpty;
      final notifier = ref.read(ownProductsProvider.notifier);

      final int productId;
      if (widget.isEditing) {
        final Product updated;
        if (useGallery) {
          updated = await notifier.updateProductWithImages(
            productId: widget.existingProduct!.id,
            categoryId: _categoryId,
            name: name,
            description: description,
            price: price,
            currency: _currency,
            isActive: _isActive,
            imageFiles: List<File>.of(_newImages),
            removeImageIds: _removedImageIds.toList(),
          );
        } else {
          updated = await notifier.updateProduct(
            productId: widget.existingProduct!.id,
            categoryId: _categoryId,
            name: name,
            description: description,
            price: price,
            currency: _currency,
            isActive: _isActive,
          );
        }
        productId = updated.id;
      } else {
        final Product created;
        if (useGallery) {
          created = await notifier.createProductWithImages(
            categoryId: _categoryId!,
            name: name,
            description: description,
            price: price,
            currency: _currency!,
            isActive: _isActive,
            imageFiles: List<File>.of(_newImages),
          );
        } else {
          created = await notifier.createProduct(
            categoryId: _categoryId!,
            name: name,
            description: description,
            price: price,
            currency: _currency!,
            isActive: _isActive,
          );
        }
        productId = created.id;
      }

      await _syncVariants(productId);
      await ref.read(ownProductsProvider.notifier).refreshProducts();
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
        await showStorageQuotaDialog(
          context,
          kind: StorageContentKind.products,
        );
        return;
      }
      setState(() {
        if (failure == null) {
          _generalError = context.l10n.commonGenericError;
          return;
        }
        switch (failure) {
          case ValidationFailure(:final fields):
            _nameError = fields['name']?.join(' ');
            _descriptionError = fields['description']?.join(' ');
            _priceError = fields['price']?.join(' ');
            _currencyError = fields['currency']?.join(' ');
            _categoryError = fields['category']?.join(' ');
            final imageMessages = [
              ...?fields['image'],
              ...?fields['images'],
              ...?fields['remove_image_ids'],
            ];
            _imageError = imageMessages.isEmpty ? null : imageMessages.join(' ');
            if (_nameError == null &&
                _descriptionError == null &&
                _priceError == null &&
                _currencyError == null &&
                _categoryError == null &&
                _imageError == null) {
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
    final theme = Theme.of(context);
    const tileSize = 96.0;
    final legacyUrl = widget.existingProduct?.imageUrl;
    final showLegacy =
        _existingImages.isEmpty && legacyUrl != null && legacyUrl.isNotEmpty;
    final count = _imageCount;
    final atMax = count >= _maxImages;

    Widget broken() => Container(
      width: tileSize,
      height: tileSize,
      color: theme.colorScheme.surfaceContainerHighest,
      child: const Icon(Icons.broken_image_outlined),
    );

    Widget networkImage(String url) => ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        url,
        width: tileSize,
        height: tileSize,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => broken(),
      ),
    );

    Widget tile({
      required Key key,
      required Widget child,
      Key? removeKey,
      VoidCallback? onRemove,
    }) => SizedBox(
      key: key,
      width: tileSize,
      height: tileSize,
      child: Stack(
        children: [
          Positioned.fill(child: child),
          if (removeKey != null)
            PositionedDirectional(
              top: 2,
              end: 2,
              child: IconButton(
                key: removeKey,
                tooltip: _imageText('remove'),
                iconSize: 16,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                style: IconButton.styleFrom(
                  backgroundColor: theme.colorScheme.surface,
                ),
                icon: const Icon(Icons.close),
                onPressed: _isSubmitting ? null : onRemove,
              ),
            ),
        ],
      ),
    );

    final tiles = <Widget>[
      if (showLegacy)
        tile(
          key: const Key('productForm_legacyImage'),
          child: networkImage(legacyUrl),
        ),
      for (final image in _existingImages)
        if (!_removedImageIds.contains(image.id))
          tile(
            key: Key('productForm_existingImage_${image.id}'),
            removeKey: Key('productForm_removeExisting_${image.id}'),
            onRemove: () => _removeExistingImage(image.id),
            child: networkImage(image.url),
          ),
      for (var i = 0; i < _newImages.length; i++)
        tile(
          key: Key('productForm_newImage_$i'),
          removeKey: Key('productForm_removeNew_$i'),
          onRemove: () => _removeNewImage(i),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(
              _newImages[i],
              width: tileSize,
              height: tileSize,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => broken(),
            ),
          ),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.productFormImageLabel),
        const SizedBox(height: 8),
        if (tiles.isNotEmpty) Wrap(spacing: 8, runSpacing: 8, children: tiles),
        const SizedBox(height: 8),
        Row(
          children: [
            TextButton.icon(
              key: const Key('productForm_addImagesButton'),
              onPressed: (_isSubmitting || atMax) ? null : _pickImages,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(context.l10n.contentFormChooseImage),
            ),
            const SizedBox(width: 8),
            Text('$count/$_maxImages', key: const Key('productForm_imageCount')),
          ],
        ),
        if (_imageError != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              _imageError!,
              key: const Key('productForm_imageError'),
              style: TextStyle(color: theme.colorScheme.error, fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget _buildVariantRow(int index, _VariantRow row) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: AppTextField(
              key: Key('productForm_variantName_$index'),
              label: context.l10n.productFormVariantName,
              controller: row.nameController,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: AppTextField(
              key: Key('productForm_variantValue_$index'),
              label: context.l10n.productFormVariantValue,
              controller: row.valueController,
            ),
          ),
          IconButton(
            key: Key('productForm_removeVariant_$index'),
            icon: const Icon(Icons.remove_circle_outline),
            tooltip: context.l10n.productFormRemoveVariant,
            onPressed: _isSubmitting ? null : () => _removeVariantRow(index),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryField(AsyncValue<List<CategoryNode>> categoriesAsync) {
    return switch (categoriesAsync) {
      AsyncData(:final value) => DropdownButtonFormField<int>(
        key: const Key('productForm_categoryDropdown'),
        value: _categoryId,
        decoration: InputDecoration(
          labelText: context.l10n.searchFilterCategory,
          border: const OutlineInputBorder(),
        ),
        items: [
          for (final entry in _flattenCategories(value))
            DropdownMenuItem(
              value: entry.$1.id,
              child: Text(
                '${'—' * entry.$2}${entry.$2 > 0 ? ' ' : ''}${entry.$1.name}',
              ),
            ),
        ],
        onChanged: (id) => setState(() => _categoryId = id),
        validator: (id) {
          if (_categoryError != null) return _categoryError;
          if (id == null) return context.l10n.productFormCategoryRequired;
          return null;
        },
      ),
      AsyncError() => Row(
        children: [
          Expanded(child: Text(context.l10n.searchFilterCategoriesFailed)),
          TextButton(
            onPressed: () => ref.invalidate(categoryTreeProvider),
            child: Text(context.l10n.commonRetry),
          ),
        ],
      ),
      _ => const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: LinearProgressIndicator(),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoryTreeProvider);

    return Scaffold(
      appBar: CavalloAppBar(
        title: Text(
          widget.isEditing
              ? context.l10n.productFormEditTitle
              : context.l10n.productFormCreate,
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  key: const Key('productForm_nameField'),
                  label: context.l10n.productFormName,
                  controller: _nameController,
                  validator: (value) {
                    if (_nameError != null) return _nameError;
                    if ((value ?? '').trim().isEmpty) {
                      return context.l10n.validationProductNameRequired;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                AppTextField(
                  key: const Key('productForm_descriptionField'),
                  label: context.l10n.productFormDescription,
                  controller: _descriptionController,
                  maxLines: 4,
                  validator: (value) {
                    if (_descriptionError != null) return _descriptionError;
                    if ((value ?? '').trim().isEmpty) {
                      return context.l10n.validationDescriptionRequired;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                AppTextField(
                  key: const Key('productForm_priceField'),
                  label: context.l10n.productFormPrice,
                  controller: _priceController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    if (_priceError != null) return _priceError;
                    final text = (value ?? '').trim();
                    if (text.isEmpty) {
                      return context.l10n.validationPriceRequired;
                    }
                    if (double.tryParse(text) == null) {
                      return context.l10n.validationPriceInvalid;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<Currency>(
                  key: const Key('productForm_currencyDropdown'),
                  value: _currency,
                  decoration: InputDecoration(
                    labelText: context.l10n.productFormCurrency,
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    for (final currency in Currency.values)
                      DropdownMenuItem(
                        value: currency,
                        child: Text(currency.toWire()),
                      ),
                  ],
                  onChanged: (currency) => setState(() => _currency = currency),
                  validator: (currency) {
                    if (_currencyError != null) return _currencyError;
                    if (currency == null) {
                      return context.l10n.productFormCurrencyRequired;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                _buildCategoryField(categoriesAsync),
                const SizedBox(height: 8),
                SwitchListTile(
                  key: const Key('productForm_activeSwitch'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.l10n.productFormActive),
                  value: _isActive,
                  onChanged: (value) => setState(() => _isActive = value),
                ),
                const SizedBox(height: 16),
                _buildImagePicker(context),
                const SizedBox(height: 24),
                Text(
                  context.l10n.productVariantsTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                for (var i = 0; i < _variantRows.length; i++)
                  _buildVariantRow(i, _variantRows[i]),
                TextButton.icon(
                  key: const Key('productForm_addVariantButton'),
                  onPressed: _isSubmitting ? null : _addVariantRow,
                  icon: const Icon(Icons.add),
                  label: Text(context.l10n.productFormAddVariant),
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
                  key: const Key('productForm_submitButton'),
                  label:
                      widget.isEditing
                          ? context.l10n.productFormSaveChanges
                          : context.l10n.productFormCreate,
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

/// One locally-held variant row. `id == null` means "added in this
/// form session, not yet persisted" — see [_ProductFormScreenState._syncVariants].
class _VariantRow {
  _VariantRow({this.id, String name = '', String value = ''})
    : nameController = TextEditingController(text: name),
      valueController = TextEditingController(text: value);

  final int? id;
  final TextEditingController nameController;
  final TextEditingController valueController;

  void dispose() {
    nameController.dispose();
    valueController.dispose();
  }
}

/// Flattens the category tree into `(node, depth)` pairs, depth-first,
/// preserving the backend's own order at every level — the "simple
/// flattened dropdown with indentation" this part's own spec explicitly
/// allows as an MVP category picker.
List<(CategoryNode, int)> _flattenCategories(
  List<CategoryNode> nodes, [
  int depth = 0,
]) {
  final result = <(CategoryNode, int)>[];
  for (final node in nodes) {
    result.add((node, depth));
    result.addAll(_flattenCategories(node.children, depth + 1));
  }
  return result;
}
