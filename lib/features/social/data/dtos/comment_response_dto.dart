import '../../domain/comment_entity.dart';

/// Part P-058 scope: parses `CommentSerializer`'s exact wire shape
/// (`social/serializers.py`, confirmed against real backend source):
/// `{id, user, content_type, object_id, text, is_hidden, created_at,
/// user_public}`; `user_public` is `{display_name, avatar}` (Part CN1).
class CommentResponseDto {
  const CommentResponseDto({
    required this.id,
    required this.user,
    required this.contentType,
    required this.objectId,
    required this.text,
    required this.isHidden,
    required this.createdAt,
    this.authorName = '',
    this.authorAvatarUrl,
  });

  final int id;
  final int user;
  final String contentType;
  final int objectId;
  final String text;
  final bool isHidden;
  final DateTime createdAt;

  /// `user_public.display_name`, trimmed. Empty when missing.
  final String authorName;

  /// `user_public.avatar`; null when missing or an empty string.
  final String? authorAvatarUrl;

  factory CommentResponseDto.fromJson(Map<String, dynamic> json) {
    final rawPublic = json['user_public'];
    var authorName = '';
    String? authorAvatarUrl;
    if (rawPublic is Map) {
      final name = rawPublic['display_name'];
      if (name is String) {
        authorName = name.trim();
      }
      final avatar = rawPublic['avatar'];
      if (avatar is String && avatar.trim().isNotEmpty) {
        authorAvatarUrl = avatar.trim();
      }
    }
    return CommentResponseDto(
      id: json['id'] as int,
      user: json['user'] as int,
      contentType: json['content_type'] as String,
      objectId: json['object_id'] as int,
      text: json['text'] as String,
      isHidden: json['is_hidden'] as bool,
      createdAt: DateTime.parse(json['created_at'] as String),
      authorName: authorName,
      authorAvatarUrl: authorAvatarUrl,
    );
  }

  CommentEntity toEntity() => CommentEntity(
    id: id,
    userId: user,
    contentType: contentType,
    objectId: objectId,
    text: text,
    isHidden: isHidden,
    createdAt: createdAt,
    authorName: authorName,
    authorAvatarUrl: authorAvatarUrl,
  );
}
