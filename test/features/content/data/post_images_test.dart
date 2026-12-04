import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/features/content/data/dtos/post_public_response_dto.dart';
import 'package:social_commerce_app/features/content/data/dtos/post_response_dto.dart';
import 'package:social_commerce_app/features/content/data/post_repository_impl.dart';

Map<String, dynamic> _json({String? image, List<Object>? images}) => {
  'id': 9,
  'business': 1,
  'caption': 'Hello',
  'image': image,
  if (images != null) 'images': images,
  'status': 'published',
};

void main() {
  group('Post images parsing', () {
    test('both DTOs read images', () {
      final json = _json(
        image: 'https://x/a.png',
        images: [
          {'id': 2, 'url': 'https://x/b.png', 'position': 1},
          {'id': 1, 'url': 'https://x/a.png', 'position': 0},
        ],
      );
      const urls = ['https://x/a.png', 'https://x/b.png'];

      expect(PostResponseDto.fromJson(json).toEntity().imageUrls, urls);
      expect(PostPublicResponseDto.fromJson(json).toEntity().imageUrls, urls);
    });

    test('old JSON falls back to image', () {
      final json = _json(image: 'https://x/a.png');
      const urls = ['https://x/a.png'];

      expect(PostResponseDto.fromJson(json).toEntity().imageUrls, urls);
      expect(PostPublicResponseDto.fromJson(json).toEntity().imageUrls, urls);
    });
  });

  group('Post gallery requests', () {
    late Directory dir;
    late List<RequestOptions> requests;
    late List<Object?> sent;
    late PostRepositoryImpl repository;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('post_images');
      requests = [];
      sent = [];
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test'));
      dio.httpClientAdapter = _FakeJsonAdapter(_json(), statusCode: 200);
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options);
            sent.add(options.data);
            handler.next(options);
          },
        ),
      );
      repository = PostRepositoryImpl(dio: dio);
    });

    tearDown(() => dir.deleteSync(recursive: true));

    File file(String name) =>
        File('${dir.path}/$name')..writeAsBytesSync([1, 2, 3]);

    test('create sends one images part per file', () async {
      await repository.createPostWithImages(
        caption: 'Hello',
        imageFiles: [file('a.png'), file('b.png')],
      );

      final form = sent.single as FormData;
      expect(form.files.map((e) => e.key), ['images', 'images']);
    });

    test('update PATCHes the post with remove_image_ids', () async {
      await repository.updatePost(postId: 9, removeImageIds: [4, 7]);

      expect(requests.single.method, 'PATCH');
      expect(requests.single.path, '/api/v1/posts/9/');
      final form = sent.single as FormData;
      expect(
        form.fields
            .where((e) => e.key == 'remove_image_ids')
            .map((e) => e.value),
        ['4', '7'],
      );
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
