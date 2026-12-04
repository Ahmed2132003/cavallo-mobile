import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:social_commerce_app/core/network/api_failure.dart';
import 'package:social_commerce_app/features/content/data/post_repository_impl.dart';
import 'package:social_commerce_app/features/content/data/reel_repository_impl.dart';
import 'package:social_commerce_app/features/content/domain/moderation_status.dart';
import 'package:social_commerce_app/features/content/domain/post_entity.dart';
import 'package:social_commerce_app/features/content/domain/post_repository.dart';
import 'package:social_commerce_app/features/content/presentation/post_form_screen.dart';

import 'own_content_provider_test.dart'
    show FakePostRepository, FakeReelRepository;

class _FakeGallery implements PostGalleryRepository {
  _FakeGallery({this.error});

  final Object? error;
  int createCalls = 0;
  String? caption;
  List<File>? files;

  @override
  Future<Post> createPostWithImages({
    required String caption,
    List<File> imageFiles = const [],
  }) async {
    createCalls++;
    this.caption = caption;
    files = imageFiles;
    if (error != null) throw error!;
    return const Post(
      id: 1,
      businessId: 1,
      caption: 'c',
      status: ModerationStatus.pendingReview,
    );
  }

  @override
  Future<Post> updatePost({
    required int postId,
    String? caption,
    List<File> imageFiles = const [],
    List<int> removeImageIds = const [],
  }) async => throw UnimplementedError();
}

List<XFile> _picked(int n) => [
  for (var i = 0; i < n; i++) XFile('/tmp/im6_$i.jpg'),
];

bool? _result;

Future<void> _open(
  WidgetTester tester, {
  required _FakeGallery gallery,
  required int pickCount,
  FakePostRepository? posts,
}) async {
  _result = null;
  tester.view.physicalSize = const Size(1200, 4000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, __) => null,
      overrides: [
        postRepositoryProvider.overrideWithValue(posts ?? FakePostRepository()),
        postGalleryRepositoryProvider.overrideWithValue(gallery),
        reelRepositoryProvider.overrideWithValue(FakeReelRepository()),
      ],
      child: MaterialApp(
        home: Builder(
          builder:
              (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    _result = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder:
                            (_) => PostFormScreen(
                              imagePicker: () async => _picked(pickCount),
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
}

Finder _key(String key) => find.byKey(Key(key));

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(_key(key));
  await tester.pumpAndSettle();
  await tester.tap(_key(key));
  await tester.pumpAndSettle();
}

Future<void> _submit(WidgetTester tester) async {
  await tester.enterText(_key('postForm_captionField'), 'Hello');
  await _tap(tester, 'postForm_submitButton');
}

void main() {
  testWidgets('picking 3 files shows 3 tiles and 3/10', (tester) async {
    await _open(tester, gallery: _FakeGallery(), pickCount: 3);
    await _tap(tester, 'postForm_addButton');

    for (var i = 0; i < 3; i++) {
      expect(_key('postForm_tile_$i'), findsOneWidget);
    }
    expect(_key('postForm_tile_3'), findsNothing);
    expect(find.text('3/10'), findsOneWidget);
  });

  testWidgets('submit with 3 files uses the gallery and pops true', (
    tester,
  ) async {
    final gallery = _FakeGallery();
    final posts = FakePostRepository();
    await _open(tester, gallery: gallery, posts: posts, pickCount: 3);
    await _tap(tester, 'postForm_addButton');
    await _submit(tester);

    expect(gallery.createCalls, 1);
    expect(gallery.caption, 'Hello');
    expect(
      gallery.files!.map((f) => f.path).toList(),
      _picked(3).map((x) => x.path).toList(),
    );
    expect(posts.createPostCallCount, 0);
    expect(_result, isTrue);
  });

  testWidgets('removing a tile updates tiles and counter', (tester) async {
    await _open(tester, gallery: _FakeGallery(), pickCount: 3);
    await _tap(tester, 'postForm_addButton');
    await _tap(tester, 'postForm_remove_1');

    expect(_key('postForm_tile_2'), findsNothing);
    expect(find.text('2/10'), findsOneWidget);
  });

  testWidgets('picking 12 keeps 10 and shows the max error', (tester) async {
    await _open(tester, gallery: _FakeGallery(), pickCount: 12);
    await _tap(tester, 'postForm_addButton');

    expect(_key('postForm_tile_9'), findsOneWidget);
    expect(_key('postForm_tile_10'), findsNothing);
    expect(find.text('10/10'), findsOneWidget);
    expect(find.text('You can add at most 10 images.'), findsOneWidget);
  });

  testWidgets('no images uses the plain createPost path', (tester) async {
    final gallery = _FakeGallery();
    final posts = FakePostRepository();
    await _open(tester, gallery: gallery, posts: posts, pickCount: 0);
    await _submit(tester);

    expect(posts.createPostCallCount, 1);
    expect(gallery.createCalls, 0);
    expect(_result, isTrue);
  });

  testWidgets('server images error is shown under the grid', (tester) async {
    final gallery = _FakeGallery(
      error: ValidationFailure(
        message: 'Invalid',
        fields: {
          'images': ['Bad image'],
        },
      ),
    );
    await _open(tester, gallery: gallery, pickCount: 1);
    await _tap(tester, 'postForm_addButton');
    await _submit(tester);

    expect(find.text('Bad image'), findsOneWidget);
    expect(_key('postForm_error'), findsOneWidget);
    expect(_result, isNull);
  });
}
