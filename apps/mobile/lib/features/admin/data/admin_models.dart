/// Usuario visto desde el panel de administración.
class ManagedUser {
  const ManagedUser({
    required this.id,
    required this.username,
    required this.displayName,
    required this.avatarKey,
    required this.role,
    required this.status,
  });

  factory ManagedUser.fromJson(Map<String, dynamic> json) => ManagedUser(
        id: json['id'] as String,
        username: json['username'] as String,
        displayName: json['displayName'] as String,
        avatarKey: json['avatarKey'] as String,
        role: json['role'] as String,
        status: json['status'] as String,
      );

  final String id;
  final String username;
  final String displayName;
  final String avatarKey;
  final String role;

  /// `active`, `pending` o `disabled`.
  final String status;

  bool get isAdmin => role == 'admin';
  bool get isPending => status == 'pending';
  bool get isDisabled => status == 'disabled';
}

/// Alabanza en la papelera.
class TrashedSong {
  const TrashedSong({
    required this.id,
    required this.title,
    required this.originalKey,
    required this.deletedAt,
    this.author,
  });

  factory TrashedSong.fromJson(Map<String, dynamic> json) => TrashedSong(
        id: json['id'] as String,
        title: json['title'] as String,
        author: json['author'] as String?,
        originalKey: json['originalKey'] as String,
        deletedAt: DateTime.parse(json['deletedAt'] as String).toLocal(),
      );

  final String id;
  final String title;
  final String? author;
  final String originalKey;
  final DateTime deletedAt;
}

class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.action,
    required this.createdAt,
    this.target,
    this.targetLabel,
    this.actorName,
    this.actorUsername,
  });

  factory AuditEntry.fromJson(Map<String, dynamic> json) {
    final actor = json['actor'] as Map?;
    return AuditEntry(
      id: json['id'] as String,
      action: json['action'] as String,
      target: json['target'] as String?,
      targetLabel: json['targetLabel'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
      actorName: actor?['displayName'] as String?,
      actorUsername: actor?['username'] as String?,
    );
  }

  final String id;
  final String action;
  final String? target;
  final String? targetLabel;
  final DateTime createdAt;
  final String? actorName;
  final String? actorUsername;
}

class AuditPage {
  const AuditPage(this.items, this.nextCursor);
  final List<AuditEntry> items;
  final String? nextCursor;
}
