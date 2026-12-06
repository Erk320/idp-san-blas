import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../core/network/api_exception.dart';
import 'data/calendar_event.dart';
import '../setlists/planning_providers.dart';
import 'day_sheet.dart';

/// Calendario mensual: punto en los días con eventos; al tocar un día se abre su hoja.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key, this.initialDay});

  /// AAAA-MM-DD — "Ver en calendario" desde un setlist abre ese día.
  final String? initialDay;

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _month;
  DateTime? _selected;
  String? _openedFor;

  @override
  void initState() {
    super.initState();
    _month = monthOf(ref.read(todayProvider));
    _openInitialDay();
  }

  @override
  void didUpdateWidget(CalendarScreen old) {
    super.didUpdateWidget(old);
    if (old.initialDay != widget.initialDay) _openInitialDay();
  }

  /// Muestra el mes del día pedido y abre su hoja (una vez por cada enlace).
  void _openInitialDay() {
    final day = parseDay(widget.initialDay);
    if (day == null || widget.initialDay == _openedFor) return;
    _openedFor = widget.initialDay;
    _month = monthOf(day);
    _selected = day;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _openDay(day);
    });
  }

  Future<void> _openDay(DateTime day) async {
    setState(() => _selected = day);
    await showDaySheet(context, day);
  }

  void _changeMonth(int delta) => setState(() => _month = addMonths(_month, delta));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    final events = ref.watch(calendarMonthProvider(_month));
    final byDay = <String, List<CalendarEvent>>{};
    for (final e in events.valueOrNull ?? const <CalendarEvent>[]) {
      byDay.putIfAbsent(e.date, () => []).add(e);
    }
    final days = monthGridDays(_month);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendario'),
        actions: [
          if (monthOf(today) != _month)
            TextButton(
              onPressed: () => setState(() => _month = monthOf(today)),
              child: const Text('Hoy'),
            ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(calendarMonthProvider(_month));
            try {
              await ref.read(calendarMonthProvider(_month).future);
            } catch (_) {}
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 24),
            children: [
              Row(
                children: [
                  IconButton(
                    key: const Key('prev_month'),
                    tooltip: 'Mes anterior',
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => _changeMonth(-1),
                  ),
                  Expanded(
                    child: Text(
                      _capitalize(formatMonth(_month)),
                      key: const Key('month_label'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    key: const Key('next_month'),
                    tooltip: 'Mes siguiente',
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => _changeMonth(1),
                  ),
                ],
              ),
              SizedBox(
                height: 4,
                child: events.isLoading ? const LinearProgressIndicator() : null,
              ),
              if (events.hasError)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    errorMessage(events.error!),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              Row(
                children: [
                  for (final w in weekdayInitials)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          w,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelLarge!.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              for (var w = 0; w < days.length; w += 7)
                Row(
                  children: [
                    for (final day in days.sublist(w, w + 7))
                      Expanded(
                        child: _DayCell(
                          day: day,
                          inMonth: day.month == _month.month,
                          isToday: day == today,
                          selected: day == _selected,
                          events: byDay[dayKey(day)] ?? const [],
                          onTap: () => _openDay(day),
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 16),
              const _Legend(),
            ],
          ),
        ),
      ),
    );
  }
}

String _capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.inMonth,
    required this.isToday,
    required this.selected,
    required this.events,
    required this.onTap,
  });

  final DateTime day;
  final bool inMonth;
  final bool isToday;
  final bool selected;
  final List<CalendarEvent> events;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasSetlist = events.any((e) => e.setlist != null);
    final count = events.length;
    final label = [
      formatDayLong(day),
      if (count > 0) count == 1 ? '1 evento' : '$count eventos',
      if (hasSetlist) 'con setlist',
    ].join(', ');
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey('day_${dayKey(day)}'),
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: selected ? scheme.primaryContainer : null,
            borderRadius: BorderRadius.circular(12),
            border: isToday ? Border.all(color: scheme.primary, width: 2) : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${day.day}',
                style: TextStyle(
                  fontWeight: isToday ? FontWeight.bold : null,
                  color: inMonth
                      ? (selected ? scheme.onPrimaryContainer : scheme.onSurface)
                      : scheme.onSurfaceVariant.withValues(alpha: 0.5),
                ),
              ),
              const SizedBox(height: 3),
              // Punto lleno: hay setlist. Punto hueco: evento sin setlist.
              SizedBox(
                height: 8,
                child: count == 0
                    ? null
                    : Container(
                        width: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: hasSetlist ? scheme.tertiary : null,
                          border: Border.all(color: scheme.tertiary, width: 1.5),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.bodySmall;
    Widget dot(bool filled) => Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? scheme.tertiary : null,
            border: Border.all(color: scheme.tertiary, width: 1.5),
          ),
        );
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 16,
      runSpacing: 4,
      children: [
        Row(mainAxisSize: MainAxisSize.min, children: [
          dot(true),
          const SizedBox(width: 6),
          Text('Con setlist', style: style),
        ]),
        Row(mainAxisSize: MainAxisSize.min, children: [
          dot(false),
          const SizedBox(width: 6),
          Text('Evento sin setlist', style: style),
        ]),
      ],
    );
  }
}
