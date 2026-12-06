class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.pinned = false,
    this.read = false,
    this.authorName,
    this.authorAvatarKey,
  });

  factory Announcement.fromJson(Map<String, dynamic> json) {
    final author = json['author'] as Map?;
    return Announcement(
      id: json['id'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      pinned: json['pinned'] as bool? ?? false,
      read: json['read'] as bool? ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
      authorName: author?['displayName'] as String?,
      authorAvatarKey: author?['avatarKey'] as String?,
    );
  }

  final String id;
  final String title;
  final String body;
  final bool pinned;
  final bool read;
  final DateTime createdAt;
  final String? authorName;
  final String? authorAvatarKey;

  Announcement copyWith({bool? read}) => Announcement(
        id: id,
        title: title,
        body: body,
        pinned: pinned,
        read: read ?? this.read,
        createdAt: createdAt,
        authorName: authorName,
        authorAvatarKey: authorAvatarKey,
      );
}
