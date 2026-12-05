## IM7 - Show all images: cards, details, saved, chat preview - STATUS: APPLIED (2026-12-04)
SUMMARY: `PostCard` and `PostDetailScreen` now pass the full `post.imageUrls` to `MediaCarousel`. `ProductDetailScreen` passes `product.imageUrls` through `_ProductImage`. The carousel already hides dots for one image. Saved screen and chat preview are unchanged (see DECISIONS). Three widget test files were added.
FILES:
- lib/features/content/presentation/post_card.dart (edit)
- lib/features/content/presentation/post_detail_screen.dart (edit)
- lib/features/products/presentation/product_detail_screen.dart (edit)
- test/features/content/presentation/post_card_images_test.dart (new)
- test/features/content/presentation/post_detail_images_test.dart (new)
- test/features/products/presentation/product_detail_images_test.dart (new)
INTERFACES:
- `_ProductImage({required List<String> imageUrls, required String label})`, private to product_detail_screen.dart.
- `_PostDetailImage` is removed. `PostDetailScreen` now uses `MediaCarousel(imageUrls: post.imageUrls, aspectRatio: 1)`.
- No public API changed. `MediaCarousel` is untouched.
DECISIONS:
- Saved screen and the chat `_PreviewCard` were not changed. They show one cover from the backend `preview_image_url`, which already is the cover. The backend was not touched.
- `media_carousel.dart` was not edited. It already hides dots for 1 image and uses keys `media_carousel_dot_<i>` for 2+.
- Tests check the widget tree only: `MediaCarousel`, `PageView` (`childrenDelegate.childCount`, `controller.page`) and the dot keys.
- The post detail and product detail tests use `AppTheme.light` and the l10n delegates. `MediaCarousel` reads `context.appColors`, and the old post detail test had no theme.
- The post detail test copies `_FakePostPublicRepository` in a reduced form. It does not import it from the old test, because that class is private.
DEVIATIONS:
- The brief says `PublicPostEntity` and `ProductEntity`. The context shows the classes are `PublicPost` and `Product`, and the tests use those.
- The edit to `post_detail_screen.dart` also deleted the unused `_PostDetailImage`. Its doc comment mentions `PostCard`'s `_PostImage`, which no longer exists in `post_card.dart`, so nothing is left dangling.
- The brief gave no constructor parameter name for the gallery on `PublicPost` or `Product`. The tests use `images: List<GalleryImage>`, from the brief's wording ("images empty") and the `GalleryImage` type in the context. See RISKS.
TESTS: `flutter analyze` NOT RUN. `flutter test` (all 3 new files) NOT RUN. Full `flutter analyze` and `flutter test` NOT RUN. Android device check NOT RUN. No Flutter SDK was available to me.
CARRY-OVER: None. Run FULL and the Android swipe check.
RISKS:
- The new tests assume the constructor parameter `images:` on `PublicPost` and `Product`. If the field is named differently, all three test files will not compile. The fix is a one-word rename in `_post`, `_product` and the inline `PublicPost(...)` calls.
- `PostCard` or `PostDetailScreen` may contain another `PageView`. The post card test narrows its finder to descendants of `MediaCarousel`, but the `PostDetailScreen` test does not look for a `PageView` at all.
- The swipe checks assume left-to-right (`en`) and a drag of -300 px on a 400 px viewport. Arabic RTL is not covered by these tests.
- `pumpAndSettle` on `PostDetailScreen` assumes the comments section settles with `FakeSocialInteractionRepository`. The old test pumps the same way.
- Both new detail tests assume the detail screens need no providers beyond the ones overridden. `ProductDetailScreen` may read the social provider when it builds Save, so the product test may need the social override that `product_detail_p114_test.dart` uses.
- Several EDIT blocks target the same file (`post_detail_screen.dart` has three, `product_detail_screen.dart` has two). The applier must apply them in order. The two class-removal edits use the `  }` line above the closing `}` as their ANCHOR.
- The files are CRLF, and the BEFORE text is copied from the LF-normalised context.

APPLIER NOTE (2026-12-04): one Claude message (account 6, fresh chat); GPT analyst step skipped, brief written by the orchestrating agent; base part/IM6 (APPLIED, unverified). No hand edits to the patch. Claude's answer was read from the chat's raw message text (the page text had smart quotes). Checked by hand: PublicPost and Product exist with images:, the provider names and imports used by the tests exist, no other file uses _PostDetailImage. NOT RUN: flutter analyze, flutter test, device check (no Flutter SDK here). Saved screen and chat preview were not changed on purpose: they show one cover from the backend preview_image_url.
