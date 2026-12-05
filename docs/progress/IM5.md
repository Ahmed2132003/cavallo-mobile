## IM5 - Product form: multiple images - STATUS: PARTIAL (2026-12-04)
SUMMARY: IM5 - Product form: multiple images. ProductFormScreen now supports picking many images (max 10, clear error), a grid with remove buttons for new and existing images, a counter, and server errors for `image`, `images` and `remove_image_ids` shown under the grid. The gallery path is used only when images were added or removed; otherwise the old create/update calls run unchanged. Nothing was compiled or run.
FILES: lib/features/products/presentation/own_products_provider.dart (edit); lib/features/products/presentation/product_form_screen.dart (edit); test/features/products/presentation/product_form_images_test.dart (new)
INTERFACES:
- `OwnProductsNotifier.createProductWithImages({required int categoryId, required String name, required String description, required String price, required Currency currency, List<File> imageFiles = const [], bool isActive = true}) -> Future<Product>`
- `OwnProductsNotifier.updateProductWithImages({required int productId, int? categoryId, String? name, String? description, String? price, Currency? currency, bool? isActive, List<File> imageFiles = const [], List<int> removeImageIds = const []}) -> Future<Product>`
- `ProductFormScreen({super.key, Product? existingProduct, Future<List<XFile>> Function()? imagePicker})`
- Widget keys: productForm_addImagesButton, productForm_imageCount, productForm_imageError, productForm_existingImage_<id>, productForm_removeExisting_<id>, productForm_newImage_<index>, productForm_removeNew_<index>, productForm_legacyImage
DECISIONS:
- New strings (Arabic/English) live in a private const map in the screen; no ARB edits. They are the max-images message and the remove tooltip.
- The legacy single `imageUrl` is shown as a read-only tile only when `images` is empty. It does not count toward the 10 limit.
- Tiles are a fixed 96px inside a Wrap.
- Overflow picks keep only what fits and set the error. The error is cleared by a later fitting pick, by removing a tile, or by submit.
DEVIATIONS:
- The context file does not include `product_repository_impl.dart`, so the `ProductGalleryRepository.createProductWithImages` / `updateProductWithImages` signatures are unseen. The notifier calls them with named parameters mirroring the notifier signatures, with `imageFiles` and `removeImageIds`. This is an assumption.
- `own_products_provider.dart` already imports `../data/product_repository_impl.dart`, so no import edit was needed.
- Test fakes for `ProductGalleryRepository` and `ProductVariantRepository` use `noSuchMethod`, because their interfaces are not visible.
- The context lacks lines 110-170 and 300+ of the existing test, so `_categories`, `CategoryNode` and the create-mode submit helper were not visible. To avoid inventing `CategoryNode`, the test overrides the category repository to throw, with `ProviderScope(retry: ...)` disabled. The form then has no category dropdown and edit-mode submit validates.
- Test 1 (create) therefore checks only 3 tiles and `3/10`, and does NOT submit. The create-with-3-files submit assertion was skipped, because create needs a category selection through an unseen `CategoryNode`. The create gallery path (`createProductWithImages`) is untested.
- The edit tests use a push harness (a button that opens the form), so the success `pop` has a route to return to.
- The brief's "grid" is implemented as a Wrap of tiles, which the brief allows.
TESTS: flutter analyze NOT RUN. flutter test NOT RUN. The QUICK shell checks are static greps only and the applier runs them. Widget tests were not executed.
CARRY-OVER: Add a create-mode submit test (3 files reach `createProductWithImages`) once `_categories` or `CategoryNode` is visible. Confirm the gallery repository signatures. On-device check for acceptance: create with 3 gallery images; edit removing one and adding one.
RISKS:
- Widget tests not run. `ProviderScope(retry:)` needs Riverpod 3.x; if the param name differs, the test file will not compile.
- The assumed gallery signatures may mismatch, giving a compile error in `own_products_provider.dart`.
- `Product(images: ...)` is assumed to be a named constructor parameter of type `List<GalleryImage>`.
- Tiles use fixed 96px.
- An XFile injection point was added to the `ProductFormScreen` constructor.
- `Image.network` in tests relies on the errorBuilder when the test HTTP client returns 400.
- `ProductVariantRepository` is assumed to be visible through the two imports copied from the existing test.

FOLLOW-UP (2026-12-05, branch part/IM5b): the create-mode submit test is written: test/features/products/presentation/product_form_images_create_test.dart, 3 testWidgets (3 picked images reach createProductWithImages with category, name, description, price, currency, isActive and the 3 paths in order; 0 images keeps the old createProduct path; picks of 8 then 3 keep and send 10). Its gallery fake `implements ProductGalleryRepository` without noSuchMethod. Gallery signatures CONFIRMED: interface product_repository.dart:75-99, implementation product_repository_impl.dart (class implements both repositories, create 140-165, update 167-194), notifier own_products_provider.dart:132-184; I re-checked the impl signatures myself. No product code changed. One Claude message (account 2, eduviaplatform180, fresh chat), no hand edits. NOT RUN: flutter test and flutter analyze; only grep counts (3 testWidgets, 1 implements). Still open: the on-device check (create with 3 gallery images; edit removing one and adding one). The older product_form_images_test.dart still uses a noSuchMethod fake. IM5 stays unverified until Flutter runs.

