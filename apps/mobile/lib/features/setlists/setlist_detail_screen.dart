import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/dates.dart';
import '../../core/network/api_exception.dart';
import '../../core/widgets/form_dialog.dart';
import '../announcements/pulsing_badge.dart';
import '../auth/auth_controller.dart';
import '../comments/comments_screen.dart';
import '../comments/data/comment.dart';
import 'data/setlist.dart';
import 'planning_providers.dart';
import 'setlists_screen.dart';
import 'widgets/message_view.dart';

/// Detalle: alabanzas en orden con su tono asignado y vínculo al calendario.
class SetlistDetailScreen extends ConsumerWidget {
  const SetlistDetailScreen({super.key, required this.setlistId});

  final String setlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setlist = ref.watch(setlistProvider(setlistId));
    return setlist.when(
      skipLoadingOnReload: true,
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          child: MessageView(
            icon: Icons.cloud_off,
            text: errorMessage(e),
            action: ('Reintentar', () => ref.invalidate(setlistProvider(setlistId))),
          ),
        ),
      ),
      data: (s) => _SetlistView(setlist: s),
    );
  }
}

class _SetlistView extends ConsumerWidget {
  const _SetlistView({required this.setlist});

  final Setlist setlist;

  void _snack(BuildContext context, String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final ok = await showFormDialog(
      context,
      title: 'Renombrar setlist',
      fieldCount: 1,
      initialValues: [setlist.name],
      fields: (c) => [
        TextFormField(
          controller: c[0],
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nombre'),
          validator: validateSetlistName,
        ),
      ],
      onSubmit: (v) => ref.read(planningRepositoryProvider).renameSetlist(setlist.id, v[0].trim()),
    );
    if (ok) invalidatePlanning(ref);
  }

  Future<void> _duplicate(BuildContext context, WidgetRef ref) async {
    final today = ref.read(todayProvider);
    final day = await showDatePicker(
      context: context,
      helpText: 'Duplicar para el día',
      initialDate: today,
      firstDate: today.subtract(const Duration(days: 365)),
      lastDate: today.add(const Duration(days: 730)),
    );
    if (day == null || !context.mounted) return;
    String? copyId;
    await showFormDialog(
      context,
      title: 'Duplicar a ${formatDayLong(day, today: today)}',
      submitLabel: 'Duplicar',
      fieldCount: 1,
      initialValues: [defaultEventTitle(day)],
      fields: (c) => [
        TextFormField(
          key: const Key('event_title'),
          controller: c[0],
          decoration: const InputDecoration(labelText: 'Evento'),
          validator: validateEventTitle,
        ),
      ],
      onSubmit: (v) async {
        copyId = (await ref
                .read(planningRepositoryProvider)
                .duplicateSetlist(setlist.id, date: dayKey(day), eventTitle: v[0].trim()))
            .id;
      },
    );
    if (copyId == null || !context.mounted) return;
    invalidatePlanning(ref);
    _snack(context, 'Setlist duplicado para el ${formatDayShort(day)}.');
    context.go('/setlists/$copyId');
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await confirmDialog(
      context,
      title: 'Borrar setlist',
      message: '"${setlist.name}" se borrará para todos. Los días del calendario '
          'quedarán sin setlist.',
      confirmLabel: 'Borrar',
    );
    if (!ok || !context.mounted) return;
    try {
      await ref.read(planningRepositoryProvider).deleteSetlist(setlist.id);
      invalidatePlanning(ref);
      if (!context.mounted) return;
      _snack(context, 'Setlist borrado.');
      context.go('/setlists');
    } catch (e) {
      if (context.mounted) _snack(context, errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isAdmin = ref.watch(currentUserProvider)?.isAdmin ?? false;
    final items = setlist.items;

    return Scaffold(
      appBar: AppBar(
        title: Text(setlist.name, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            key: const Key('setlist_chat'),
            tooltip: 'Comentarios del setlist',
            icon: SetlistChatIcon(setlistId: setlist.id),
            onPressed: () =>
                context.push(chatLocation(CommentTarget.setlist(setlist.id), setlist.name)),
          ),
          if (isAdmin)
            IconButton(
              key: const Key('edit_setlist'),
              tooltip: 'Editar alabanzas',
              icon: const Icon(Icons.edit),
              onPressed: () => context.go('/setlists/${setlist.id}/editar'),
            ),
          if (isAdmin)
            PopupMenuButton<String>(
              key: const Key('setlist_menu'),
              tooltip: 'Más opciones',
              onSelected: (action) => switch (action) {
                'rename' => _rename(context, ref),
                'duplicate' => _duplicate(context, ref),
                _ => _delete(context, ref),
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'rename', child: Text('Renombrar')),
                PopupMenuItem(value: 'duplicate', child: Text('Duplicar a otra fecha')),
                PopupMenuItem(value: 'delete', child: Text('Borrar setlist')),
              ],
            ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(setlistProvider(setlist.id));
            try {
              await ref.read(setlistProvider(setlist.id).future);
            } catch (_) {}
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              // Vínculo de ida y vuelta con el calendario.
              for (final e in setlist.events)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      alignment: Alignment.centerLeft,
                    ),
                    icon: const Icon(Icons.calendar_month),
                    label: Text(
                      'Ver en calendario · ${formatDayShort(e.day)} · ${e.title}',
                      overflow: TextOverflow.ellipsis,
                    ),
                    onPressed: () => context.go('/calendario?fecha=${e.date}'),
                  ),
                ),
              if (items.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: FilledButton.icon(
                    key: const Key('play_setlist'),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Tocar (deslizar entre alabanzas)'),
                    onPressed: () => context.go('/setlists/${setlist.id}/tocar?i=0'),
                  ),
                ),
              const SizedBox(height: 8),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Text(
                    isAdmin
                        ? 'Este setlist aún no tiene alabanzas. Agrégalas con el lápiz.'
                        : 'Este setlist aún no tiene alabanzas.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
              for (final (i, item) in items.indexed)
                _ItemTile(
                  index: i,
                  item: item,
                  onTap: item.song.deleted
                      ? null
                      : () => context.go('/setlists/${setlist.id}/tocar?i=$i'),
                ),
              if (setlist.events.isEmpty && setlist.source == 'manual' && isAdmin)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    'Para asignarlo a un día, toca el día en el Calendario → "Asignar setlist".',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({required this.index, required this.item, this.onTap});

  final int index;
  final SetlistItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final changed = item.keyOverride != null && item.keyOverride != item.song.originalKey;
    final subtitle = [
      if (item.song.deleted) 'Quitada de la biblioteca',
      if (changed) 'Original ${item.song.originalKey}',
      if (item.note != null && item.note!.isNotEmpty) item.note!,
    ].join(' · ');
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        minVerticalPadding: 12,
        leading: CircleAvatar(child: Text('${index + 1}')),
        title: Text(
          item.song.title,
          style: item.song.deleted ? const TextStyle(decoration: TextDecoration.lineThrough) : null,
        ),
        subtitle: subtitle.isEmpty ? null : Text(subtitle),
        trailing: Container(
          constraints: const BoxConstraints(minWidth: 48),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: changed ? scheme.primaryContainer : scheme.secondaryContainer,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            item.key,
            textAlign: TextAlign.center,
            semanticsLabel: 'Tono ${item.key}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: changed ? scheme.onPrimaryContainer : scheme.onSecondaryContainer,
            ),
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}

String? validateEventTitle(String? v) {
  final t = (v ?? '').trim();
  if (t.isEmpty) return 'Escribe el nombre del evento.';
  if (t.length > 100) return 'Máximo 100 caracteres.';
  return null;
}
