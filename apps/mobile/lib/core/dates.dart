import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Fechas de calendario como `AAAA-MM-DD` (sin hora ni zona horaria), igual que la API.

const _weekdaysShort = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];
const _weekdaysLong = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];
const _monthsShort = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
const monthNames = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', //
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];

/// Iniciales de la semana, empezando el lunes.
const weekdayInitials = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

/// Hoy (sin hora). Las pruebas lo fijan con un override.
final todayProvider = Provider<DateTime>((ref) => dateOnly(DateTime.now()));

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String two(int n) => n.toString().padLeft(2, '0');

/// 2026-12-14
String dayKey(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';

/// "2026-12-14" → DateTime local (sin hora). Devuelve null si no es válida.
DateTime? parseDay(String? text) {
  if (text == null || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) return null;
  final parts = text.split('-').map(int.parse).toList();
  final d = DateTime(parts[0], parts[1], parts[2]);
  return d.month == parts[1] && d.day == parts[2] ? d : null;
}

/// "dom 14 dic"
String formatDayShort(DateTime d) =>
    '${_weekdaysShort[d.weekday - 1]} ${d.day} ${_monthsShort[d.month - 1]}';

/// "domingo 14 de diciembre" (con el año si no es el actual)
String formatDayLong(DateTime d, {DateTime? today}) {
  final year = today == null || today.year != d.year ? ' de ${d.year}' : '';
  return '${_weekdaysLong[d.weekday - 1]} ${d.day} de ${monthNames[d.month - 1]}$year';
}

/// "diciembre 2026"
String formatMonth(DateTime d) => '${monthNames[d.month - 1]} ${d.year}';

/// Primer día del mes.
DateTime monthOf(DateTime d) => DateTime(d.year, d.month);

/// Mes siguiente o anterior (`delta` = ±1).
DateTime addMonths(DateTime month, int delta) => DateTime(month.year, month.month + delta);

/// Días que muestra la cuadrícula del mes: semanas completas de lunes a domingo.
List<DateTime> monthGridDays(DateTime month) {
  final first = monthOf(month);
  final start = first.subtract(Duration(days: first.weekday - 1));
  final last = DateTime(first.year, first.month + 1, 0);
  final end = last.add(Duration(days: 7 - last.weekday));
  return [
    for (var d = start; !d.isAfter(end); d = DateTime(d.year, d.month, d.day + 1)) d,
  ];
}

/// Título sugerido para un evento según el día.
String defaultEventTitle(DateTime d) => d.weekday == DateTime.sunday ? 'Culto dominical' : 'Culto';
