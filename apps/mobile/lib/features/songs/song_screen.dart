import 'package:chords/chords.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/widgets/link_opener.dart';
import '../../core/widgets/form_dialog.dart';
import '../auth/auth_controller.dart';
import '../comments/comment_thread.dart';
import '../comments/data/comment.dart';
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
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(song.title, overflow: TextOverflow.ellipsis),
          actions: [
            IconButton(
              key: const Key('song_stage'),
              tooltip: 'Modo escenario',
              icon: const Icon(Icons.slideshow_outlined),
              onPressed: () => context.go('/inicio/alabanza/${song.id}/escenario'),
            ),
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
          bottom: const TabBar(
            tabs: [Tab(text: 'Alabanza'), Tab(text: 'Chat'), Tab(text: 'Mis notas')],
          ),
        ),
        body: TabBarView(
          children: [
            SongSheetView(song: song),
            CommentThread(
              target: CommentTarget.song(song.id),
              emptyText: 'Aún no hay comentarios. Pregunta o comenta algo de esta alabanza.',
            ),
            SongNotesTab(songId: song.id),
          ],
        ),
      ),
    );
  }
}

/// Letra con acordes y controles de tono y tamaño. [assignedKey] es el tono fijado en
/// el setlist; el ajuste personal del músico se aplica encima.
class SongSheetView extends ConsumerWidget {
  const SongSheetView({
    super.key,
    required this.song,
    this.assignedKey,
    this.stage = false,
    this.controller,
  });

  final Song song;
  final String? assignedKey;

  /// Modo escenario: solo el tono y la letra, más grande.
  final bool stage;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final settings = ref.watch(songViewSettingsProvider);
    final stageFont = ref.watch(stageSettingsProvider.select((s) => s.fontSize));
    final semitones = ref.watch(personalKeyProvider(song.id)).valueOrNull ?? 0;
    final keyController = ref.read(personalKeyProvider(song.id).notifier);
    final original = MusicKey.parse(song.originalKey);
    final base = baseKey(song.originalKey, assignedKey);
    final current = base?.transpose(semitones);
    final assigned = base != null && base != original;
    final details = [
      if (song.author != null && song.author!.isNotEmpty) song.author!,
      if (song.bpm != null) '${song.bpm} BPM',
      if (song.timeSignature != null) song.timeSignature!,
    ].join(' · ');

    return SafeArea(
      top: false,
      bottom: false,
      child: ListView(
        key: const Key('song_sheet'),
        controller: controller,
        padding: EdgeInsets.fromLTRB(16, 12, 16, stage ? 96 : 32),
        children: [
          if (details.isNotEmpty && !stage)
            Text(details,
                style: theme.textTheme.bodyMedium!.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                )),
          if (!stage && (song.referenceUrl ?? '').isNotEmpty) ReferenceLink(url: song.referenceUrl!),
          const SizedBox(height: 4),
          Text(
            keyHeader(song.originalKey, semitones, assignedKey: assignedKey),
            key: const Key('key_header'),
            style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.bold),
          ),
          if (original != null && !stage) ...[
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
                      child: Text(assigned ? 'Tono asignado' : 'Original'),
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
                        onSelected: (_) => keyController.set(base!.semitonesTo(k)),
                      ),
                    ),
                ],
              ),
            ),
          ],
          Divider(height: stage ? 16 : 24),
          ChordSheet(
            document: parseChordPro(song.content),
            // Los acordes están escritos en el tono original.
            semitones: current == null ? 0 : current.root - original!.root,
            spelling: current?.spelling ?? Spelling.sharps,
            fontSize: stage ? stageFont : settings.fontSize,
            showChords: settings.showChords,
          ),
        ],
      ),
    );
  }
}

/// "Escuchar referencia": abre el enlace de la alabanza (YouTube, Spotify…) fuera de la app.
class ReferenceLink extends ConsumerWidget {
  const ReferenceLink({super.key, required this.url});

  final String url;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uri = Uri.tryParse(url);
    final host = uri?.host.replaceFirst(RegExp(r'^(www|m)\.'), '') ?? '';
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        key: const Key('reference_link'),
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ),
        icon: const Icon(Icons.play_circle_outline),
        label: Text(
          host.isEmpty ? 'Escuchar referencia' : 'Escuchar referencia · $host',
          overflow: TextOverflow.ellipsis,
        ),
        onPressed: () async {
          final opened = uri != null && await ref.read(linkOpenerProvider)(uri);
          if (!opened && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('No se pudo abrir el enlace de referencia.')),
            );
          }
        },
      ),
    );
  }
}
