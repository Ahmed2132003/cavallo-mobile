import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:social_commerce_app/core/network/paginated_response.dart';
import 'package:social_commerce_app/features/categories/data/category_repository_impl.dart';
import 'package:social_commerce_app/features/categories/domain/category_entity.dart';
import 'package:social_commerce_app/features/categories/domain/category_repository.dart';
import 'package:social_commerce_app/features/products/data/product_repository_impl.dart';
import 'package:social_commerce_app/features/products/data/product_variant_repository_impl.dart';
import 'package:social_commerce_app/features/products/domain/product_entity.dart';
import 'package:social_commerce_app/features/products/domain/product_repository.dart';
import 'package:social_commerce_app/features/products/domain/product_variant_entity.dart';
import 'package:social_commerce_app/features/products/presentation/product_form_screen.dart';

typedef _CreateCall =
    ({
      int categoryId,
      String name,
      String description,
      String price,
      Currency currency,
      bool isActive,
      List<File> imageFiles,
    });

Product _created({
  required int categoryId,
  required String name,
  required String description,
  required String price,
  required Currency currency,
  required bool isActive,
}) => Product(
  id: 42,
  businessId: 1,
  categoryId: categoryId,
  name: name,
  description: description,
  price: price,
  currency: currency,
  isActive: isActive,
);

class _FakeGallery implements ProductGalleryRepository {
  final List<_CreateCall> createCalls = [];
  int updateCalls = 0;

  @override
  Future<Product> createProductWithImages({
    required int categoryId,
    required String name,
    required String description,
    required String price,
    required Currency currency,
    List<File> imageFiles = const [],
    bool isActive = true,
  }) async {
    createCalls.add((
      categoryId: categoryId,
      name: name,
      description: description,
      price: price,
      currency: currency,
      isActive: isActive,
      imageFiles: List<File>.of(imageFiles),
    ));
    return _created(
      categoryId: categoryId,
      name: name,
      description: description,
      price: price,
      currency: currency,
      isActive: isActive,
    );
  }

  @override
  Future<Product> updateProductWithImages({
    required int productId,
    int? categoryId,
    String? name,
    String? description,
    String? price,
    Currency? currency,
    bool? isActive,
    List<File> imageFiles = const [],
    List<int> removeImageIds = const [],
  }) async {
    updateCalls++;
    throw UnimplementedError('Not exercised in create mode');
  }
}

class _FakeProductRepository implements ProductRepository {
  int createCalls = 0;

  @override
  Future<PaginatedResponse<Product>> fetchOwnProducts() async =>
      throw UnimplementedError('Not exercised');

  @override
  Future<Product> createProduct({
    required int categoryId,
    required String name,
    required String description,
    required String price,
    required Currency currency,
    File? imageFile,
    bool isActive = true,
  }) async {
    createCalls++;
    return _created(
      categoryId: categoryId,
      name: name,
      description: description,
      price: price,
      currency: currency,
      isActive: isActive,
    );
  }

  @override
  Future<Product> updateProduct({
    required int productId,
    int? categoryId,
    String? name,
    String? description,
    String? price,
    Currency? currency,
    File? imageFile,
    bool? isActive,
  }) async => throw UnimplementedError('Not exercised in create mode');

  @override
  Future<void> deleteProduct(int productId) async {}
}

/// No variant rows are added here, so no write method should be reached.
class _FakeVariantRepository implements ProductVariantRepository {
  @override
  Future<ProductVariant> createVariant({
    required int productId,
    required String name,
    required String value,
  }) async => throw UnimplementedError('Not exercised');

  @override
  Future<ProductVariant> updateVariant({
    required int productId,
    required int variantId,
    String? name,
    String? value,
  }) async => throw UnimplementedError('Not exercised');

  @override
  Future<void> deleteVariant({
    required int productId,
    required int variantId,
  }) async {}
}

class _FakeCategoryRepository implements CategoryRepository {
  @override
  Future<List<CategoryNode>> fetchCategoryTree({
    bool forceRefresh = false,
  }) async => const [
    CategoryNode(
      id: 1,
      name: 'Fashion',
      slug: 'fashion',
      children: [CategoryNode(id: 2, name: 'Men', slug: 'men')],
    ),
  ];
}

List<XFile> _files(int n) {
  final dir = Directory.systemTemp.createTempSync('im5b_');
  addTearDown(() => dir.deleteSync(recursive: true));
  final bytes = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
  );
  return [
    for (var i = 0; i < n; i++)
      XFile((File('${dir.path}/img_$i.png')..writeAsBytesSync(bytes)).path),
  ];
}

Future<void> _tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Opens the create form through a push, then fills every required field.
/// The returned list receives the route's pop result.
Future<List<bool?>> _openAndFill(
  WidgetTester tester, {
  required _FakeGallery gallery,
  required _FakeProductRepository repo,
  required Future<List<XFile>> Function() picker,
}) async {
  tester.view.physicalSize = const Size(1200, 4000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final popped = <bool?>[];
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, __) => null,
      overrides: [
        productRepositoryProvider.overrideWithValue(repo),
        productGalleryRepositoryProvider.overrideWithValue(gallery),
        productVariantRepositoryProvider.overrideWithValue(
          _FakeVariantRepository(),
        ),
        categoryRepositoryProvider.overrideWith(
          (ref) async => _FakeCategoryRepository(),
        ),
      ],
      child: MaterialApp(
        home: Builder(
          builder:
              (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    popped.add(
                      await Navigator.of(context).push<bool>(
                        MaterialPageRoute(
                          builder:
                              (_) => ProductFormScreen(imagePicker: picker),
                        ),
                      ),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();

  await tester.enterText(
    find.byKey(const Key('productForm_nameField')),
    'Cotton T-Shirt',
  );
  await tester.enterText(
    find.byKey(const Key('productForm_descriptionField')),
    'Plain white cotton t-shirt',
  );
  await tester.enterText(
    find.byKey(const Key('productForm_priceField')),
    '199.99',
  );
  await _tapKey(tester, 'productForm_currencyDropdown');
  await tester.tap(find.text('EGP').last);
  await tester.pumpAndSettle();
  await _tapKey(tester, 'productForm_categoryDropdown');
  await tester.tap(find.text('— Men').last);
  await tester.pumpAndSettle();
  return popped;
}

void main() {
  testWidgets('create with 3 images sends them to createProductWithImages', (
    tester,
  ) async {
    final gallery = _FakeGallery();
    final repo = _FakeProductRepository();
    final picked = _files(3);
    final popped = await _openAndFill(
      tester,
      gallery: gallery,
      repo: repo,
      picker: () async => picked,
    );

    await _tapKey(tester, 'productForm_addImagesButton');
    await _tapKey(tester, 'productForm_submitButton');

    expect(gallery.createCalls, hasLength(1));
    final call = gallery.createCalls.single;
    expect(call.categoryId, 2);
    expect(call.name, 'Cotton T-Shirt');
    expect(call.description, 'Plain white cotton t-shirt');
    expect(call.price, '199.99');
    expect(call.currency, Currency.egp);
    expect(call.isActive, isTrue);
    expect(
      call.imageFiles.map((f) => f.path).toList(),
      picked.map((x) => x.path).toList(),
    );
    expect(repo.createCalls, 0);
    expect(gallery.updateCalls, 0);
    expect(popped, [true]);
  });

  testWidgets('create without images keeps the old createProduct path', (
    tester,
  ) async {
    final gallery = _FakeGallery();
    final repo = _FakeProductRepository();
    final popped = await _openAndFill(
      tester,
      gallery: gallery,
      repo: repo,
      picker: () async => const <XFile>[],
    );

    await _tapKey(tester, 'productForm_submitButton');

    expect(repo.createCalls, 1);
    expect(gallery.createCalls, isEmpty);
    expect(popped, [true]);
  });

  testWidgets('picks of 8 then 3 keep 10 images and submit those 10', (
    tester,
  ) async {
    final gallery = _FakeGallery();
    final repo = _FakeProductRepository();
    final files = _files(11);
    final batches = [files.sublist(0, 8), files.sublist(8)];
    var pick = 0;
    await _openAndFill(
      tester,
      gallery: gallery,
      repo: repo,
      picker: () async => batches[pick++],
    );

    await _tapKey(tester, 'productForm_addImagesButton');
    expect(find.text('8/10'), findsOneWidget);
    expect(find.byKey(const Key('productForm_imageError')), findsNothing);

    await _tapKey(tester, 'productForm_addImagesButton');
    expect(find.byKey(const Key('productForm_newImage_9')), findsOneWidget);
    expect(find.byKey(const Key('productForm_newImage_10')), findsNothing);
    expect(find.text('10/10'), findsOneWidget);
    expect(find.byKey(const Key('productForm_imageError')), findsOneWidget);

    await _tapKey(tester, 'productForm_submitButton');

    expect(gallery.createCalls, hasLength(1));
    expect(
      gallery.createCalls.single.imageFiles.map((f) => f.path).toList(),
      files.take(10).map((x) => x.path).toList(),
    );
    expect(repo.createCalls, 0);
  });
}
