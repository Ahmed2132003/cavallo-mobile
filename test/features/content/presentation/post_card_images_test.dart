import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/core/theme/app_theme.dart';
import 'package:social_commerce_app/core/widgets/gallery_image.dart';
import 'package:social_commerce_app/core/widgets/media_carousel.dart';
import 'package:social_commerce_app/features/content/domain/public_post_entity.dart';
import 'package:social_commerce_app/features/content/presentation/post_card.dart';
import 'package:social_commerce_app/features/social/data/social_interaction_repository_impl.dart';
import 'package:social_commerce_app/l10n/app_localizations.dart';

import '../../social/fake_social_interaction_repository.dart';

/// Part IM7: [PostCard] feeds the whole gallery to [MediaCarousel].
/// Asserts on the widget tree (carousel, PageView, dot keys), not pixels.
List<GalleryImage> _gallery(int count) => <GalleryImage>[
  for (int i = 0; i < count; i++)
    GalleryImage(id: i + 1, url: 'https://example.com/p$i.jpg', position: i),
];

PublicPost _post({List<GalleryImage> images = const <GalleryImage>[], String? imageUrl}) {
  return PublicPost(
    id: 701,
    businessId: 7,
    caption: 'New arrivals just landed.',
    imageUrl: imageUrl,
    images: images,
  );
}

Future<void> _pump(WidgetTester tester, PublicPost post) async {
  tester.view.physicalSize = const Size(400, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        socialInteractionRepositoryProvider.overrideWithValue(
          FakeSocialInteractionRepository(),
        ),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: PostCard(post: post, businessName: 'Al Ananka Store'),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

Finder _dots() => find.byWidgetPredicate(
  (Widget w) =>
      w.key is ValueKey<String> &&
      (w.key! as ValueKey<String>).value.startsWith('media_carousel_dot_'),
);

Finder _pagerFinder() => find.descendant(
  of: find.byType(MediaCarousel),
  matching: find.byType(PageView),
);

int _pageCount(WidgetTester tester) {
  final PageView pager = tester.widget<PageView>(_pagerFinder());
  return (pager.childrenDelegate as SliverChildBuilderDelegate).childCount!;
}

void main() {
  group('PostCard (IM7) - gallery', () {
    testWidgets('3 images: 3 dots, 3 pages, swipe moves to page 2', (
      tester,
    ) async {
      await _pump(tester, _post(images: _gallery(3)));

      expect(_dots(), findsNWidgets(3));
      expect(_pageCount(tester), 3);
      expect(tester.widget<PageView>(_pagerFinder()).controller?.page, 0);

      await tester.drag(_pagerFinder(), const Offset(-300, 0));
      await tester.pumpAndSettle();

      expect(tester.widget<PageView>(_pagerFinder()).controller?.page, 1);
    });

    testWidgets('exactly 1 image: no dots', (tester) async {
      await _pump(tester, _post(images: _gallery(1)));

      expect(find.byType(MediaCarousel), findsOneWidget);
      expect(_pageCount(tester), 1);
      expect(_dots(), findsNothing);
    });

    testWidgets('0 images: placeholder icon, no dots', (tester) async {
      await _pump(tester, _post());

      expect(find.byIcon(Icons.image_outlined), findsOneWidget);
      expect(_pagerFinder(), findsNothing);
      expect(_dots(), findsNothing);
    });

    testWidgets('legacy post with only imageUrl: one image, no dots', (
      tester,
    ) async {
      await _pump(tester, _post(imageUrl: 'https://example.com/legacy.jpg'));

      expect(_pageCount(tester), 1);
      expect(_dots(), findsNothing);
      expect(find.byIcon(Icons.image_outlined), findsNothing);
    });
  });
}
