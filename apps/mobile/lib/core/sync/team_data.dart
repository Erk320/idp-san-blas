import '../../features/calendar/data/calendar_event.dart';
import '../../features/setlists/data/setlist.dart';
import '../../features/songs/data/song.dart';
import '../dates.dart';
import 'search.dart';

/// Datos del equipo guardados en el teléfono (alabanzas, setlists y calendario).
///
/// Las relaciones se arman al leer, con lo último de cada parte: el nombre de una alabanza
/// dentro de un setlist, las fechas de un setlist o el setlist de un evento.
class TeamData {
  TeamData({
    Map<String, Song> songs = const {},
    Map<String, Setlist> setlists = const {},
    Map<String, CalendarEvent> events = const {},
    this.lastSync,
  })  : songs = Map.unmodifiable(songs),
        setlists = Map.unmodifiable(setlists),
        events = Map.unmodifiable(events);

  final Map<String, Song> songs;
  final Map<String, Setlist> setlists;
  final Map<String, CalendarEvent> events;

  /// Hora del servidor de la última sincronización (null: nunca se sincronizó).
  final DateTime? lastSync;

  late final Map<String, String> _searchText = {
    for (final s in songs.values) s.id: buildSearchText(s.title, s.author, s.content),
  };

  /// Biblioteca ordenada por título (sin tildes ni mayúsculas).
  late final List<Song> songList = [...songs.values]
    ..sort((a, b) => normalizeForSearch(a.title).compareTo(normalizeForSearch(b.title)));

  /// Busca en título, autor y letra (sin acordes).
  List<Song> searchSongs(String q) {
    final needle = normalizeForSearch(q);
    if (needle.isEmpty) return songList;
    return [for (final s in songList) if (_searchText[s.id]!.contains(needle)) s];
  }

  /// Setlist con sus fechas y los datos actuales de cada alabanza.
  Setlist? setlist(String id) {
    final base = setlists[id];
    if (base == null) return null;
    final dates = [
      for (final e in events.values)
        if (e.setlist?.id == id) SetlistEventRef(id: e.id, date: e.date, title: e.title),
    ]..sort((a, b) => a.date.compareTo(b.date));
    return Setlist(
      id: base.id,
      name: base.name,
      source: base.source,
      createdAt: base.createdAt,
      events: dates,
      items: [
        for (final item in base.items)
          SetlistItem(
            song: _songRef(item.song),
            keyOverride: item.keyOverride,
            note: item.note,
          ),
      ],
    );
  }

  SetlistSongRef _songRef(SetlistSongRef stored) {
    final song = songs[stored.id];
    // Sin la alabanza en la caché: está en la papelera.
    if (song == null) {
      return SetlistSongRef(
        id: stored.id,
        title: stored.title,
        author: stored.author,
        originalKey: stored.originalKey,
        deleted: true,
      );
    }
    return SetlistSongRef(
      id: song.id,
      title: song.title,
      author: song.author,
      originalKey: song.originalKey,
    );
  }

  late final List<Setlist> setlistList = [
    for (final id in setlists.keys) setlist(id)!,
  ];

  CalendarEvent _event(CalendarEvent e) {
    final s = e.setlist == null ? null : setlists[e.setlist!.id];
    return CalendarEvent(
      id: e.id,
      date: e.date,
      title: e.title,
      setlist: s == null ? null : EventSetlistRef(id: s.id, name: s.name, itemCount: s.items.length),
    );
  }

  /// Eventos entre [from] y [to] (incluidos), por fecha.
  List<CalendarEvent> eventsBetween(DateTime from, DateTime to) {
    final a = dayKey(from);
    final b = dayKey(to);
    return [
      for (final e in _sortedEvents)
        if (e.date.compareTo(a) >= 0 && e.date.compareTo(b) <= 0) _event(e),
    ];
  }

  late final List<CalendarEvent> _sortedEvents = [...events.values]
    ..sort((a, b) => a.date.compareTo(b.date));

  /// Aplica una sincronización: todo (reemplaza) o solo los cambios.
  TeamData apply(SyncResult r) => TeamData(
        songs: {
          if (!r.full) ...songs,
          for (final s in r.songs) s.id: s,
        }..removeWhere((id, _) => r.deletedSongIds.contains(id)),
        setlists: {
          if (!r.full) ...setlists,
          for (final s in r.setlists) s.id: s,
        }..removeWhere((id, _) => r.deletedSetlistIds.contains(id)),
        events: {
          if (!r.full) ...events,
          for (final e in r.events) e.id: e,
        }..removeWhere((id, _) => r.deletedEventIds.contains(id)),
        lastSync: r.serverTime,
      );
}

/// Respuesta de `GET /sync`.
class SyncResult {
  const SyncResult({
    required this.serverTime,
    required this.full,
    this.songs = const [],
    this.setlists = const [],
    this.events = const [],
    this.deletedSongIds = const [],
    this.deletedSetlistIds = const [],
    this.deletedEventIds = const [],
  });

  factory SyncResult.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> maps(String key) =>
        [for (final m in json[key] as List? ?? const []) Map<String, dynamic>.from(m as Map)];
    List<String> ids(String key) => [for (final i in json[key] as List? ?? const []) i as String];
    return SyncResult(
      serverTime: DateTime.parse(json['serverTime'] as String),
      full: json['full'] as bool? ?? false,
      songs: [for (final m in maps('songs')) Song.fromJson(m)],
      setlists: [for (final m in maps('setlists')) Setlist.fromJson(m)],
      events: [for (final m in maps('events')) CalendarEvent.fromJson(m)],
      deletedSongIds: ids('deletedSongIds'),
      deletedSetlistIds: ids('deletedSetlistIds'),
      deletedEventIds: ids('deletedEventIds'),
    );
  }

  final DateTime serverTime;
  final bool full;
  final List<Song> songs;
  final List<Setlist> setlists;
  final List<CalendarEvent> events;
  final List<String> deletedSongIds;
  final List<String> deletedSetlistIds;
  final List<String> deletedEventIds;
}
