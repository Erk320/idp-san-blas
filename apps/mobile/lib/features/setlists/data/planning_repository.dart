import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../../calendar/data/calendar_event.dart';
import 'setlist.dart';

/// Setlists y calendario en la API. Todas lanzan [ApiException] con mensaje en español.
abstract class PlanningRepository {
  Future<List<SetlistSummary>> setlists();
  Future<Setlist> setlist(String id);

  /// Desde el calendario: con [date] y [eventTitle] crea el evento de ese día; con
  /// [eventId] se asigna a un evento existente. En ambos casos queda `source = calendar`.
  Future<Setlist> createSetlist(String name, {String? date, String? eventTitle, String? eventId});
  Future<Setlist> renameSetlist(String id, String name);
  Future<Setlist> replaceItems(String id, List<SetlistItem> items);
  Future<Setlist> duplicateSetlist(String id, {required String date, required String eventTitle});
  Future<void> deleteSetlist(String id);

  Future<List<CalendarEvent>> calendar(String from, String to);
  Future<CalendarEvent> createEvent(String date, String title, {String? setlistId});

  /// [setlistId]: `() => null` quita el setlist; omitido lo deja igual.
  Future<CalendarEvent> updateEvent(String id, {String? title, String? Function()? setlistId});
  Future<void> deleteEvent(String id);
}

class HttpPlanningRepository implements PlanningRepository {
  HttpPlanningRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<SetlistSummary>> setlists() async => [
        for (final s in await _call(() => _dio.get('/setlists')) as List)
          SetlistSummary.fromJson(Map<String, dynamic>.from(s as Map)),
      ];

  @override
  Future<Setlist> setlist(String id) async => _setlist(await _call(() => _dio.get('/setlists/$id')));

  @override
  Future<Setlist> createSetlist(
    String name, {
    String? date,
    String? eventTitle,
    String? eventId,
  }) async =>
      _setlist(await _call(() => _dio.post('/setlists', data: {
            'name': name,
            if (date != null) 'event': {'date': date, 'title': eventTitle},
            if (eventId != null) 'eventId': eventId,
          })));

  @override
  Future<Setlist> renameSetlist(String id, String name) async =>
      _setlist(await _call(() => _dio.patch('/setlists/$id', data: {'name': name})));

  @override
  Future<Setlist> replaceItems(String id, List<SetlistItem> items) async =>
      _setlist(await _call(() => _dio.put('/setlists/$id/items', data: {
            'items': [for (final i in items) i.toInputJson()],
          })));

  @override
  Future<Setlist> duplicateSetlist(
    String id, {
    required String date,
    required String eventTitle,
  }) async =>
      _setlist(await _call(() => _dio.post('/setlists/$id/duplicate', data: {
            'event': {'date': date, 'title': eventTitle},
          })));

  @override
  Future<void> deleteSetlist(String id) => _call(() => _dio.delete('/setlists/$id'));

  @override
  Future<List<CalendarEvent>> calendar(String from, String to) async => [
        for (final e in await _call(
          () => _dio.get('/calendar', queryParameters: {'from': from, 'to': to}),
        ) as List)
          CalendarEvent.fromJson(Map<String, dynamic>.from(e as Map)),
      ];

  @override
  Future<CalendarEvent> createEvent(String date, String title, {String? setlistId}) async =>
      _event(await _call(() => _dio.post('/calendar/events', data: {
            'date': date,
            'title': title,
            if (setlistId != null) 'setlistId': setlistId,
          })));

  @override
  Future<CalendarEvent> updateEvent(
    String id, {
    String? title,
    String? Function()? setlistId,
  }) async =>
      _event(await _call(() => _dio.patch('/calendar/events/$id', data: {
            if (title != null) 'title': title,
            if (setlistId != null) 'setlistId': setlistId(),
          })));

  @override
  Future<void> deleteEvent(String id) => _call(() => _dio.delete('/calendar/events/$id'));

  Setlist _setlist(Object? data) => Setlist.fromJson(Map<String, dynamic>.from(data as Map));
  CalendarEvent _event(Object? data) =>
      CalendarEvent.fromJson(Map<String, dynamic>.from(data as Map));

  Future<Object?> _call(Future<Response<dynamic>> Function() request) async {
    try {
      return (await request()).data;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
