import 'dart:async';
import 'dart:convert';

/// Evento recibido por `GET /stream`.
class RealtimeEvent {
  const RealtimeEvent(this.type, [this.data = const {}]);

  /// `ready`, `ping`, `comment` o `announcement`.
  final String type;
  final Map<String, dynamic> data;

  @override
  String toString() => 'RealtimeEvent($type, $data)';
}

/// Convierte las líneas de un flujo `text/event-stream` en eventos.
/// Un evento termina con una línea vacía; `:` inicia un comentario (keep-alive).
Stream<RealtimeEvent> parseSse(Stream<String> lines) async* {
  String? type;
  final data = StringBuffer();
  await for (final line in lines) {
    if (line.isEmpty) {
      if (type != null || data.isNotEmpty) {
        yield RealtimeEvent(type ?? 'message', _decode(data.toString()));
      }
      type = null;
      data.clear();
    } else if (line.startsWith(':')) {
      continue;
    } else if (line.startsWith('event:')) {
      type = line.substring(6).trim();
    } else if (line.startsWith('data:')) {
      if (data.isNotEmpty) data.write('\n');
      data.write(line.substring(5).trimLeft());
    }
  }
}

Map<String, dynamic> _decode(String raw) {
  if (raw.isEmpty) return const {};
  try {
    final value = jsonDecode(raw);
    return value is Map ? Map<String, dynamic>.from(value) : const {};
  } on FormatException {
    return const {};
  }
}
