/// Alabanza en la lista (sin letra), tal como la devuelve `GET /songs`.
class SongSummary {
  const SongSummary({
    required this.id,
    required this.title,
    required this.originalKey,
    this.author,
    this.bpm,
    this.timeSignature,
    this.tags = const [],
  });

  final String id;
  final String title;
  final String? author;
  final String originalKey;
  final int? bpm;
  final String? timeSignature;
  final List<String> tags;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'author': author,
        'originalKey': originalKey,
        'bpm': bpm,
        'timeSignature': timeSignature,
        'tags': tags,
      };

  factory SongSummary.fromJson(Map<String, dynamic> json) => SongSummary(
        id: json['id'] as String,
        title: json['title'] as String,
        author: json['author'] as String?,
        originalKey: json['originalKey'] as String,
        bpm: json['bpm'] as int?,
        timeSignature: json['timeSignature'] as String?,
        tags: [for (final t in json['tags'] as List? ?? const []) t as String],
      );
}

/// Alabanza completa con su letra en ChordPro.
class Song extends SongSummary {
  const Song({
    required super.id,
    required super.title,
    required super.originalKey,
    required this.content,
    super.author,
    super.bpm,
    super.timeSignature,
    super.tags,
    this.referenceUrl,
  });

  final String content;
  final String? referenceUrl;

  @override
  Map<String, dynamic> toJson() => {
        ...super.toJson(),
        'content': content,
        'referenceUrl': referenceUrl,
      };

  factory Song.fromJson(Map<String, dynamic> json) {
    final s = SongSummary.fromJson(json);
    return Song(
      id: s.id,
      title: s.title,
      author: s.author,
      originalKey: s.originalKey,
      bpm: s.bpm,
      timeSignature: s.timeSignature,
      tags: s.tags,
      content: json['content'] as String,
      referenceUrl: json['referenceUrl'] as String?,
    );
  }
}

/// Datos del editor de alabanzas (crear o editar).
class SongInput {
  const SongInput({
    required this.title,
    required this.originalKey,
    required this.content,
    this.author,
    this.bpm,
    this.timeSignature,
    this.tags = const [],
    this.referenceUrl,
  });

  final String title;
  final String? author;
  final String originalKey;
  final int? bpm;
  final String? timeSignature;
  final String content;
  final List<String> tags;
  final String? referenceUrl;

  /// Al crear se omiten los vacíos; al editar se envían como null para borrarlos.
  Map<String, dynamic> toJson({bool forUpdate = false}) {
    final optional = <String, Object?>{
      'author': author,
      'bpm': bpm,
      'timeSignature': timeSignature,
      'referenceUrl': referenceUrl,
    };
    return {
      'title': title,
      'originalKey': originalKey,
      'content': content,
      'tags': tags,
      for (final e in optional.entries)
        if (e.value != null || forUpdate) e.key: e.value,
    };
  }
}

/// Filtros de la lista de alabanzas.
class SongQuery {
  const SongQuery({this.q = '', this.tag, this.key});

  final String q;
  final String? tag;
  final String? key;

  bool get isEmpty => q.trim().isEmpty && tag == null && key == null;

  SongQuery copyWith({String? q, String? Function()? tag, String? Function()? key}) => SongQuery(
        q: q ?? this.q,
        tag: tag != null ? tag() : this.tag,
        key: key != null ? key() : this.key,
      );

  @override
  bool operator ==(Object other) =>
      other is SongQuery && other.q == q && other.tag == tag && other.key == key;

  @override
  int get hashCode => Object.hash(q, tag, key);
}
