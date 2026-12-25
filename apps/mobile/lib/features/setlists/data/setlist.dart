import '../../../core/dates.dart';

/// Día del calendario al que está asignado un setlist.
class SetlistEventRef {
  const SetlistEventRef({required this.id, required this.date, required this.title});

  final String id;

  /// AAAA-MM-DD
  final String date;
  final String title;

  DateTime get day => parseDay(date)!;

  Map<String, dynamic> toJson() => {'id': id, 'date': date, 'title': title};

  factory SetlistEventRef.fromJson(Map<String, dynamic> json) => SetlistEventRef(
        id: json['id'] as String,
        date: json['date'] as String,
        title: json['title'] as String,
      );
}

class SetlistSongRef {
  const SetlistSongRef({
    required this.id,
    required this.title,
    required this.originalKey,
    this.author,
    this.deleted = false,
  });

  final String id;
  final String title;
  final String? author;
  final String originalKey;

  /// La alabanza está en la papelera.
  final bool deleted;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'author': author,
        'originalKey': originalKey,
        'deleted': deleted,
      };

  factory SetlistSongRef.fromJson(Map<String, dynamic> json) => SetlistSongRef(
        id: json['id'] as String,
        title: json['title'] as String,
        author: json['author'] as String?,
        originalKey: json['originalKey'] as String,
        deleted: json['deleted'] as bool? ?? false,
      );
}

class SetlistItem {
  const SetlistItem({required this.song, this.keyOverride, this.note});

  final SetlistSongRef song;

  /// Tonalidad asignada por el admin; null = la original.
  final String? keyOverride;
  final String? note;

  String get key => keyOverride ?? song.originalKey;

  SetlistItem copyWith({String? Function()? keyOverride, String? Function()? note}) => SetlistItem(
        song: song,
        keyOverride: keyOverride != null ? keyOverride() : this.keyOverride,
        note: note != null ? note() : this.note,
      );

  Map<String, dynamic> toJson() => {
        'keyOverride': keyOverride,
        'note': note,
        'song': song.toJson(),
      };

  Map<String, dynamic> toInputJson() => {
        'songId': song.id,
        'keyOverride': keyOverride,
        'note': note,
      };

  factory SetlistItem.fromJson(Map<String, dynamic> json) => SetlistItem(
        song: SetlistSongRef.fromJson(Map<String, dynamic>.from(json['song'] as Map)),
        keyOverride: json['keyOverride'] as String?,
        note: json['note'] as String?,
      );
}

class SetlistSummary {
  const SetlistSummary({
    required this.id,
    required this.name,
    this.source = 'manual',
    this.itemCount = 0,
    this.events = const [],
    this.createdAt,
  });

  final String id;
  final String name;

  /// `manual` o `calendar`
  final String source;
  final int itemCount;

  /// Días del calendario, en orden.
  final List<SetlistEventRef> events;
  final DateTime? createdAt;

  /// Próxima fecha desde [today]; si todas pasaron, la última.
  SetlistEventRef? displayEvent(DateTime today) {
    if (events.isEmpty) return null;
    for (final e in events) {
      if (!e.day.isBefore(today)) return e;
    }
    return events.last;
  }

  factory SetlistSummary.fromJson(Map<String, dynamic> json) => SetlistSummary(
        id: json['id'] as String,
        name: json['name'] as String,
        source: json['source'] as String? ?? 'manual',
        itemCount: json['itemCount'] as int? ?? 0,
        events: [
          for (final e in json['events'] as List? ?? const [])
            SetlistEventRef.fromJson(Map<String, dynamic>.from(e as Map)),
        ],
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
      );
}

class Setlist extends SetlistSummary {
  const Setlist({
    required super.id,
    required super.name,
    super.source,
    super.events,
    super.createdAt,
    this.items = const [],
  }) : super(itemCount: items.length);

  final List<SetlistItem> items;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'source': source,
        'itemCount': items.length,
        'events': [for (final e in events) e.toJson()],
        'createdAt': createdAt?.toUtc().toIso8601String(),
        'items': [for (final i in items) i.toJson()],
      };

  factory Setlist.fromJson(Map<String, dynamic> json) {
    final s = SetlistSummary.fromJson(json);
    return Setlist(
      id: s.id,
      name: s.name,
      source: s.source,
      events: s.events,
      createdAt: s.createdAt,
      items: [
        for (final i in json['items'] as List? ?? const [])
          SetlistItem.fromJson(Map<String, dynamic>.from(i as Map)),
      ],
    );
  }
}

/// Orden de la pestaña Setlists: primero los próximos (por fecha), luego el resto
/// (pasados y sin fecha), del más nuevo al más viejo.
List<SetlistSummary> sortSetlists(List<SetlistSummary> list, DateTime today) {
  final upcoming = <SetlistSummary>[];
  final rest = <SetlistSummary>[];
  for (final s in list) {
    final e = s.displayEvent(today);
    (e != null && !e.day.isBefore(today) ? upcoming : rest).add(s);
  }
  upcoming.sort((a, b) => a.displayEvent(today)!.day.compareTo(b.displayEvent(today)!.day));
  DateTime when(SetlistSummary s) =>
      s.displayEvent(today)?.day ?? s.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
  rest.sort((a, b) => when(b).compareTo(when(a)));
  return [...upcoming, ...rest];
}
