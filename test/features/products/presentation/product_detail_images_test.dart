import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/core/network/paginated_response.dart';
import 'package:social_commerce_app/core/theme/app_theme.dart';
import 'package:social_commerce_app/core/widgets/gallery_image.dart';
import 'package:social_commerce_app/core/widgets/media_carousel.dart';
import 'package:social_commerce_app/features/products/data/product_public_repository.dart';
import 'package:social_commerce_app/features/products/domain/product_entity.dart';
import 'package:social_commerce_app/features/products/domain/product_public_repository.dart';
import 'package:social_commerce_app/features/products/presentation/product_detail_screen.dart';
import 'package:social_commerce_app/l10n/app_localizations.dart';

/// Part IM7: the product detail screen shows the gallery in a [MediaCarousel].
class _FakeProductRepository implements ProductPublicRepository {
  _FakeProductRepository(this.result);

  final Product? result;

  @override
  Future<Product?> fetchPublicProduct(int id) async => result;

  @override
  Future<PaginatedResponse<Product>> fetchBusinessProducts(int businessId) {
    throw UnimplementedError('not used by ProductDetailScreen');
  }
}

List<GalleryImage> _gallery(int count) => <GalleryImage>[
  for (int i = 0; i < count; i++)
    GalleryImage(id: i + 1, url: 'https://example.com/g$i.jpg', position: i),
];

Product _product(List<GalleryImage> images) {
  return Product(
    id: 10,
    businessId: 7,
    categoryId: 3,
    name: 'Cotton T-Shirt',
    description: 'Plain white cotton t-shirt.',
    price: '199.99',
    currency: Currency.egp,
    images: images,
  );
}

Future<void> _pumpScreen(WidgetTester tester, Product product) async {
  tester.view.physicalSize = const Size(400, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        productPublicRepositoryProvider.overrideWithValue(
          _FakeProductRepository(product),
        ),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.light,
        home: const ProductDetailScreen(productId: '10'),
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
  group('ProductDetailScreen (IM7) - gallery', () {
    testWidgets('3 images: MediaCarousel with 3 urls and 3 dots, swipes', (
      tester,
    ) async {
      await _pumpScreen(tester, _product(_gallery(3)));

      final MediaCarousel carousel = tester.widget<MediaCarousel>(
        find.byType(MediaCarousel),
      );
      expect(carousel.imageUrls.length, 3);
      expect(_dots(), findsNWidgets(3));

      final Finder pager = find.descendant(
        of: find.byType(MediaCarousel),
        matching: find.byType(PageView),
      );
      await tester.drag(pager, const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(tester.widget<PageView>(pager).controller?.page, 1);
    });

    testWidgets('1 image: no dots', (tester) async {
      await _pumpScreen(tester, _product(_gallery(1)));

      expect(find.byType(MediaCarousel), findsOneWidget);
      expect(_dots(), findsNothing);
    });

    testWidgets('no images: inventory placeholder, no carousel', (
      tester,
    ) async {
      await _pumpScreen(tester, _product(const <GalleryImage>[]));

      expect(find.byIcon(Icons.inventory_2_outlined), findsOneWidget);
      expect(find.byType(MediaCarousel), findsNothing);
      expect(_dots(), findsNothing);
    });
  });
}
