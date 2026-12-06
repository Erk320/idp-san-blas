import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../core/providers.dart';
import '../calendar/data/calendar_event.dart';
import 'data/planning_repository.dart';
import 'data/setlist.dart';

final planningRepositoryProvider = Provider<PlanningRepository>(
  (ref) => HttpPlanningRepository(ref.watch(dioProvider)),
);

/// Pestaña Setlists: próximos primero (por fecha), luego el resto.
final setlistsProvider = FutureProvider<List<SetlistSummary>>((ref) async {
  final list = await ref.watch(planningRepositoryProvider).setlists();
  return sortSetlists(list, ref.watch(todayProvider));
});

final setlistProvider = FutureProvider.autoDispose.family<Setlist, String>(
  (ref, id) => ref.watch(planningRepositoryProvider).setlist(id),
);

/// Eventos visibles en la cuadrícula de un mes (incluye los días de los meses vecinos).
final calendarMonthProvider = FutureProvider.family<List<CalendarEvent>, DateTime>((ref, month) {
  final days = monthGridDays(month);
  return ref.watch(planningRepositoryProvider).calendar(dayKey(days.first), dayKey(days.last));
});

/// Cuántos días hacia adelante busca la tarjeta "Próximo servicio".
const kNextServiceWindowDays = 60;

/// Primer evento desde hoy (tarjeta de Inicio).
final nextServiceProvider = FutureProvider<CalendarEvent?>((ref) async {
  final today = ref.watch(todayProvider);
  final events = await ref.watch(planningRepositoryProvider).calendar(
        dayKey(today),
        dayKey(today.add(const Duration(days: kNextServiceWindowDays))),
      );
  return events.isEmpty ? null : events.first;
});

/// Tras cualquier cambio de setlists o calendario: recarga todas las vistas que los muestran.
void invalidatePlanning(WidgetRef ref) {
  ref.invalidate(setlistsProvider);
  ref.invalidate(setlistProvider);
  ref.invalidate(calendarMonthProvider);
  ref.invalidate(nextServiceProvider);
}
