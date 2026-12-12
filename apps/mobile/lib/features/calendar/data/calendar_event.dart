import '../../../core/dates.dart';

class EventSetlistRef {
  const EventSetlistRef({required this.id, required this.name, this.itemCount = 0});

  final String id;
  final String name;
  final int itemCount;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'itemCount': itemCount};

  factory EventSetlistRef.fromJson(Map<String, dynamic> json) => EventSetlistRef(
        id: json['id'] as String,
        name: json['name'] as String,
        itemCount: json['itemCount'] as int? ?? 0,
      );
}

/// Evento de un día ("Culto dominical", "Ensayo"), con su setlist si lo tiene.
class CalendarEvent {
  const CalendarEvent({required this.id, required this.date, required this.title, this.setlist});

  final String id;

  /// AAAA-MM-DD
  final String date;
  final String title;
  final EventSetlistRef? setlist;

  DateTime get day => parseDay(date)!;

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'title': title,
        'setlist': setlist?.toJson(),
      };

  factory CalendarEvent.fromJson(Map<String, dynamic> json) => CalendarEvent(
        id: json['id'] as String,
        date: json['date'] as String,
        title: json['title'] as String,
        setlist: json['setlist'] == null
            ? null
            : EventSetlistRef.fromJson(Map<String, dynamic>.from(json['setlist'] as Map)),
      );
}
