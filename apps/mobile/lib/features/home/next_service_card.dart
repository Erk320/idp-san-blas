import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/dates.dart';
import '../setlists/planning_providers.dart';

/// Tarjeta "Próximo servicio" de Inicio: el primer evento desde hoy.
/// No se muestra si no hay eventos o no hay conexión (la lista de alabanzas sigue visible).
class NextServiceCard extends ConsumerWidget {
  const NextServiceCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final event = ref.watch(nextServiceProvider).valueOrNull;
    if (event == null) return const SizedBox.shrink();
    final today = ref.watch(todayProvider);
    final scheme = Theme.of(context).colorScheme;
    final setlist = event.setlist;
    final when = event.day == today ? 'Hoy' : formatDayShort(event.day);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Card(
        key: const Key('next_service'),
        margin: EdgeInsets.zero,
        color: scheme.primaryContainer,
        child: ListTile(
          minVerticalPadding: 12,
          leading: Icon(Icons.event_available, color: scheme.onPrimaryContainer),
          title: Text(
            'Próximo servicio · $when',
            style: TextStyle(color: scheme.onPrimaryContainer, fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            setlist == null ? event.title : '${event.title} · ${setlist.name}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: scheme.onPrimaryContainer),
          ),
          trailing: Icon(Icons.chevron_right, color: scheme.onPrimaryContainer),
          onTap: () => context.go(
            setlist == null ? '/calendario?fecha=${event.date}' : '/setlists/${setlist.id}',
          ),
        ),
      ),
    );
  }
}
