## CN2 - Comments: show the user name, not 'User #id' - STATUS: APPLIED (2026-12-05)

SUMMARY:
- `CommentResponseDto` reads `user_public` defensively: missing or null gives `''` and a null avatar; the name is trimmed; an empty avatar string becomes null.
- `CommentEntity` has `authorName` (default `''`) and `authorAvatarUrl`, included in `copyWith`, `==` and `hashCode`. The KNOWN GAP doc is replaced by one line.
- `_CommentTile` shows the trimmed name, else `l10n.commentsAuthorFallback`, and passes `imageUrl`, `name` and `semanticLabel` to `AppAvatar`. The KNOWN GAP comment is removed.
- `commentsAuthorFallback` is now a plain string (`User` / `مستخدم`) with no placeholders, hand-edited in the ARB files and the three generated l10n files.
- `comment_input_widget.dart` has the safety net: if `created.authorName` is empty, it takes the session user's name and avatar.

FILES:
- lib: `comment_response_dto.dart`, `comment_entity.dart`, `comment_list_widget.dart`, `comment_input_widget.dart`
- l10n: `app_ar.arb`, `app_en.arb`, `app_localizations.dart`, `app_localizations_ar.dart`, `app_localizations_en.dart`
- tests: `comments_sheet_p114_test.dart` (edited), `post_detail_screen_test.dart` (edited), `comment_author_name_test.dart` (NEW)

INTERFACES:
- `CommentEntity({..., String authorName = '', String? authorAvatarUrl})`
- `CommentEntity.copyWith({..., String? authorName, String? authorAvatarUrl})`
- `CommentResponseDto({..., String authorName = '', String? authorAvatarUrl})`
- `AppLocalizations.commentsAuthorFallback` is now a `String` getter (no argument).

DECISIONS:
- The fallback text is only `User` / `مستخدم`, not "مستخدم / User".
- `copyWith(authorAvatarUrl: null)` cannot clear the avatar; that is not needed here.
- The safety-net session read is wrapped in try/catch so a session that cannot load never breaks posting.

DEVIATIONS:
- The brief said about 8 files; this patch has 12. The extra four are the three generated l10n files plus `post_detail_screen_test.dart`.
- `post_detail_screen_test.dart` asserted `find.text('User #42')`, which would break. It now asserts `User #42` is absent and `User` appears once. This was not in the brief; the context file shows the assertion.
- In `comments_sheet_p114_test.dart` the two fixture comments both have no name, so both now show the fallback. The assertion is therefore `findsNWidgets(2)`, not the single-argument-free `findsOneWidget` the brief implied.
- `comment_list_provider.dart` is unchanged.

TESTS: NOT RUN (analyze and test commands above).
- Added DTO tests: with `user_public`, absent, null, and empty avatar.
- Added widget tests: real name, plain fallback (empty and blank), and no `#`/id text.

CARRY-OVER:
- Test (d), the input widget adding a comment that shows the session display name, is not written. It needs a `sessionProvider` override, and `SessionNotifier` is not in the context file.
- Other tests may still assert `User #<id>` or call `commentsAuthorFallback(...)` with an argument. Only the files in the context were checked. The QUICK `Select-String` command finds any remaining ones.

RISKS:
- In existing tests that use the fake repository, `created.authorName` is empty, so the safety net reads `sessionProvider` without an override. If `SessionNotifier` touches platform storage, that could add noise there. The read is in try/catch and its build errors should be captured by Riverpod, but this is unverified.
- `find.text('User')` in `post_detail_screen_test.dart` assumes no other exact `User` text on that screen.
- The hand-edited l10n files must match gen-l10n output. Run `flutter gen-l10n` once in a Flutter environment and confirm the diff is empty.
- Arabic RTL layout and initials rendering in `AppAvatar` for Arabic names are not visually checked.
- Android validated only in principle; iOS was not touched.

APPLIER NOTE (2026-12-04): one Claude message (account 7, fresh chat); GPT analyst step skipped, brief written by the orchestrating agent; base part/IM7 (APPLIED, unverified). No hand edits to the patch. Claude's answer was read from the chat's raw message text. Checked by hand: both ARB files are valid JSON; session_provider.dart declares sessionProvider as AsyncNotifierProvider<SessionNotifier, User?>; no other test uses 'User #' or commentsAuthorFallback with an argument. Missing on purpose: test (d) for the input-widget safety net, because SessionNotifier was not in Claude's context, so no session override could be written without guessing. Backend CN1 already returns user_public on create, so a just-posted comment shows the name without the safety net. NOT RUN: flutter analyze, flutter test, device check (no Flutter SDK here).

FOLLOW-UP (2026-12-05, branch part/CN2b): the missing test (d) is written: test/features/social/comment_input_safety_net_test.dart, 5 testWidgets (session name with trim, response name wins over the session, blank session name, failing session, avatar copy-over). One Claude message (account eduviaplatform6), no hand edits. NOT RUN: flutter test and flutter analyze. The CARRY-OVER entry for test (d) is resolved. Product note: the safety net reads the session with ref.read(...).value, so on a cold start while the session is still loading it falls back to the l10n text.
