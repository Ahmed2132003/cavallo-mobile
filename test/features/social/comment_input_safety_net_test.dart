import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/core/theme/app_theme.dart';
import 'package:social_commerce_app/features/auth/domain/user_entity.dart';
import 'package:social_commerce_app/features/auth/presentation/session_provider.dart';
import 'package:social_commerce_app/features/social/data/social_interaction_repository_impl.dart';
import 'package:social_commerce_app/features/social/domain/comment_entity.dart';
import 'package:social_commerce_app/features/social/presentation/comment_input_widget.dart';
import 'package:social_commerce_app/features/social/presentation/comment_list_provider.dart';
import 'package:social_commerce_app/features/social/presentation/comments_section.dart';
import 'package:social_commerce_app/l10n/app_localizations.dart';

import 'fake_social_interaction_repository.dart';

/// Part CN2b: widget tests for the safety net in CommentInputWidget. When the
/// create-comment response has no author name, the new comment gets the
/// signed-in user's display name and avatar. A name from the response always
/// wins. A missing or failing session never blocks posting.

class _FakeSession extends SessionNotifier {
  _FakeSession(this._user);

  final User? _user;

  @override
  Future<User?> build() async => _user;
}

class _FailingSession extends SessionNotifier {
  @override
  Future<User?> build() async => throw StateError('no session');
}

/// Same as the shared fake, but the create response already carries a name.
class _NamedResponseRepository extends FakeSocialInteractionRepository {
  @override
  Future<CommentEntity> createComment({
    required String contentType,
    required int objectId,
    required String text,
  }) async {
    calls.add('createComment:$contentType:$objectId');
    return CommentEntity(
      id: 99,
      userId: 1,
      contentType: contentType,
      objectId: objectId,
      text: text,
      isHidden: false,
      createdAt: DateTime.utc(2026, 9, 24, 12),
      authorName: 'Response Name',
    );
  }
}

User _user({String displayName = '', String? avatarUrl}) => User(
  id: 1,
  email: 'sara@example.com',
  accountType: AccountType.customer,
  isModerator: false,
  isStaff: false,
  displayName: displayName,
  avatarUrl: avatarUrl,
);

Widget _host(
  FakeSocialInteractionRepository fake,
  SessionNotifier Function() session, {
  bool inputOnly = false,
}) {
  return ProviderScope(
    overrides: [
      socialInteractionRepositoryProvider.overrideWithValue(fake),
      sessionProvider.overrideWith(session),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (BuildContext context) => Scaffold(
          body: inputOnly
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: CommentInputWidget(contentType: 'post', objectId: 1),
                )
              : Center(
                  child: ElevatedButton(
                    onPressed: () => showCommentsSheet(
                      context,
                      contentType: 'post',
                      objectId: 1,
                    ),
                    child: const Text('open'),
                  ),
                ),
        ),
      ),
    ),
  );
}

/// The session is read (not watched) when posting, so it must already be
/// loaded. This starts it and lets it finish, as the running app has done.
Future<void> _primeSession(WidgetTester tester) async {
  final ProviderContainer container = ProviderScope.containerOf(
    tester.element(find.byType(MaterialApp)),
  );
  container.read(sessionProvider);
  await tester.pump();
  await tester.pump();
}

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> _post(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.tap(find.byIcon(Icons.send));
  await tester.pumpAndSettle();
}

void main() {
  group('CommentInputWidget safety net', () {
    testWidgets('empty response name: shows the trimmed session name',
        (WidgetTester tester) async {
      final FakeSocialInteractionRepository fake =
          FakeSocialInteractionRepository()..commentsToReturn = [];
      await tester.pumpWidget(
        _host(fake, () => _FakeSession(_user(displayName: '  Sara Ahmed '))),
      );
      await _primeSession(tester);
      await _openSheet(tester);
      await _post(tester, 'my comment');

      expect(fake.calls, contains('createComment:post:1'));
      expect(find.text('my comment'), findsOneWidget);
      expect(find.text('Sara Ahmed'), findsOneWidget);
      expect(find.text('User'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('response with a name: the session name is not used',
        (WidgetTester tester) async {
      final FakeSocialInteractionRepository fake =
          _NamedResponseRepository()..commentsToReturn = [];
      await tester.pumpWidget(
        _host(fake, () => _FakeSession(_user(displayName: 'Sara Ahmed'))),
      );
      await _primeSession(tester);
      await _openSheet(tester);
      await _post(tester, 'my comment');

      expect(find.text('Response Name'), findsOneWidget);
      expect(find.text('Sara Ahmed'), findsNothing);
      expect(find.text('User'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('blank session name: the plain fallback shows once',
        (WidgetTester tester) async {
      final FakeSocialInteractionRepository fake =
          FakeSocialInteractionRepository()..commentsToReturn = [];
      await tester.pumpWidget(
        _host(fake, () => _FakeSession(_user(displayName: '   '))),
      );
      await _primeSession(tester);
      await _openSheet(tester);
      await _post(tester, 'my comment');

      expect(find.text('my comment'), findsOneWidget);
      expect(find.text('User'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('failing session: posting still works with the fallback',
        (WidgetTester tester) async {
      final FakeSocialInteractionRepository fake =
          FakeSocialInteractionRepository()..commentsToReturn = [];
      await tester.pumpWidget(_host(fake, _FailingSession.new));
      await _primeSession(tester);
      await _openSheet(tester);
      await _post(tester, 'my comment');

      expect(fake.calls, contains('createComment:post:1'));
      expect(find.text('my comment'), findsOneWidget);
      expect(find.text('User'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('session avatar is copied onto the new comment (provider level)',
        (WidgetTester tester) async {
      // Input widget only (no list), so no network image is ever built.
      final FakeSocialInteractionRepository fake =
          FakeSocialInteractionRepository()..commentsToReturn = [];
      await tester.pumpWidget(
        _host(
          fake,
          () => _FakeSession(
            _user(
              displayName: 'Sara Ahmed',
              avatarUrl: 'https://example.com/a.png',
            ),
          ),
          inputOnly: true,
        ),
      );
      await _primeSession(tester);
      await _post(tester, 'my comment');

      final ProviderContainer container = ProviderScope.containerOf(
        tester.element(find.byType(CommentInputWidget)),
      );
      final CommentListState state = container.read(
        commentListProvider((contentType: 'post', objectId: 1)),
      );

      expect(state.items, hasLength(1));
      expect(state.items.first.text, 'my comment');
      expect(state.items.first.authorName, 'Sara Ahmed');
      expect(state.items.first.authorAvatarUrl, 'https://example.com/a.png');
      expect(tester.takeException(), isNull);
    });
  });
}
