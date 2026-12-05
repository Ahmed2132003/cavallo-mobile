import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/features/social/data/dtos/comment_response_dto.dart';
import 'package:social_commerce_app/features/social/data/social_interaction_repository_impl.dart';
import 'package:social_commerce_app/features/social/domain/comment_entity.dart';
import 'package:social_commerce_app/features/social/presentation/comment_list_widget.dart';

import 'fake_social_interaction_repository.dart';

/// Part CN2: comments show the author's real name (`user_public`), never
/// "User #id".
Map<String, dynamic> _json({Object? userPublic = _absent}) {
  final map = <String, dynamic>{
    'id': 7,
    'user': 101,
    'content_type': 'post',
    'object_id': 1,
    'text': 'hello',
    'is_hidden': false,
    'created_at': '2026-09-24T10:00:00Z',
  };
  if (!identical(userPublic, _absent)) {
    map['user_public'] = userPublic;
  }
  return map;
}

const Object _absent = Object();

CommentEntity _comment({
  required int id,
  required String text,
  String authorName = '',
  String? authorAvatarUrl,
}) {
  return CommentEntity(
    id: id,
    userId: 100 + id,
    contentType: 'post',
    objectId: 1,
    text: text,
    isHidden: false,
    createdAt: DateTime.utc(2026, 9, 24, 10),
    authorName: authorName,
    authorAvatarUrl: authorAvatarUrl,
  );
}

Widget _host(FakeSocialInteractionRepository fake) {
  return ProviderScope(
    overrides: [socialInteractionRepositoryProvider.overrideWithValue(fake)],
    child: const MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: CommentListWidget(contentType: 'post', objectId: 1),
        ),
      ),
    ),
  );
}

void main() {
  group('CommentResponseDto user_public', () {
    test('maps display_name and avatar to the entity', () {
      final entity = CommentResponseDto.fromJson(
        _json(
          userPublic: {
            'display_name': '  Mona Ali ',
            'avatar': 'https://cdn.example.com/a.png',
          },
        ),
      ).toEntity();

      expect(entity.authorName, 'Mona Ali');
      expect(entity.authorAvatarUrl, 'https://cdn.example.com/a.png');
      expect(entity.userId, 101);
    });

    test('without user_public gives an empty name and no avatar', () {
      final entity = CommentResponseDto.fromJson(_json()).toEntity();
      expect(entity.authorName, '');
      expect(entity.authorAvatarUrl, isNull);
    });

    test('null user_public is handled', () {
      final entity =
          CommentResponseDto.fromJson(_json(userPublic: null)).toEntity();
      expect(entity.authorName, '');
      expect(entity.authorAvatarUrl, isNull);
    });

    test('an empty avatar string becomes null', () {
      final entity = CommentResponseDto.fromJson(
        _json(userPublic: {'display_name': 'Mona Ali', 'avatar': ''}),
      ).toEntity();
      expect(entity.authorName, 'Mona Ali');
      expect(entity.authorAvatarUrl, isNull);
    });
  });

  group('CommentListWidget author name', () {
    testWidgets('shows the real name and no "User #"', (tester) async {
      final fake = FakeSocialInteractionRepository()
        ..commentsToReturn = [
          _comment(id: 1, text: 'nice post', authorName: 'Mona Ali'),
        ];
      await tester.pumpWidget(_host(fake));
      await tester.pumpAndSettle();

      expect(find.text('Mona Ali'), findsOneWidget);
      expect(find.textContaining('User #'), findsNothing);
    });

    testWidgets('an empty name shows the plain fallback', (tester) async {
      final fake = FakeSocialInteractionRepository()
        ..commentsToReturn = [
          _comment(id: 1, text: 'no name'),
          _comment(id: 2, text: 'blank name', authorName: '   '),
        ];
      await tester.pumpWidget(_host(fake));
      await tester.pumpAndSettle();

      expect(find.text('User'), findsNWidgets(2));
    });

    testWidgets('the user id never shows', (tester) async {
      final fake = FakeSocialInteractionRepository()
        ..commentsToReturn = [
          _comment(id: 1, text: 'one', authorName: 'Mona Ali'),
          _comment(id: 2, text: 'two'),
        ];
      await tester.pumpWidget(_host(fake));
      await tester.pumpAndSettle();

      expect(find.textContaining('#'), findsNothing);
      expect(find.textContaining('101'), findsNothing);
      expect(find.textContaining('102'), findsNothing);
    });
  });
}
