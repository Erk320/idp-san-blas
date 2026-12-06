import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/avatars.dart';
import '../../core/database/local_database.dart';
import '../../core/dates.dart';
import '../../core/network/api_exception.dart';
import '../../core/realtime/realtime_controller.dart';
import '../../core/widgets/form_dialog.dart';
import '../auth/auth_controller.dart';
import 'comments_providers.dart';
import 'data/comment.dart';

const kMaxCommentLength = 2000;

/// "hoy 14:05", "ayer 09:30", "dom 13 dic 18:00".
String formatCommentTime(DateTime time, DateTime today) {
  final t = time.toLocal();
  final day = dateOnly(t);
  final clock = '${two(t.hour)}:${two(t.minute)}';
  if (day == today) return 'hoy $clock';
  if (day == today.subtract(const Duration(days: 1))) return 'ayer $clock';
  return '${formatDayShort(day)} $clock';
}

/// Conversación en la nube de una alabanza, setlist o día: mensajes en vivo, pendientes del
/// outbox y barra para escribir. Va dentro de un Scaffold que se ajusta al teclado.
class CommentThread extends ConsumerStatefulWidget {
  const CommentThread({super.key, required this.target, required this.emptyText});

  final CommentTarget target;
  final String emptyText;

  @override
  ConsumerState<CommentThread> createState() => _CommentThreadState();
}

class _CommentThreadState extends ConsumerState<CommentThread> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty) return;
    _text.clear();
    setState(() {});
    await ref.read(outboxServiceProvider).send(widget.target, body);
  }

  Future<void> _loadMore() async {
    try {
      await ref.read(commentThreadProvider(widget.target).notifier).loadMore();
    } on ApiException catch (e) {
      if (mounted) _snack(e.message);
    }
  }

  Future<void> _edit(Comment comment) async {
    await showFormDialog(
      context,
      title: 'Editar comentario',
      fieldCount: 1,
      initialValues: [comment.body],
      fields: (c) => [
        TextFormField(
          key: const Key('comment_edit_field'),
          controller: c[0],
          autofocus: true,
          minLines: 2,
          maxLines: 8,
          maxLength: kMaxCommentLength,
          validator: (v) =>
              (v ?? '').trim().isEmpty ? 'El comentario no puede estar vacío.' : null,
        ),
      ],
      onSubmit: (v) =>
          ref.read(commentThreadProvider(widget.target).notifier).edit(comment, v[0].trim()),
    );
  }

  Future<void> _delete(Comment comment, {required bool own}) async {
    final ok = await confirmDialog(
      context,
      title: 'Borrar comentario',
      message: own
          ? 'El comentario se borrará para todos.'
          : 'Vas a borrar el comentario de ${comment.author.displayName} para todos.',
      confirmLabel: 'Borrar',
    );
    if (!ok) return;
    try {
      await ref.read(commentThreadProvider(widget.target).notifier).remove(comment);
    } on ApiException catch (e) {
      if (mounted) _snack(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final thread = ref.watch(commentThreadProvider(widget.target));
    final pending = ref.watch(outboxEntriesProvider(widget.target)).valueOrNull ?? const [];
    final live = ref.watch(realtimeProvider) == RealtimeStatus.connected;
    final user = ref.watch(currentUserProvider);
    final today = ref.watch(todayProvider);

    final Widget messages = thread.when(
      skipLoadingOnRefresh: true,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _Message(
        icon: Icons.cloud_off,
        text: errorMessage(e),
        action: ('Reintentar', () => ref.invalidate(commentThreadProvider(widget.target))),
      ),
      data: (state) {
        if (state.items.isEmpty && pending.isEmpty) {
          return _Message(icon: Icons.forum_outlined, text: widget.emptyText);
        }
        // Lista invertida: lo más nuevo abajo, junto a la barra para escribir.
        final rows = <Widget>[
          for (final p in pending.reversed) _PendingTile(entry: p),
          for (final c in state.items)
            _CommentTile(
              comment: c,
              today: today,
              own: c.author.id == user?.id,
              canDelete: c.author.id == user?.id || (user?.isAdmin ?? false),
              onEdit: () => _edit(c),
              onDelete: () => _delete(c, own: c.author.id == user?.id),
            ),
          if (state.nextCursor != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Center(
                child: state.loadingMore
                    ? const CircularProgressIndicator()
                    : OutlinedButton(
                        key: const Key('comments_more'),
                        onPressed: _loadMore,
                        child: const Text('Ver mensajes anteriores'),
                      ),
              ),
            ),
        ];
        return ListView(
          key: const Key('comments_list'),
          reverse: true,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          children: rows,
        );
      },
    );

    return Column(
      children: [
        if (!live)
          Material(
            color: theme.colorScheme.surfaceContainerHighest,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  Icon(Icons.sync, size: 18, color: theme.colorScheme.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Reconectando… los mensajes se actualizan cada 30 s.',
                      key: const Key('comments_offline'),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
        Expanded(child: messages),
        const Divider(height: 1),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('comment_input'),
                    controller: _text,
                    minLines: 1,
                    maxLines: 5,
                    maxLength: kMaxCommentLength,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Escribe un comentario',
                      border: OutlineInputBorder(),
                      counterText: '',
                      isDense: true,
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('comment_send'),
                  tooltip: 'Enviar',
                  iconSize: 28,
                  onPressed: _text.text.trim().isEmpty ? null : _send,
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({
    required this.comment,
    required this.today,
    required this.own,
    required this.canDelete,
    required this.onEdit,
    required this.onDelete,
  });

  final Comment comment;
  final DateTime today;
  final bool own;
  final bool canDelete;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = comment.author;
    final meta = [
      if (a.username != null) '@${a.username}',
      formatCommentTime(comment.createdAt, today),
      if (comment.editedAt != null) 'editado',
    ].join(' · ');
    return Padding(
      key: ValueKey('comment_${comment.id}'),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AvatarView(avatarKey: a.avatarKey, size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: BoxDecoration(
                color: own
                    ? theme.colorScheme.primaryContainer
                    : theme.colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    a.displayName,
                    style: theme.textTheme.titleSmall!.copyWith(
                      fontStyle: a.deleted ? FontStyle.italic : null,
                    ),
                  ),
                  Text(meta, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 4),
                  Text(comment.body, style: theme.textTheme.bodyLarge),
                ],
              ),
            ),
          ),
          if (canDelete)
            PopupMenuButton<String>(
              key: ValueKey('comment_menu_${comment.id}'),
              tooltip: 'Opciones del comentario',
              onSelected: (action) => action == 'edit' ? onEdit() : onDelete(),
              itemBuilder: (_) => [
                if (own) const PopupMenuItem(value: 'edit', child: Text('Editar')),
                const PopupMenuItem(value: 'delete', child: Text('Borrar')),
              ],
            )
          else
            const SizedBox(width: 8),
        ],
      ),
    );
  }
}

/// Comentario propio que todavía no confirmó la API.
class _PendingTile extends ConsumerWidget {
  const _PendingTile({required this.entry});

  final OutboxComment entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final failed = entry.error != null;
    final me = ref.watch(currentUserProvider);
    return Padding(
      key: ValueKey('pending_${entry.clientId}'),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Opacity(
            opacity: 0.6,
            child: AvatarView(avatarKey: me?.avatarKey ?? defaultAvatarKey, size: 40),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: BoxDecoration(
                border: Border.all(
                  color: failed ? theme.colorScheme.error : theme.colorScheme.outline,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.body, style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        failed ? Icons.error_outline : Icons.schedule,
                        size: 16,
                        color: failed
                            ? theme.colorScheme.error
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          failed ? entry.error! : 'Pendiente: se enviará al volver la conexión',
                          key: ValueKey('pending_status_${entry.clientId}'),
                          style: theme.textTheme.bodySmall!.copyWith(
                            color: failed ? theme.colorScheme.error : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          PopupMenuButton<String>(
            key: ValueKey('pending_menu_${entry.clientId}'),
            tooltip: 'Opciones del comentario pendiente',
            onSelected: (action) => action == 'retry'
                ? ref.read(outboxServiceProvider).retry(entry.clientId)
                : ref.read(outboxServiceProvider).discard(entry.clientId),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'retry', child: Text('Reintentar ahora')),
              PopupMenuItem(value: 'discard', child: Text('Descartar')),
            ],
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final (String, VoidCallback)? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 24),
          Icon(icon, size: 48, color: theme.colorScheme.primary),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
          if (action case (final label, final onPressed)) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onPressed, child: Text(label)),
          ],
        ],
      ),
    );
  }
}
