import 'package:flutter/material.dart';

import '../../../core/dates.dart';

/// "📅 dom 14 dic" — fecha del calendario de un setlist.
class DateChip extends StatelessWidget {
  const DateChip({super.key, required this.day, this.past = false});

  final DateTime day;

  /// Fecha ya pasada: se muestra apagada.
  final bool past;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = past ? scheme.surfaceContainerHighest : scheme.tertiaryContainer;
    final fg = past ? scheme.onSurfaceVariant : scheme.onTertiaryContainer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.event, size: 16, color: fg),
          const SizedBox(width: 4),
          Text(
            formatDayShort(day),
            semanticsLabel: formatDayLong(day),
            style: TextStyle(color: fg, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
