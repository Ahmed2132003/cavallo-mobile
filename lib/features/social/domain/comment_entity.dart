/// Part P-058 scope: domain representation of a `social.Comment` row,
/// mirroring `CommentSerializer`'s exact field set
/// (`social/serializers.py`, Part P-055) — confirmed against the real
/// backend source, not assumed from the master plan.
///
/// The author name and avatar come from the backend's `user_public` object
/// (Part CN1); `userId` stays the bare integer pk.
library;

class CommentEntity {
  const CommentEntity({
    required this.id,
    required this.userId,
    required this.contentType,
    required this.objectId,
    required this.text,
    required this.isHidden,
    required this.createdAt,
    this.authorName = '',
    this.authorAvatarUrl,
  });

  final int id;
  final int userId;

  /// Lowercase wire value, e.g. `"post"` / `"reel"` — matches
  /// `SocialInteractionRepository`'s own `contentType` parameters
  /// verbatim, no local re-mapping.
  final String contentType;
  final int objectId;
  final String text;

  /// Display name of the author (`user_public.display_name`). Empty when the
  /// backend sent none; the UI then shows the plain fallback.
  final String authorName;

  /// Author's photo URL (`user_public.avatar`), or null.
  final String? authorAvatarUrl;

  /// `true` only when this comment has crossed
  /// `COMMENT_AUTO_HIDE_THRESHOLD` (Part P-055) — the backend only
  /// ever returns a hidden comment to its own author or a moderator
  /// (`CommentListView`'s visibility rule); every other viewer never
  /// receives it in the list at all. So `isHidden: true` here always
  /// means "shown to you specifically because you're allowed to see
  /// your own/a moderated hidden comment," never a generic flag.
  final bool isHidden;

  final DateTime createdAt;

  CommentEntity copyWith({
    int? id,
    int? userId,
    String? contentType,
    int? objectId,
    String? text,
    bool? isHidden,
    DateTime? createdAt,
    String? authorName,
    String? authorAvatarUrl,
  }) {
    return CommentEntity(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      contentType: contentType ?? this.contentType,
      objectId: objectId ?? this.objectId,
      text: text ?? this.text,
      isHidden: isHidden ?? this.isHidden,
      createdAt: createdAt ?? this.createdAt,
      authorName: authorName ?? this.authorName,
      authorAvatarUrl: authorAvatarUrl ?? this.authorAvatarUrl,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CommentEntity &&
          other.id == id &&
          other.userId == userId &&
          other.contentType == contentType &&
          other.objectId == objectId &&
          other.text == text &&
          other.isHidden == isHidden &&
          other.createdAt == createdAt &&
          other.authorName == authorName &&
          other.authorAvatarUrl == authorAvatarUrl);

  @override
  int get hashCode =>
      Object.hash(
        id,
        userId,
        contentType,
        objectId,
        text,
        isHidden,
        createdAt,
        authorName,
        authorAvatarUrl,
      );

  @override
  String toString() =>
      'CommentEntity(id: $id, userId: $userId, isHidden: $isHidden)';
}
