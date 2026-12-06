import 'package:chords/chords.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/widgets/form_dialog.dart';
import '../../core/widgets/form_layout.dart';
import '../songs/data/song.dart';
import '../songs/songs_providers.dart';
import 'data/setlist.dart';
import 'planning_providers.dart';
import 'widgets/message_view.dart';

/// Máximo de alabanzas por setlist (igual que la API).
const kMaxSetlistItems = 50;

/// Editor (admin): agregar alabanzas, ordenarlas y fijar su tono.
class SetlistEditorScreen extends ConsumerWidget {
  const SetlistEditorScreen({super.key, required this.setlistId});

  final String setlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(setlistProvider(setlistId)).when(
          loading: () => Scaffold(
            appBar: AppBar(title: const Text('Editar setlist')),
            body: const Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Scaffold(
            appBar: AppBar(title: const Text('Editar setlist')),
            body: SafeArea(child: MessageView(icon: Icons.cloud_off, text: errorMessage(e))),
          ),
          data: (s) => _Editor(setlist: s),
        );
  }
}

/// Fila del editor con una clave única (una alabanza puede repetirse).
class _Entry {
  _Entry(this.id, this.item);
  final int id;
  SetlistItem item;
}

class _Editor extends ConsumerStatefulWidget {
  const _Editor({required this.setlist});

  final Setlist setlist;

  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  var _nextId = 0;
  late final List<_Entry> _entries = [
    for (final item in widget.setlist.items) _Entry(_nextId++, item),
  ];
  bool _dirty = false;
  bool _saving = false;
  String? _error;

  void _change(VoidCallback fn) => setState(() {
        fn();
        _dirty = true;
      });

  Future<void> _addSongs() async {
    final song = await showModalBottomSheet<SongSummary>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _SongPicker(),
    );
    if (song == null) return;
    _change(() => _entries.add(_Entry(
          _nextId++,
          SetlistItem(
            song: SetlistSongRef(
              id: song.id,
              title: song.title,
              author: song.author,
              originalKey: song.originalKey,
            ),
          ),
        )));
  }

  Future<void> _editNote(_Entry entry) async {
    await showFormDialog(
      context,
      title: 'Nota para "${entry.item.song.title}"',
      fieldCount: 1,
      initialValues: [entry.item.note ?? ''],
      fields: (c) => [
        TextFormField(
          key: const Key('item_note'),
          controller: c[0],
          autofocus: true,
          maxLength: 200,
          decoration: const InputDecoration(hintText: 'Solo piano en la primera estrofa'),
        ),
      ],
      onSubmit: (v) async {
        final note = v[0].trim();
        _change(() => entry.item = entry.item.copyWith(note: () => note.isEmpty ? null : note));
      },
    );
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(planningRepositoryProvider)
          .replaceItems(widget.setlist.id, [for (final e in _entries) e.item]);
      invalidatePlanning(ref);
      if (!mounted) return;
      _dirty = false;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Setlist guardado.')));
      context.go('/setlists/${widget.setlist.id}');
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmDiscard() async {
    final ok = await confirmDialog(
      context,
      title: 'Descartar cambios',
      message: 'Tienes cambios sin guardar. ¿Salir sin guardarlos?',
      confirmLabel: 'Descartar',
    );
    if (ok && mounted) {
      _dirty = false;
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final full = _entries.length >= kMaxSetlistItems;
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.setlist.name, overflow: TextOverflow.ellipsis),
          actions: [
            TextButton(
              key: const Key('setlist_save'),
              onPressed: _saving ? null : _save,
              child: const Text('Guardar'),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: FormErrorText(_error),
              ),
              Expanded(
                child: _entries.isEmpty
                    ? const MessageView(
                        icon: Icons.library_music_outlined,
                        text: 'Agrega alabanzas de la biblioteca con el botón de abajo.',
                      )
                    : ReorderableListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                        buildDefaultDragHandles: false,
                        itemCount: _entries.length,
                        onReorder: (from, to) => _change(() {
                          if (to > from) to--;
                          _entries.insert(to, _entries.removeAt(from));
                        }),
                        itemBuilder: (context, i) => _EntryCard(
                          key: ValueKey(_entries[i].id),
                          index: i,
                          item: _entries[i].item,
                          onKey: (k) => _change(
                            () => _entries[i].item = _entries[i].item.copyWith(keyOverride: () => k),
                          ),
                          onNote: () => _editNote(_entries[i]),
                          onRemove: () => _change(() => _entries.removeAt(i)),
                        ),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('add_item'),
                        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                        onPressed: full ? null : _addSongs,
                        icon: const Icon(Icons.add),
                        label: Text(full ? 'Máximo $kMaxSetlistItems' : 'Agregar alabanza'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PrimaryButton(label: 'Guardar', loading: _saving, onPressed: _save),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({
    super.key,
    required this.index,
    required this.item,
    required this.onKey,
    required this.onNote,
    required this.onRemove,
  });

  final int index;
  final SetlistItem item;
  final ValueChanged<String?> onKey;
  final VoidCallback onNote;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final original = MusicKey.parse(item.song.originalKey);
    // Solo tonos del mismo modo (mayor/menor) que la alabanza.
    final keys = [
      for (final k in MusicKey.all(minor: original?.minor ?? false))
        if (k != original) k.name,
    ];
    final current = item.keyOverride == null ? null : MusicKey.parse(item.keyOverride!)?.name;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ReorderableDragStartListener(
                  index: index,
                  child: const SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(Icons.drag_handle, semanticLabel: 'Arrastrar para ordenar'),
                  ),
                ),
                Expanded(
                  child: Text(
                    '${index + 1}. ${item.song.title}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Nota',
                  icon: Icon(item.note == null ? Icons.sticky_note_2_outlined : Icons.sticky_note_2),
                  onPressed: onNote,
                ),
                IconButton(
                  tooltip: 'Quitar del setlist',
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: onRemove,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 48, right: 12),
              child: Row(
                children: [
                  const Text('Tono:'),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButton<String?>(
                      key: ValueKey('item_key_$index'),
                      isExpanded: true,
                      value: keys.contains(current) ? current : null,
                      items: [
                        DropdownMenuItem(
                          value: null,
                          child: Text('Original (${item.song.originalKey})'),
                        ),
                        for (final k in keys) DropdownMenuItem(value: k, child: Text(k)),
                      ],
                      onChanged: onKey,
                    ),
                  ),
                ],
              ),
            ),
            if (item.note != null)
              Padding(
                padding: const EdgeInsets.only(left: 48, right: 12),
                child: Text(item.note!, style: Theme.of(context).textTheme.bodySmall),
              ),
            if (item.song.deleted)
              const Padding(
                padding: EdgeInsets.only(left: 48, right: 12),
                child: Text('Quitada de la biblioteca'),
              ),
          ],
        ),
      ),
    );
  }
}

/// Hoja para elegir una alabanza de la biblioteca, con buscador por título.
class _SongPicker extends ConsumerStatefulWidget {
  const _SongPicker();

  @override
  ConsumerState<_SongPicker> createState() => _SongPickerState();
}

class _SongPickerState extends ConsumerState<_SongPicker> {
  String _q = '';

  static String _plain(String s) => s
      .toLowerCase()
      .replaceAll(RegExp('[áà]'), 'a')
      .replaceAll(RegExp('[éè]'), 'e')
      .replaceAll(RegExp('[íì]'), 'i')
      .replaceAll(RegExp('[óò]'), 'o')
      .replaceAll(RegExp('[úùü]'), 'u')
      .replaceAll('ñ', 'n');

  @override
  Widget build(BuildContext context) {
    final songs = ref.watch(allSongsProvider);
    final insets = MediaQuery.viewInsetsOf(context);
    return Padding(
      padding: EdgeInsets.only(bottom: insets.bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.75,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                key: const Key('picker_search'),
                autofocus: false,
                onChanged: (v) => setState(() => _q = _plain(v.trim())),
                decoration: const InputDecoration(
                  hintText: 'Buscar alabanza por título o autor',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            Expanded(
              child: songs.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => MessageView(icon: Icons.cloud_off, text: errorMessage(e)),
                data: (list) {
                  final filtered = [
                    for (final s in list)
                      if (_q.isEmpty || _plain('${s.title} ${s.author ?? ''}').contains(_q)) s,
                  ];
                  if (filtered.isEmpty) {
                    return const MessageView(
                      icon: Icons.search_off,
                      text: 'No se encontraron alabanzas.',
                    );
                  }
                  return ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (context, i) => ListTile(
                      title: Text(filtered[i].title),
                      subtitle: filtered[i].author == null ? null : Text(filtered[i].author!),
                      trailing: Text(filtered[i].originalKey),
                      onTap: () => Navigator.of(context).pop(filtered[i]),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
