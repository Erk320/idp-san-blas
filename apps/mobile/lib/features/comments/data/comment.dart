/// Conversación: una alabanza, un setlist o un día (`AAAA-MM-DD`).
class CommentTarget {
  const CommentTarget(this.type, this.id);

  const CommentTarget.song(String id) : this('song', id);
  const CommentTarget.setlist(String id) : this('setlist', id);
  const CommentTarget.day(String date) : this('day', date);

  /// Chat general del equipo (uno solo).
  const CommentTarget.team() : this('team', 'general');

  /// `song`, `setlist`, `day` o `team`.
  final String type;
  final String id;

  @override
  bool operator ==(Object other) =>
      other is CommentTarget && other.type == type && other.id == id;

  @override
  int get hashCode => Object.hash(type, id);

  @override
  String toString() => '$type:$id';
}

class CommentAuthor {
  const CommentAuthor({
    required this.id,
    required this.username,
    required this.displayName,
    required this.avatarKey,
    this.deleted = false,
  });

  factory CommentAuthor.fromJson(Map<String, dynamic> json) => CommentAuthor(
        id: json['id'] as String,
        username: json['username'] as String?,
        displayName: json['displayName'] as String,
        avatarKey: json['avatarKey'] as String,
        deleted: json['deleted'] as bool? ?? false,
      );

  final String id;

  /// null si el usuario fue eliminado.
  final String? username;
  final String displayName;
  final String avatarKey;
  final bool deleted;
}

class Comment {
  const Comment({
    required this.id,
    required this.target,
    required this.body,
    required this.createdAt,
    required this.author,
    this.editedAt,
    this.clientId,
  });

  factory Comment.fromJson(Map<String, dynamic> json) => Comment(
        id: json['id'] as String,
        target: CommentTarget(json['targetType'] as String, json['targetId'] as String),
        body: json['body'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
        editedAt: json['editedAt'] == null
            ? null
            : DateTime.parse(json['editedAt'] as String).toLocal(),
        clientId: json['clientId'] as String?,
        author: CommentAuthor.fromJson(Map<String, dynamic>.from(json['author'] as Map)),
      );

  final String id;
  final CommentTarget target;
  final String body;
  final DateTime createdAt;
  final DateTime? editedAt;
  final String? clientId;
  final CommentAuthor author;
}

class CommentPage {
  const CommentPage(this.items, this.nextCursor);

  /// Del más nuevo al más antiguo.
  final List<Comment> items;
  final String? nextCursor;
}

/// Cambio recibido en vivo por `GET /stream`.
class CommentEvent {
  const CommentEvent(this.action, this.comment);

  factory CommentEvent.fromJson(Map<String, dynamic> json) => CommentEvent(
        json['action'] as String,
        Comment.fromJson(Map<String, dynamic>.from(json['comment'] as Map)),
      );

  /// `created`, `updated` o `deleted`.
  final String action;
  final Comment comment;
}
