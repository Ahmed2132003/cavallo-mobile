import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/core/theme/app_theme.dart';
import 'package:social_commerce_app/core/widgets/featured_badge.dart';
import 'package:social_commerce_app/features/business_profile/data/business_profile_public_repository.dart';
import 'package:social_commerce_app/features/business_profile/domain/business_profile_entity.dart';
import 'package:social_commerce_app/features/business_profile/domain/business_profile_public_repository.dart';
import 'package:social_commerce_app/features/content/domain/public_post_entity.dart';
import 'package:social_commerce_app/features/content/domain/public_reel_entity.dart';
import 'package:social_commerce_app/features/search/domain/search_result_entity.dart';
import 'package:social_commerce_app/features/search/presentation/search_result_card.dart';
import 'package:social_commerce_app/l10n/app_localizations.dart';

/// The post and reel rows the search list gained with the backend's
/// `result_type: post|reel` results. Business and product rows keep
/// their own coverage in `search_p114_test.dart`.
///
/// Hand-rolled fake only, same convention as the rest of this project:
/// the row resolves its business name through
/// `businessProfilePublicProvider`, so the fake public-profile
/// repository is what names the business here.

class _FakeBusinessProfilePublicRepository
    implements BusinessProfilePublicRepository {
  _FakeBusinessProfilePublicRepository(this.namesById);

  final Map<int, String> namesById;

  @override
  Future<BusinessProfile?> fetchPublicProfile(int id) async {
    final name = namesById[id];
    if (name == null) return null;
    return BusinessProfile(
      id: id,
      businessName: name,
      businessType: BusinessType.trader,
      country: 'Egypt',
      city: 'Cairo',
      isVerified: false,
    );
  }
}

PublicPost _post({
  int id = 900,
  String caption = 'New cotton drop',
  bool featured = false,
}) => PublicPost(
  id: id,
  businessId: 7,
  caption: caption,
  imageUrl: 'https://cdn.example.com/posts/900.png',
  isFeatured: featured,
);

PublicReel _reel({
  int id = 901,
  String caption = 'Factory tour',
  bool featured = false,
}) => PublicReel(
  id: id,
  businessId: 7,
  caption: caption,
  thumbnailUrl: 'https://cdn.example.com/reels/901_thumb.png',
  isFeatured: featured,
);

Widget _cards(
  List<SearchResult> results, {
  Map<int, String> businessNames = const {7: 'Cairo Textiles'},
  void Function(SearchResult result)? onTap,
}) {
  return ProviderScope(
    overrides: [
      businessProfilePublicRepositoryProvider.overrideWithValue(
        _FakeBusinessProfilePublicRepository(businessNames),
      ),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.light,
      home: Scaffold(
        body: ListView(
          children: [
            for (final SearchResult r in results)
              SearchResultCard(result: r, onTap: () => onTap?.call(r)),
          ],
        ),
      ),
    ),
  );
}

void main() {
  final AppLocalizations en = lookupAppLocalizations(const Locale('en'));

  group('post and reel result rows', () {
    testWidgets('a post row shows its caption and who posted it', (
      tester,
    ) async {
      await tester.pumpWidget(_cards([PostSearchResult(_post())]));
      await tester.pumpAndSettle();

      expect(find.text('New cotton drop'), findsOneWidget);
      expect(
        find.text(en.feedPostMediaLabel('Cairo Textiles')),
        findsOneWidget,
      );
      expect(find.byType(FeaturedBadge), findsNothing);
    });

    testWidgets('a reel row shows its caption, a Reel label and the video '
        'badge', (tester) async {
      await tester.pumpWidget(_cards([ReelSearchResult(_reel())]));
      await tester.pumpAndSettle();

      expect(find.text('Factory tour'), findsOneWidget);
      expect(find.text(en.feedReelMediaLabel('Cairo Textiles')), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    });

    testWidgets('an empty caption falls back to the Post by line as the '
        'title', (tester) async {
      await tester.pumpWidget(
        _cards([PostSearchResult(_post(caption: '   '))]),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(en.feedPostMediaLabel('Cairo Textiles')),
        findsOneWidget,
      );
    });

    testWidgets('an unknown business still renders the row', (tester) async {
      await tester.pumpWidget(
        _cards(
          [PostSearchResult(_post())],
          businessNames: const <int, String>{},
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('New cotton drop'), findsOneWidget);
      expect(
        find.text(en.feedPostMediaLabel(en.businessUnknownName)),
        findsOneWidget,
      );
    });

    testWidgets('a Featured post row carries the badge, an organic one does '
        'not', (tester) async {
      await tester.pumpWidget(
        _cards([
          PostSearchResult(_post(id: 1, featured: true)),
          ReelSearchResult(_reel(id: 2)),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FeaturedBadge), findsOneWidget);
    });

    testWidgets('tapping a post row calls onTap with that result', (
      tester,
    ) async {
      final List<int> tapped = <int>[];
      await tester.pumpWidget(
        _cards(
          [PostSearchResult(_post(id: 900))],
          onTap: (SearchResult r) => tapped.add(r.id),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('New cotton drop'));

      expect(tapped, <int>[900]);
    });

    testWidgets('a content row is at least 72 logical pixels tall', (
      tester,
    ) async {
      await tester.pumpWidget(_cards([PostSearchResult(_post())]));
      await tester.pumpAndSettle();

      expect(
        tester.getSize(find.byType(SearchResultCard)).height,
        greaterThanOrEqualTo(72),
      );
    });
  });
}
