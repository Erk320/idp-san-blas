import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/local_database.dart';
import '../../core/providers.dart';
import '../../core/widgets/form_dialog.dart';
import '../auth/auth_controller.dart';
import 'songs_providers.dart';

const kMaxNoteLength = 2000;

/// "05/12/2026 18:30"
String formatNoteDate(DateTime date) {
  final d = date.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
}

/// "Mis notas": privadas, guardadas solo en este teléfono.
class SongNotesTab extends ConsumerStatefulWidget {
  const SongNotesTab({super.key, required this.songId});

  final String songId;

  @override
  ConsumerState<SongNotesTab> createState() => _SongNotesTabState();
}

class _SongNotesTabState extends ConsumerState<SongNotesTab> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final body = _text.text.trim();
    final user = ref.read(currentUserProvider);
    if (body.isEmpty || user == null) return;
    await ref.read(localDatabaseProvider).addNote(
          userId: user.id,
          username: user.username,
          targetType: 'song',
          targetId: widget.songId,
          body: body,
        );
    _text.clear();
    if (mounted) FocusScope.of(context).unfocus();
  }

  Future<void> _edit(LocalNote note) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    await showFormDialog(
      context,
      title: 'Editar nota',
      fieldCount: 1,
      initialValues: [note.body],
      fields: (c) => [
        TextFormField(
          controller: c[0],
          autofocus: true,
          minLines: 3,
          maxLines: 8,
          maxLength: kMaxNoteLength,
          validator: (v) => (v ?? '').trim().isEmpty ? 'La nota no puede estar vacía.' : null,
        ),
      ],
      onSubmit: (v) => ref.read(localDatabaseProvider).updateNote(note.id, user.id, v[0].trim()),
    );
  }

  Future<void> _delete(LocalNote note) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final ok = await confirmDialog(
      context,
      title: 'Borrar nota',
      message: 'La nota se borrará de este teléfono.',
      confirmLabel: 'Borrar',
    );
    if (ok) await ref.read(localDatabaseProvider).deleteNote(note.id, user.id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final notes = ref.watch(songNotesProvider(widget.songId));
    return SafeArea(
      top: false,
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Text(
            'Tus notas se guardan solo en este teléfono; nadie más las ve.',
            style: theme.textTheme.bodyMedium!.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('note_input'),
            controller: _text,
            minLines: 2,
            maxLines: 6,
            maxLength: kMaxNoteLength,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Escribe una nota (p. ej. "entrar después del 2.º coro")',
              border: OutlineInputBorder(),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              key: const Key('note_save'),
              onPressed: _text.text.trim().isEmpty ? null : _add,
              icon: const Icon(Icons.note_add),
              label: const Text('Guardar nota'),
            ),
          ),
          const SizedBox(height: 16),
          ...notes.when(
            loading: () => const [Center(child: CircularProgressIndicator())],
            error: (_, __) => const [Text('No se pudieron leer las notas.')],
            data: (list) => list.isEmpty
                ? [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text('Aún no tienes notas para esta alabanza.',
                          textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
                    ),
                  ]
                : [
                    for (final note in list)
                      Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
                          title: Text(note.body),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text('@${note.username} · ${formatNoteDate(note.createdAt)}'),
                          ),
                          trailing: PopupMenuButton<String>(
                            tooltip: 'Opciones de la nota',
                            onSelected: (action) => action == 'edit' ? _edit(note) : _delete(note),
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'edit', child: Text('Editar')),
                              PopupMenuItem(value: 'delete', child: Text('Borrar')),
                            ],
                          ),
                        ),
                      ),
                  ],
          ),
        ],
      ),
    );
  }
}
