import 'package:idp_san_blas/core/network/api_exception.dart';
import 'package:idp_san_blas/features/calendar/data/calendar_event.dart';
import 'package:idp_san_blas/features/setlists/data/planning_repository.dart';
import 'package:idp_san_blas/features/setlists/data/setlist.dart';

/// "Hoy" en las pruebas: jueves 10 de diciembre de 2026.
final testToday = DateTime(2026, 12, 10);

SetlistSongRef songRef(String id, String title, String key, {bool deleted = false}) =>
    SetlistSongRef(id: id, title: title, originalKey: key, deleted: deleted);

class _StoredSetlist {
  _StoredSetlist(this.name, this.source, this.items, this.createdAt);
  String name;
  final String source;
  List<SetlistItem> items;
  final DateTime createdAt;
}

class _StoredEvent {
  _StoredEvent(this.id, this.date, this.title, this.setlistId);
  final String id;
  final String date;
  String title;
  String? setlistId;
}

/// Setlists y calendario en memoria, con las mismas reglas de vínculo que la API.
class FakePlanningRepository implements PlanningRepository {
  FakePlanningRepository({bool empty = false}) {
    if (empty) return;
    _setlists['sl1'] = _StoredSetlist(
      'Culto dom 13 dic',
      'calendar',
      [
        SetlistItem(
          song: songRef('s1', 'Cuán grande es Él', 'G'),
          keyOverride: 'A',
          note: 'Inicio suave',
        ),
        SetlistItem(song: songRef('s2', 'Alabad', 'Bb')),
      ],
      DateTime(2026, 12, 1),
    );
    _setlists['sl2'] = _StoredSetlist('Favoritas', 'manual', [], DateTime(2026, 11, 1));
    _events
      ..add(_StoredEvent('e1', '2026-12-13', 'Culto dominical', 'sl1'))
      ..add(_StoredEvent('e2', '2026-12-17', 'Ensayo', null));
  }

  final _setlists = <String, _StoredSetlist>{};
  final _events = <_StoredEvent>[];
  final calls = <String>[];
  ApiException? failWith;
  var _next = 100;

  void _check() {
    if (failWith != null) throw failWith!;
  }

  _StoredSetlist _find(String id) => _setlists[id] ??
      (throw const ApiException('SETLIST_NO_ENCONTRADO', 'No se encontró el setlist.'));

  Setlist _build(String id) {
    final s = _find(id);
    final events = [
      for (final e in _events)
        if (e.setlistId == id) SetlistEventRef(id: e.id, date: e.date, title: e.title),
    ]..sort((a, b) => a.date.compareTo(b.date));
    return Setlist(
      id: id,
      name: s.name,
      source: s.source,
      events: events,
      createdAt: s.createdAt,
      items: List.of(s.items),
    );
  }

  /// Todo lo guardado, sin registrar llamadas (para la sincronización simulada).
  ({List<Setlist> setlists, List<CalendarEvent> events}) snapshot() => (
        setlists: [for (final id in _setlists.keys) _build(id)],
        events: [for (final e in _events) _event(e)],
      );

  CalendarEvent _event(_StoredEvent e) {
    final s = e.setlistId == null ? null : _setlists[e.setlistId];
    return CalendarEvent(
      id: e.id,
      date: e.date,
      title: e.title,
      setlist: s == null
          ? null
          : EventSetlistRef(id: e.setlistId!, name: s.name, itemCount: s.items.length),
    );
  }

  @override
  Future<List<SetlistSummary>> setlists() async {
    calls.add('setlists');
    _check();
    return [for (final id in _setlists.keys) _build(id)];
  }

  @override
  Future<Setlist> setlist(String id) async {
    _check();
    return _build(id);
  }

  @override
  Future<Setlist> createSetlist(
    String name, {
    String? date,
    String? eventTitle,
    String? eventId,
  }) async {
    calls.add('createSetlist:$name:${date ?? eventId ?? ''}');
    _check();
    final id = 'sl${_next++}';
    final fromCalendar = date != null || eventId != null;
    _setlists[id] = _StoredSetlist(name, fromCalendar ? 'calendar' : 'manual', [], DateTime.now());
    if (date != null) _events.add(_StoredEvent('e${_next++}', date, eventTitle!, id));
    if (eventId != null) _events.firstWhere((e) => e.id == eventId).setlistId = id;
    return _build(id);
  }

  @override
  Future<Setlist> renameSetlist(String id, String name) async {
    calls.add('rename:$id:$name');
    _check();
    _find(id).name = name;
    return _build(id);
  }

  @override
  Future<Setlist> replaceItems(String id, List<SetlistItem> items) async {
    calls.add('items:$id:${items.map((i) => '${i.song.id}@${i.keyOverride ?? '-'}').join(',')}');
    _check();
    _find(id).items = List.of(items);
    return _build(id);
  }

  @override
  Future<Setlist> duplicateSetlist(
    String id, {
    required String date,
    required String eventTitle,
  }) async {
    calls.add('duplicate:$id:$date');
    _check();
    final original = _find(id);
    final copy = 'sl${_next++}';
    _setlists[copy] =
        _StoredSetlist(original.name, 'calendar', List.of(original.items), DateTime.now());
    _events.add(_StoredEvent('e${_next++}', date, eventTitle, copy));
    return _build(copy);
  }

  @override
  Future<void> deleteSetlist(String id) async {
    calls.add('deleteSetlist:$id');
    _check();
    _setlists.remove(id);
    for (final e in _events) {
      if (e.setlistId == id) e.setlistId = null;
    }
  }

  @override
  Future<List<CalendarEvent>> calendar(String from, String to) async {
    calls.add('calendar:$from:$to');
    _check();
    final list = [
      for (final e in _events)
        if (e.date.compareTo(from) >= 0 && e.date.compareTo(to) <= 0) _event(e),
    ]..sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  @override
  Future<CalendarEvent> createEvent(String date, String title, {String? setlistId}) async {
    calls.add('createEvent:$date:$title:${setlistId ?? ''}');
    _check();
    final e = _StoredEvent('e${_next++}', date, title, setlistId);
    _events.add(e);
    return _event(e);
  }

  @override
  Future<CalendarEvent> updateEvent(
    String id, {
    String? title,
    String? Function()? setlistId,
  }) async {
    calls.add('updateEvent:$id');
    _check();
    final e = _events.firstWhere((e) => e.id == id);
    if (title != null) e.title = title;
    if (setlistId != null) e.setlistId = setlistId();
    return _event(e);
  }

  @override
  Future<void> deleteEvent(String id) async {
    calls.add('deleteEvent:$id');
    _check();
    _events.removeWhere((e) => e.id == id);
  }
}
