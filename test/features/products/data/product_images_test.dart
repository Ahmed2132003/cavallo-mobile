import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/features/products/data/dtos/product_response_dto.dart';
import 'package:social_commerce_app/features/products/data/product_repository_impl.dart';
import 'package:social_commerce_app/features/products/domain/product_entity.dart';

Map<String, dynamic> _json({String? image, List<Object>? images}) => {
  'id': 10,
  'business': 1,
  'category': 3,
  'name': 'Saddle',
  'description': 'Leather',
  'price': '199.99',
  'currency': 'EGP',
  'image': image,
  if (images != null) 'images': images,
  'is_active': true,
  'variants': <Object>[],
};

void main() {
  group('Product images parsing', () {
    test('new JSON is ordered by position', () {
      final product =
          ProductResponseDto.fromJson(
            _json(
              image: 'https://x/a.png',
              images: [
                {'id': 2, 'url': 'https://x/b.png', 'position': 1},
                {'id': 1, 'url': 'https://x/a.png', 'position': 0},
              ],
            ),
          ).toEntity();

      expect(product.images.map((e) => e.id), [1, 2]);
      expect(product.imageUrls, ['https://x/a.png', 'https://x/b.png']);
    });

    test('old JSON falls back to image', () {
      final product =
          ProductResponseDto.fromJson(
            _json(image: 'https://x/a.png'),
          ).toEntity();

      expect(product.images, isEmpty);
      expect(product.imageUrls, ['https://x/a.png']);
    });

    test('no image gives no urls', () {
      expect(ProductResponseDto.fromJson(_json()).toEntity().imageUrls, isEmpty);
    });
  });

  group('Product gallery requests', () {
    late Directory dir;
    late List<Object?> sent;
    late ProductRepositoryImpl repository;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('product_images');
      sent = [];
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test'));
      dio.httpClientAdapter = _FakeJsonAdapter(_json(), statusCode: 200);
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            sent.add(options.data);
            handler.next(options);
          },
        ),
      );
      repository = ProductRepositoryImpl(dio: dio);
    });

    tearDown(() => dir.deleteSync(recursive: true));

    File file(String name) =>
        File('${dir.path}/$name')..writeAsBytesSync([1, 2, 3]);

    test('create sends one images part per file', () async {
      await repository.createProductWithImages(
        categoryId: 3,
        name: 'Saddle',
        description: 'Leather',
        price: '199.99',
        currency: Currency.egp,
        imageFiles: [file('a.png'), file('b.png'), file('c.png')],
      );

      final form = sent.single as FormData;
      expect(form.files.map((e) => e.key), ['images', 'images', 'images']);
    });

    test('update sends repeated remove_image_ids', () async {
      await repository.updateProductWithImages(
        productId: 10,
        removeImageIds: [4, 7],
      );

      final form = sent.single as FormData;
      expect(form.files, isEmpty);
      expect(
        form.fields
            .where((e) => e.key == 'remove_image_ids')
            .map((e) => e.value),
        ['4', '7'],
      );
    });

    test('update without image changes sends a plain map', () async {
      await repository.updateProductWithImages(productId: 10, name: 'New');

      expect(sent.single, isNot(isA<FormData>()));
      expect(sent.single, {'name': 'New'});
    });
  });
}

/// Drains the request body and returns a fixed JSON response.
class _FakeJsonAdapter implements HttpClientAdapter {
  _FakeJsonAdapter(this.jsonBody, {required this.statusCode});

  final Map<String, dynamic> jsonBody;
  final int statusCode;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await requestStream?.drain<void>();
    return ResponseBody.fromBytes(
      utf8.encode(jsonEncode(jsonBody)),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
