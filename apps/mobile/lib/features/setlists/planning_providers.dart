import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../core/providers.dart';
import '../../core/sync/team_data_controller.dart';
import '../calendar/data/calendar_event.dart';
import 'data/planning_repository.dart';
import 'data/setlist.dart';

final planningRepositoryProvider = Provider<PlanningRepository>(
  (ref) => HttpPlanningRepository(ref.watch(dioProvider)),
);

/// Pestaña Setlists (desde la caché): próximos primero (por fecha), luego el resto.
final setlistsProvider = FutureProvider<List<SetlistSummary>>((ref) async {
  final data = await ref.watch(teamDataProvider.future);
  return sortSetlists(data.setlistList, ref.watch(todayProvider));
});

/// Un setlist: de la caché; si aún no está (recién creado), del servidor.
final setlistProvider = FutureProvider.autoDispose.family<Setlist, String>((ref, id) async {
  final cached = (await ref.watch(teamDataProvider.future)).setlist(id);
  return cached ?? ref.read(planningRepositoryProvider).setlist(id);
});

/// Eventos visibles en la cuadrícula de un mes (incluye los días de los meses vecinos).
final calendarMonthProvider =
    FutureProvider.family<List<CalendarEvent>, DateTime>((ref, month) async {
  final days = monthGridDays(month);
  return (await ref.watch(teamDataProvider.future)).eventsBetween(days.first, days.last);
});

/// Cuántos días hacia adelante busca la tarjeta "Próximo servicio".
const kNextServiceWindowDays = 60;

/// Primer evento desde hoy (tarjeta de Inicio).
final nextServiceProvider = FutureProvider<CalendarEvent?>((ref) async {
  final today = ref.watch(todayProvider);
  final events = (await ref.watch(teamDataProvider.future)).eventsBetween(
    today,
    today.add(const Duration(days: kNextServiceWindowDays)),
  );
  return events.isEmpty ? null : events.first;
});

/// Tras cualquier cambio de setlists o calendario: sincroniza la caché.
Future<void> invalidatePlanning(WidgetRef ref) => syncTeamData(ref);
