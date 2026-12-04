## IM6 - Post form: multiple images - STATUS: APPLIED (2026-12-04)
SUMMARY: PostFormScreen now accepts up to 10 images, added several at a time, each removable, with a counter. Server errors for `image` and `images` show under the grid. With no images it calls `createPost` as before; with one or more it calls `createPostWithImages`. The quota dialog, general error and `pop(true)` paths are kept. The form is still create-only.
FILES:
- lib/core/widgets/multi_image_picker.dart (new)
- lib/features/content/presentation/own_content_provider.dart (edit)
- lib/features/content/presentation/post_form_screen.dart (edit)
- test/features/content/presentation/post_form_images_test.dart (new)
INTERFACES:
- `MultiImagePicker({Key? key, required List<File> files, required int maxImages, required VoidCallback? onAdd, required void Function(int index) onRemove, String? errorText, String? addLabel, String? removeTooltip, String keyPrefix = 'multiImage'})` in lib/core/widgets/multi_image_picker.dart
- `OwnContentNotifier.createPostWithImages({required String caption, List<File> imageFiles = const []}) -> Future<void>`
- `PostFormScreen({Key? key, Future<List<XFile>> Function()? imagePicker})`
- Widget keys: `<prefix>_addButton`, `<prefix>_count`, `<prefix>_tile_<index>`, `<prefix>_remove_<index>`, `<prefix>_error`; the post form uses prefix `postForm`
- **For the next part:** reuse `MultiImagePicker`. It has no Riverpod or l10n dependency, so the caller passes the strings.
DECISIONS:
- The max-images message and remove tooltip are in a private Arabic/English map in the screen. No ARB edits.
- The add button reuses `contentFormChooseImage`, and the section label stays `contentFormImageLabel`.
- Extra picks beyond 10 are dropped and the max message is shown. Removing an image or a later pick that fits clears it.
- Removing is ignored while submitting, and the add button is disabled.
- A single image also goes through the gallery path (`images` field).
- The test imports `FakePostRepository` and `FakeReelRepository` from own_content_provider_test.dart instead of copying them.
DEVIATIONS:
- QUICK holds static checks only, because the applier has no Flutter SDK. The brief's flutter commands moved to FULL.
- No import was added to own_content_provider.dart. Its import lines are not in the context; it already uses `postRepositoryProvider`, so `post_repository_impl.dart` is assumed to be imported without a `show` clause.
- The old doc comment about the single-image UX was left in place, with a note that IM6 supersedes it.
- `contentFormChangeImage` and `commonRemove` are no longer used by this screen. The ARB files are unchanged.
TESTS: flutter analyze NOT RUN. flutter test NOT RUN. Static checks NOT RUN. Android device check NOT RUN.
CARRY-OVER:
- Run FULL and the Android check (create a post with 3 images).
- ProductFormScreen still has its own private grid; moving it to `MultiImagePicker` would be a later part.
RISKS:
- The `ValidationFailure(message:, fields:)` constructor is not in the context and is guessed. If it differs, the whole new test file will not compile.
- `ProviderScope(retry:)`, `overrideWithValue`, and `reelRepositoryProvider` being a plain `Provider` are assumed for Riverpod 3.3.2.
- `pickMultiImage(imageQuality:)` is assumed to return `Future<List<XFile>>`, the same call IM5 used (also never run).
- The test `MaterialApp` has no localization delegates, following IM5's unrun test. If `context.l10n` requires them, add `AppLocalizations.localizationsDelegates` and `supportedLocales`.
- `CavalloAppBar`, `AppButton` or `AppTextField` may need providers or theme setup that the test does not supply.
- `postForm_pickImageButton` and `postForm_removeImageButton` are gone. Existing tests may use them: grep test/features/content (especially any `post_form_screen_test.dart`) and the router and reachability tests.
- The EDIT blocks assume the applier handles CRLF files and several EDIT blocks for the same file, applied in order.

APPLIER NOTE (2026-12-04): one Claude message (account 1, fresh chat); GPT analyst step skipped, brief written by the orchestrating agent; base part/IM5 (PARTIAL, unverified). No hand edits to the patch. Checked by hand: ValidationFailure(message, fields) exists; own_content_provider.dart already imports post_repository_impl.dart; only app_router.dart builds PostFormScreen (const, still valid); no other file uses the removed postForm_pickImageButton / postForm_removeImageButton keys. NOT RUN: flutter analyze, flutter test, device check (no Flutter SDK here).
Report header normalised by hand (PART/STATUS lines only) so progress.py could parse it; Claude's own STATUS was PARTIAL only because nothing could be compiled or run; recorded APPLIED, not VERIFIED.
