import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/core/network/paginated_response.dart';
import 'package:social_commerce_app/core/theme/app_theme.dart';
import 'package:social_commerce_app/core/widgets/gallery_image.dart';
import 'package:social_commerce_app/core/widgets/media_carousel.dart';
import 'package:social_commerce_app/features/content/data/post_public_repository.dart';
import 'package:social_commerce_app/features/content/domain/post_public_repository.dart';
import 'package:social_commerce_app/features/content/domain/public_post_entity.dart';
import 'package:social_commerce_app/features/content/presentation/post_detail_screen.dart';
import 'package:social_commerce_app/features/social/data/social_interaction_repository_impl.dart';
import 'package:social_commerce_app/l10n/app_localizations.dart';

import '../../social/fake_social_interaction_repository.dart';

/// Part IM7: the post detail screen shows the gallery in a [MediaCarousel].
class _FakePostPublicRepository implements PostPublicRepository {
  _FakePostPublicRepository(this.result);

  final PublicPost? result;

  @override
  Future<PublicPost?> fetchPublicPost(int id) async => result;

  @override
  Future<PaginatedResponse<PublicPost>> fetchBusinessPosts(
    int businessId,
  ) async => const PaginatedResponse<PublicPost>(
    results: [],
    next: null,
    previous: null,
  );
}

List<GalleryImage> _gallery(int count) => <GalleryImage>[
  for (int i = 0; i < count; i++)
    GalleryImage(id: i + 1, url: 'https://example.com/d$i.jpg', position: i),
];

Future<void> _pumpScreen(WidgetTester tester, PublicPost post) async {
  tester.view.physicalSize = const Size(400, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        postPublicRepositoryProvider.overrideWithValue(
          _FakePostPublicRepository(post),
        ),
        socialInteractionRepositoryProvider.overrideWithValue(
          FakeSocialInteractionRepository(),
        ),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.light,
        home: const PostDetailScreen(postId: '501'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _dots() => find.byWidgetPredicate(
  (Widget w) =>
      w.key is ValueKey<String> &&
      (w.key! as ValueKey<String>).value.startsWith('media_carousel_dot_'),
);

void main() {
  group('PostDetailScreen (IM7) - gallery', () {
    testWidgets('3 images: MediaCarousel with 3 urls and 3 dots', (
      tester,
    ) async {
      final PublicPost post = PublicPost(
        id: 501,
        businessId: 7,
        caption: 'Gallery post.',
        images: _gallery(3),
      );
      await _pumpScreen(tester, post);

      final MediaCarousel carousel = tester.widget<MediaCarousel>(
        find.byType(MediaCarousel),
      );
      expect(carousel.imageUrls, <String>[
        'https://example.com/d0.jpg',
        'https://example.com/d1.jpg',
        'https://example.com/d2.jpg',
      ]);
      expect(carousel.aspectRatio, 1);
      expect(_dots(), findsNWidgets(3));
    });

    testWidgets('1 image: no dots', (tester) async {
      final PublicPost post = PublicPost(
        id: 501,
        businessId: 7,
        caption: 'Single image post.',
        images: _gallery(1),
      );
      await _pumpScreen(tester, post);

      expect(find.byType(MediaCarousel), findsOneWidget);
      expect(_dots(), findsNothing);
    });
  });
}
