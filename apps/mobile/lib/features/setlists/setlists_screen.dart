import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../core/dates.dart';
import '../../core/network/api_exception.dart';
import '../../core/widgets/form_dialog.dart';
import '../../core/sync/team_data_controller.dart';
import '../announcements/pulsing_badge.dart';
import '../auth/auth_controller.dart';
import '../comments/comments_providers.dart';
import 'data/setlist.dart';
import 'planning_providers.dart';
import 'widgets/date_chip.dart';
import 'widgets/message_view.dart';

/// Pestaña Setlists: chip con la fecha si vienen del calendario.
class SetlistsScreen extends ConsumerWidget {
  const SetlistsScreen({super.key, this.selectedId});

  /// En tabletas: el setlist abierto en el panel de detalle.
  final String? selectedId;

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    String? createdId;
    await showFormDialog(
      context,
      title: 'Nuevo setlist',
      submitLabel: 'Crear',
      fieldCount: 1,
      fields: (c) => [
        TextFormField(
          key: const Key('setlist_name'),
          controller: c[0],
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Nombre', hintText: 'Culto de jóvenes'),
          validator: validateSetlistName,
        ),
      ],
      onSubmit: (v) async {
        createdId = (await ref.read(planningRepositoryProvider).createSetlist(v[0].trim())).id;
      },
    );
    if (createdId == null || !context.mounted) return;
    invalidatePlanning(ref);
    // Recién creado: directo a agregar alabanzas.
    context.go('/setlists/$createdId/editar');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(currentUserProvider)?.isAdmin ?? false;
    final today = ref.watch(todayProvider);
    final setlists = ref.watch(setlistsProvider);

    Future<void> refresh() => syncTeamData(ref);

    return Scaffold(
      appBar: AppBar(title: const Text('Setlists')),
      floatingActionButton: isAdmin
          ? FloatingActionButton(
              key: const Key('add_setlist'),
              // En tableta la lista vive junto a otras pantallas: sin animación compartida.
              heroTag: null,
              tooltip: 'Nuevo setlist',
              onPressed: () => _create(context, ref),
              child: const Icon(Icons.playlist_add),
            )
          : null,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: refresh,
          child: setlists.when(
            skipLoadingOnReload: true,
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => MessageView(
              icon: Icons.cloud_off,
              text: errorMessage(e),
              action: ('Reintentar', refresh),
            ),
            data: (list) => list.isEmpty
                ? MessageView(
                    icon: Icons.queue_music,
                    text: isAdmin
                        ? 'Aún no hay setlists. Crea uno con el botón o desde un día del calendario.'
                        : 'Aún no hay setlists.',
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 88),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) => _SetlistTile(
                      list[i],
                      today: today,
                      selected: list[i].id == selectedId,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

String? validateSetlistName(String? v) {
  final t = (v ?? '').trim();
  if (t.isEmpty) return 'Escribe un nombre.';
  if (t.length > 100) return 'Máximo 100 caracteres.';
  return null;
}

class _SetlistTile extends StatelessWidget {
  const _SetlistTile(this.setlist, {required this.today, this.selected = false});

  final SetlistSummary setlist;
  final DateTime today;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final event = setlist.displayEvent(today);
    final count = setlist.itemCount;
    return ListTile(
      minVerticalPadding: 12,
      selected: selected,
      title: Text(setlist.name),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (event != null) DateChip(day: event.day, past: event.day.isBefore(today)),
            Text(count == 1 ? '1 alabanza' : '$count alabanzas'),
          ],
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ChatUnread(setlist.id),
          const Icon(Icons.chevron_right),
        ],
      ),
      onTap: () => context.go('/setlists/${setlist.id}'),
    );
  }
}

/// En la lista: ícono de chat solo si hay mensajes sin leer.
class _ChatUnread extends ConsumerWidget {
  const _ChatUnread(this.setlistId);

  final String setlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(
      setlistChatUnreadProvider.select((u) => u.valueOrNull?[setlistId] ?? 0),
    );
    if (count == 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: SetlistChatIcon(key: Key('list_chat_unread_$setlistId'), setlistId: setlistId),
    );
  }
}
