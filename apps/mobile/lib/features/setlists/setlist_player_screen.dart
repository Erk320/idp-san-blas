import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../songs/song_screen.dart';
import '../songs/songs_providers.dart';
import 'data/setlist.dart';
import 'planning_providers.dart';
import 'widgets/message_view.dart';

/// Modo presentación: desliza entre las alabanzas del setlist, cada una en su tono asignado.
class SetlistPlayerScreen extends ConsumerWidget {
  const SetlistPlayerScreen({super.key, required this.setlistId, this.initialIndex = 0});

  final String setlistId;
  final int initialIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(setlistProvider(setlistId)).when(
          loading: () => Scaffold(
            appBar: AppBar(),
            body: const Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Scaffold(
            appBar: AppBar(),
            body: SafeArea(child: MessageView(icon: Icons.cloud_off, text: errorMessage(e))),
          ),
          data: (s) => s.items.isEmpty
              ? Scaffold(
                  appBar: AppBar(title: Text(s.name)),
                  body: const SafeArea(
                    child: MessageView(icon: Icons.queue_music, text: 'El setlist está vacío.'),
                  ),
                )
              : _Player(
                  setlist: s,
                  initialIndex: initialIndex.clamp(0, s.items.length - 1),
                ),
        );
  }
}

class _Player extends StatefulWidget {
  const _Player({required this.setlist, required this.initialIndex});

  final Setlist setlist;
  final int initialIndex;

  @override
  State<_Player> createState() => _PlayerState();
}

class _PlayerState extends State<_Player> {
  late final _pages = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int delta) => _pages.animateToPage(
        _index + delta,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );

  @override
  Widget build(BuildContext context) {
    final items = widget.setlist.items;
    final item = items[_index];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${_index + 1}/${items.length} · ${item.song.title}',
          key: const Key('player_title'),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Alabanza anterior',
            icon: const Icon(Icons.chevron_left),
            onPressed: _index > 0 ? () => _go(-1) : null,
          ),
          IconButton(
            key: const Key('player_next'),
            tooltip: 'Alabanza siguiente',
            icon: const Icon(Icons.chevron_right),
            onPressed: _index < items.length - 1 ? () => _go(1) : null,
          ),
        ],
      ),
      body: PageView.builder(
        controller: _pages,
        itemCount: items.length,
        onPageChanged: (i) => setState(() => _index = i),
        itemBuilder: (context, i) => _PlayerPage(item: items[i]),
      ),
    );
  }
}

class _PlayerPage extends ConsumerWidget {
  const _PlayerPage({required this.item});

  final SetlistItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (item.song.deleted) {
      return const MessageView(
        icon: Icons.delete_outline,
        text: 'Esta alabanza fue quitada de la biblioteca.',
      );
    }
    return ref.watch(songProvider(item.song.id)).when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => MessageView(
            icon: Icons.cloud_off,
            text: errorMessage(e),
            action: ('Reintentar', () => ref.invalidate(songProvider(item.song.id))),
          ),
          data: (song) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (item.note != null && item.note!.isNotEmpty)
                Container(
                  color: Theme.of(context).colorScheme.tertiaryContainer,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text(
                    item.note!,
                    style: TextStyle(color: Theme.of(context).colorScheme.onTertiaryContainer),
                  ),
                ),
              Expanded(child: SongSheetView(song: song, assignedKey: item.keyOverride)),
            ],
          ),
        );
  }
}
