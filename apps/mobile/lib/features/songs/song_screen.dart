import 'package:chords/chords.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/widgets/form_dialog.dart';
import '../auth/auth_controller.dart';
import 'data/song.dart';
import 'song_notes_tab.dart';
import 'songs_providers.dart';
import 'widgets/chord_sheet.dart';

/// Alabanza: letra con acordes, selector de tono, tamaño de letra y "Mis notas".
class SongScreen extends ConsumerWidget {
  const SongScreen({super.key, required this.songId});

  final String songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final song = ref.watch(songProvider(songId));
    return song.when(
      skipLoadingOnReload: true,
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(errorMessage(error), textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => ref.invalidate(songProvider(songId)),
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      data: (song) => _SongView(song: song),
    );
  }
}

class _SongView extends ConsumerWidget {
  const _SongView({required this.song});

  final Song song;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await confirmDialog(
      context,
      title: 'Quitar alabanza',
      message: '"${song.title}" irá a la papelera y dejará de verse para todos. '
          'Un administrador podrá restaurarla.',
      confirmLabel: 'Quitar',
    );
    if (!ok || !context.mounted) return;
    try {
      await ref.read(songsRepositoryProvider).delete(song.id);
      invalidateSongs(ref);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Alabanza quitada.')));
      context.go('/inicio');
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(errorMessage(e))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(currentUserProvider)?.isAdmin ?? false;
    final settings = ref.watch(songViewSettingsProvider);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(song.title, overflow: TextOverflow.ellipsis),
          actions: [
            IconButton(
              key: const Key('toggle_chords'),
              tooltip: settings.showChords ? 'Ver solo letra' : 'Ver acordes',
              icon: Icon(settings.showChords ? Icons.music_note : Icons.music_off),
              onPressed: () => ref.read(songViewSettingsProvider.notifier).toggleChords(),
            ),
            if (isAdmin)
              IconButton(
                key: const Key('edit_song'),
                tooltip: 'Editar alabanza',
                icon: const Icon(Icons.edit),
                onPressed: () => context.go('/inicio/alabanza/${song.id}/editar'),
              ),
            if (isAdmin)
              PopupMenuButton<String>(
                key: const Key('song_menu'),
                tooltip: 'Más opciones',
                onSelected: (_) => _delete(context, ref),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'delete', child: Text('Quitar alabanza')),
                ],
              ),
          ],
          bottom: const TabBar(tabs: [Tab(text: 'Alabanza'), Tab(text: 'Mis notas')]),
        ),
        body: TabBarView(
          children: [
            _SongTab(song: song),
            SongNotesTab(songId: song.id),
          ],
        ),
      ),
    );
  }
}

class _SongTab extends ConsumerWidget {
  const _SongTab({required this.song});

  final Song song;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final settings = ref.watch(songViewSettingsProvider);
    final semitones = ref.watch(personalKeyProvider(song.id)).valueOrNull ?? 0;
    final keyController = ref.read(personalKeyProvider(song.id).notifier);
    final original = MusicKey.parse(song.originalKey);
    final current = original?.transpose(semitones);
    final details = [
      if (song.author != null && song.author!.isNotEmpty) song.author!,
      if (song.bpm != null) '${song.bpm} BPM',
      if (song.timeSignature != null) song.timeSignature!,
    ].join(' · ');

    return SafeArea(
      top: false,
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          if (details.isNotEmpty)
            Text(details,
                style: theme.textTheme.bodyMedium!.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                )),
          const SizedBox(height: 4),
          Text(
            keyHeader(song.originalKey, semitones),
            key: const Key('key_header'),
            style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.bold),
          ),
          if (original != null) ...[
            // Dos grupos que pasan a dos renglones en pantallas angostas o letra grande.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton.filledTonal(
                    key: const Key('key_down'),
                    tooltip: 'Bajar medio tono',
                    icon: const Icon(Icons.remove),
                    onPressed: () => keyController.set(semitones - 1),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    key: const Key('key_up'),
                    tooltip: 'Subir medio tono',
                    icon: const Icon(Icons.add),
                    onPressed: () => keyController.set(semitones + 1),
                  ),
                  const SizedBox(width: 8),
                  if (semitones != 0)
                    TextButton(
                      onPressed: () => keyController.set(0),
                      child: const Text('Original'),
                    ),
                ]),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                    tooltip: 'Letra más pequeña',
                    icon: const Icon(Icons.text_decrease),
                    onPressed: settings.fontSize <= kMinFontSize
                        ? null
                        : () => ref.read(songViewSettingsProvider.notifier).changeFontSize(-2),
                  ),
                  IconButton(
                    tooltip: 'Letra más grande',
                    icon: const Icon(Icons.text_increase),
                    onPressed: settings.fontSize >= kMaxFontSize
                        ? null
                        : () => ref.read(songViewSettingsProvider.notifier).changeFontSize(2),
                  ),
                ]),
              ],
            ),
            SizedBox(
              height: 56,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final k in MusicKey.all(minor: original.minor))
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(k.name),
                        selected: k == current,
                        onSelected: (_) => keyController.set(original.semitonesTo(k)),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const Divider(height: 24),
          ChordSheet(
            document: parseChordPro(song.content),
            semitones: semitones,
            spelling: current?.spelling ?? Spelling.sharps,
            fontSize: settings.fontSize,
            showChords: settings.showChords,
          ),
        ],
      ),
    );
  }
}
