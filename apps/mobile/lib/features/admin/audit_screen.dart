import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../core/network/api_exception.dart';
import 'admin_providers.dart';
import 'data/admin_models.dart';
import 'users_screen.dart';

/// Acciones de la auditoría en lenguaje del equipo.
const Map<String, String> auditActionLabels = {
  'user.elevate': 'se hizo administrador',
  'user.approve': 'aprobó la cuenta de',
  'user.disable': 'deshabilitó a',
  'user.enable': 'habilitó a',
  'user.demote': 'quitó el rol de admin a',
  'user.delete': 'eliminó la cuenta de',
  'user.password_reset': 'generó un código de contraseña para',
  'master_password.change': 'cambió la Master Password',
  'song.create': 'creó la alabanza',
  'song.update': 'editó la alabanza',
  'song.delete': 'envió a la papelera',
  'song.restore': 'restauró la alabanza',
  'setlist.create': 'creó el setlist',
  'setlist.update': 'editó el setlist',
  'setlist.items': 'cambió las alabanzas del setlist',
  'setlist.duplicate': 'duplicó el setlist',
  'setlist.delete': 'eliminó el setlist',
  'event.create': 'creó el evento',
  'event.update': 'editó el evento',
  'event.delete': 'eliminó el evento',
  'comment.delete': 'borró un comentario de',
  'announcement.create': 'publicó el comunicado',
};

/// Frase de una entrada: "ANA creó la alabanza Cuán grande es Él".
String auditSentence(AuditEntry e) {
  final who = e.actorName ?? 'Usuario eliminado';
  final what = auditActionLabels[e.action] ?? e.action;
  // user.elevate se refiere a sí mismo: no repetir el nombre.
  final target = e.action == 'user.elevate' ? null : e.targetLabel;
  return [who, what, if (target != null && target.isNotEmpty) target].join(' ');
}

String _when(DateTime d) => '${formatDayShort(d)} · ${two(d.hour)}:${two(d.minute)}';

class AuditScreen extends ConsumerWidget {
  const AuditScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audit = ref.watch(auditProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Auditoría')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: audit.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => AdminErrorView(
                message: e is ApiException ? e.message : 'No se pudo cargar.',
                onRetry: () => ref.invalidate(auditProvider),
              ),
              data: (state) => state.items.isEmpty
                  ? const Center(child: Text('Todavía no hay acciones registradas.'))
                  : RefreshIndicator(
                      onRefresh: () => ref.refresh(auditProvider.future),
                      child: ListView.builder(
                        padding: const EdgeInsets.only(bottom: 24),
                        itemCount: state.items.length + (state.nextCursor == null ? 0 : 1),
                        itemBuilder: (context, i) {
                          if (i == state.items.length) {
                            return Padding(
                              padding: const EdgeInsets.all(16),
                              child: OutlinedButton(
                                key: const Key('audit_more'),
                                style:
                                    OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                                onPressed: state.loadingMore
                                    ? null
                                    : () => _loadMore(context, ref),
                                child: Text(state.loadingMore ? 'Cargando…' : 'Ver más'),
                              ),
                            );
                          }
                          final e = state.items[i];
                          return ListTile(
                            key: Key('audit_${e.id}'),
                            minVerticalPadding: 8,
                            leading: Icon(_iconFor(e.action)),
                            title: Text(auditSentence(e)),
                            subtitle: Text(_when(e.createdAt)),
                          );
                        },
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _loadMore(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(auditProvider.notifier).loadMore();
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  IconData _iconFor(String action) => switch (action.split('.').first) {
        'user' => Icons.person_outline,
        'master_password' => Icons.key_outlined,
        'song' => Icons.music_note_outlined,
        'setlist' => Icons.queue_music,
        'event' => Icons.event_outlined,
        'comment' => Icons.chat_bubble_outline,
        'announcement' => Icons.campaign_outlined,
        _ => Icons.history,
      };
}
