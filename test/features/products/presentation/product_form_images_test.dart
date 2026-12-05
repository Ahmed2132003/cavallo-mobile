import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:social_commerce_app/core/network/paginated_response.dart';
import 'package:social_commerce_app/core/widgets/gallery_image.dart';
import 'package:social_commerce_app/features/categories/data/category_repository_impl.dart';
import 'package:social_commerce_app/features/products/data/product_repository_impl.dart';
import 'package:social_commerce_app/features/products/data/product_variant_repository_impl.dart';
import 'package:social_commerce_app/features/products/domain/product_entity.dart';
import 'package:social_commerce_app/features/products/domain/product_repository.dart';
import 'package:social_commerce_app/features/products/presentation/product_form_screen.dart';

Product _product({int id = 42, List<GalleryImage> images = const []}) =>
    Product(
      id: id,
      businessId: 1,
      categoryId: 3,
      name: 'Shoe',
      description: 'Nice shoe',
      price: '10.00',
      currency: Currency.egp,
      isActive: true,
      images: images,
    );

/// Records calls; uses noSuchMethod so it does not depend on unseen signatures.
class _FakeGallery implements ProductGalleryRepository {
  int createCalls = 0;
  int updateCalls = 0;
  List<File>? createFiles;
  List<File>? updateFiles;
  List<int>? updateRemoveIds;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final args = invocation.namedArguments;
    if (invocation.memberName == #createProductWithImages) {
      createCalls++;
      createFiles = args[#imageFiles] as List<File>?;
      return Future<Product>.value(_product());
    }
    if (invocation.memberName == #updateProductWithImages) {
      updateCalls++;
      updateFiles = args[#imageFiles] as List<File>?;
      updateRemoveIds = args[#removeImageIds] as List<int>?;
      return Future<Product>.value(_product(id: args[#productId] as int));
    }
    return super.noSuchMethod(invocation);
  }
}

class _FakeProductRepository implements ProductRepository {
  int createCalls = 0;
  int updateCalls = 0;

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
    return _product();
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
  }) async {
    updateCalls++;
    return _product(id: productId);
  }

  @override
  Future<void> deleteProduct(int productId) async {}
}

class _FakeVariantRepository implements ProductVariantRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

List<XFile> _files(int n) {
  final dir = Directory.systemTemp.createTempSync('im5_');
  addTearDown(() => dir.deleteSync(recursive: true));
  final bytes = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
  );
  return [
    for (var i = 0; i < n; i++)
      XFile((File('${dir.path}/img_$i.png')..writeAsBytesSync(bytes)).path),
  ];
}

Future<void> _open(
  WidgetTester tester, {
  required _FakeGallery gallery,
  required _FakeProductRepository repo,
  required Future<List<XFile>> Function() picker,
  Product? existing,
}) async {
  tester.view.physicalSize = const Size(1200, 4000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, __) => null,
      overrides: [
        productRepositoryProvider.overrideWithValue(repo),
        productGalleryRepositoryProvider.overrideWithValue(gallery),
        productVariantRepositoryProvider.overrideWithValue(
          _FakeVariantRepository(),
        ),
        // Categories fail on purpose: the form then has no category dropdown.
        categoryRepositoryProvider.overrideWith((ref) async {
          throw StateError('no categories in this test');
        }),
      ],
      child: MaterialApp(
        home: Builder(
          builder:
              (context) => Scaffold(
                body: ElevatedButton(
                  onPressed:
                      () => Navigator.of(context).push<bool>(
                        MaterialPageRoute(
                          builder:
                              (_) => ProductFormScreen(
                                existingProduct: existing,
                                imagePicker: picker,
                              ),
                        ),
                      ),
                  child: const Text('Open'),
                ),
              ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

Future<void> _tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('create: picking 3 images shows 3 tiles and 3/10', (
    tester,
  ) async {
    final picked = _files(3);
    await _open(
      tester,
      gallery: _FakeGallery(),
      repo: _FakeProductRepository(),
      picker: () async => picked,
    );

    await _tapKey(tester, 'productForm_addImagesButton');

    for (var i = 0; i < 3; i++) {
      expect(find.byKey(Key('productForm_newImage_$i')), findsOneWidget);
    }
    expect(find.byKey(const Key('productForm_newImage_3')), findsNothing);
    expect(find.text('3/10'), findsOneWidget);
  });

  testWidgets('edit: remove one existing, add one new, uses gallery path', (
    tester,
  ) async {
    final gallery = _FakeGallery();
    final repo = _FakeProductRepository();
    final picked = _files(1);
    await _open(
      tester,
      gallery: gallery,
      repo: repo,
      picker: () async => picked,
      existing: _product(
        id: 7,
        images: const [
          GalleryImage(id: 11, url: 'https://example.invalid/a.jpg'),
          GalleryImage(id: 12, url: 'https://example.invalid/b.jpg'),
        ],
      ),
    );

    expect(find.text('2/10'), findsOneWidget);
    await _tapKey(tester, 'productForm_removeExisting_11');
    expect(find.byKey(const Key('productForm_existingImage_11')), findsNothing);
    expect(
      find.byKey(const Key('productForm_existingImage_12')),
      findsOneWidget,
    );
    await _tapKey(tester, 'productForm_addImagesButton');
    expect(find.byKey(const Key('productForm_newImage_0')), findsOneWidget);
    expect(find.text('2/10'), findsOneWidget);

    await _tapKey(tester, 'productForm_submitButton');

    expect(gallery.updateCalls, 1);
    expect(gallery.updateRemoveIds, [11]);
    expect(gallery.updateFiles, hasLength(1));
    expect(repo.updateCalls, 0);
  });

  testWidgets('picker returning 11 files keeps 10 and shows the error', (
    tester,
  ) async {
    final picked = _files(11);
    await _open(
      tester,
      gallery: _FakeGallery(),
      repo: _FakeProductRepository(),
      picker: () async => picked,
    );

    await _tapKey(tester, 'productForm_addImagesButton');

    expect(find.byKey(const Key('productForm_newImage_9')), findsOneWidget);
    expect(find.byKey(const Key('productForm_newImage_10')), findsNothing);
    expect(find.text('10/10'), findsOneWidget);
    expect(find.byKey(const Key('productForm_imageError')), findsOneWidget);
  });

  testWidgets('edit without touching images keeps the old updateProduct path', (
    tester,
  ) async {
    final gallery = _FakeGallery();
    final repo = _FakeProductRepository();
    await _open(
      tester,
      gallery: gallery,
      repo: repo,
      picker: () async => const <XFile>[],
      existing: _product(
        id: 7,
        images: const [
          GalleryImage(id: 11, url: 'https://example.invalid/a.jpg'),
        ],
      ),
    );

    await _tapKey(tester, 'productForm_submitButton');

    expect(repo.updateCalls, 1);
    expect(gallery.updateCalls, 0);
  });
}
