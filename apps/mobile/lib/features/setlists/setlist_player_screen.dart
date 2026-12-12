import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/screen_awake.dart';
import '../songs/data/song.dart';
import '../songs/song_screen.dart';
import '../songs/songs_providers.dart';
import 'data/setlist.dart';
import 'planning_providers.dart';
import 'widgets/message_view.dart';

/// Tocar un setlist: desliza entre sus alabanzas, cada una en su tono asignado.
class SetlistPlayerScreen extends ConsumerWidget {
  const SetlistPlayerScreen({super.key, required this.setlistId, this.initialIndex = 0});

  final String setlistId;
  final int initialIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(setlistProvider(setlistId)).when(
          skipLoadingOnReload: true,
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
              : Player(
                  items: s.items,
                  initialIndex: initialIndex.clamp(0, s.items.length - 1),
                ),
        );
  }
}

/// Modo escenario de una sola alabanza (desde su pantalla).
class SongStageScreen extends ConsumerWidget {
  const SongStageScreen({super.key, required this.songId});

  final String songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(songProvider(songId)).when(
          skipLoadingOnReload: true,
          loading: () => Scaffold(
            appBar: AppBar(),
            body: const Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Scaffold(
            appBar: AppBar(),
            body: SafeArea(child: MessageView(icon: Icons.cloud_off, text: errorMessage(e))),
          ),
          data: (song) => Player(
            items: [
              SetlistItem(
                song: SetlistSongRef(
                  id: song.id,
                  title: song.title,
                  author: song.author,
                  originalKey: song.originalKey,
                ),
              ),
            ],
            forceStage: true,
          ),
        );
  }
}

/// Reproductor: pantalla siempre encendida, deslizar entre alabanzas y, en modo escenario,
/// letra grande con auto-scroll de velocidad ajustable.
class Player extends ConsumerStatefulWidget {
  const Player({super.key, required this.items, this.initialIndex = 0, this.forceStage = false});

  final List<SetlistItem> items;
  final int initialIndex;

  /// Siempre en modo escenario (una sola alabanza).
  final bool forceStage;

  @override
  ConsumerState<Player> createState() => _PlayerState();
}

class _PlayerState extends ConsumerState<Player> {
  late final _pages = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;
  late final ScreenAwake _awake = ref.read(screenAwakeProvider);

  @override
  void initState() {
    super.initState();
    _awake.keepOn(true);
  }

  @override
  void dispose() {
    _awake.keepOn(false);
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
    final items = widget.items;
    final item = items[_index];
    final stage = widget.forceStage || ref.watch(stageSettingsProvider.select((s) => s.enabled));
    return Scaffold(
      appBar: AppBar(
        title: Text(
          items.length == 1 ? item.song.title : '${_index + 1}/${items.length} · ${item.song.title}',
          key: const Key('player_title'),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (!widget.forceStage)
            IconButton(
              key: const Key('stage_toggle'),
              tooltip: stage ? 'Salir del modo escenario' : 'Modo escenario',
              isSelected: stage,
              icon: const Icon(Icons.slideshow_outlined),
              selectedIcon: const Icon(Icons.slideshow),
              onPressed: () => ref.read(stageSettingsProvider.notifier).toggle(),
            ),
          if (items.length > 1) ...[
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
        ],
      ),
      body: PageView.builder(
        controller: _pages,
        itemCount: items.length,
        onPageChanged: (i) => setState(() => _index = i),
        itemBuilder: (context, i) => _PlayerPage(item: items[i], stage: stage),
      ),
    );
  }
}

class _PlayerPage extends ConsumerWidget {
  const _PlayerPage({required this.item, required this.stage});

  final SetlistItem item;
  final bool stage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (item.song.deleted) {
      return const MessageView(
        icon: Icons.delete_outline,
        text: 'Esta alabanza fue quitada de la biblioteca.',
      );
    }
    return ref.watch(songProvider(item.song.id)).when(
          skipLoadingOnReload: true,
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
              Expanded(
                child: stage
                    ? _StageSheet(song: song, assignedKey: item.keyOverride)
                    : SongSheetView(song: song, assignedKey: item.keyOverride),
              ),
            ],
          ),
        );
  }
}

/// Letra grande con auto-scroll y una barra de controles al alcance del pulgar.
class _StageSheet extends ConsumerStatefulWidget {
  const _StageSheet({required this.song, this.assignedKey});

  final Song song;
  final String? assignedKey;

  @override
  ConsumerState<_StageSheet> createState() => _StageSheetState();
}

class _StageSheetState extends ConsumerState<_StageSheet> with SingleTickerProviderStateMixin {
  final _scroll = ScrollController();
  late final Ticker _ticker = createTicker(_tick);
  Duration? _last;
  double _carry = 0;
  bool _playing = false;

  @override
  void dispose() {
    _ticker.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _tick(Duration elapsed) {
    final dt = _last == null ? 0.0 : (elapsed - _last!).inMicroseconds / 1e6;
    _last = elapsed;
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    if (position.pixels >= position.maxScrollExtent) {
      _setPlaying(false);
      return;
    }
    // Acumula fracciones de píxel para que las velocidades bajas también avancen.
    _carry += ref.read(stageSettingsProvider).pixelsPerSecond * dt;
    if (_carry >= 1) {
      _scroll.jumpTo((position.pixels + _carry).clamp(0, position.maxScrollExtent));
      _carry = 0;
    }
  }

  void _setPlaying(bool playing) {
    if (playing == _playing) return;
    setState(() => _playing = playing);
    if (playing) {
      _last = null;
      _ticker.start();
    } else {
      _ticker.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(stageSettingsProvider);
    final stage = ref.read(stageSettingsProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    return Stack(
      children: [
        // Tocar la letra pausa el auto-scroll.
        NotificationListener<UserScrollNotification>(
          onNotification: (_) {
            if (_playing) _setPlaying(false);
            return false;
          },
          child: SongSheetView(
            song: widget.song,
            assignedKey: widget.assignedKey,
            stage: true,
            controller: _scroll,
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Material(
            color: scheme.surfaceContainerHigh.withValues(alpha: 0.95),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton.filled(
                          key: const Key('stage_play'),
                          tooltip: _playing ? 'Pausar desplazamiento' : 'Desplazar sola',
                          iconSize: 30,
                          icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
                          onPressed: () => _setPlaying(!_playing),
                        ),
                        IconButton(
                          key: const Key('stage_slower'),
                          tooltip: 'Más lento',
                          icon: const Icon(Icons.remove),
                          onPressed: settings.speed <= 1 ? null : () => stage.changeSpeed(-1),
                        ),
                        Semantics(
                          label: 'Velocidad ${settings.speed} de $kStageMaxSpeed',
                          excludeSemantics: true,
                          child: Text(
                            'Vel. ${settings.speed}',
                            key: const Key('stage_speed'),
                          ),
                        ),
                        IconButton(
                          key: const Key('stage_faster'),
                          tooltip: 'Más rápido',
                          icon: const Icon(Icons.add),
                          onPressed: settings.speed >= kStageMaxSpeed
                              ? null
                              : () => stage.changeSpeed(1),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          key: const Key('stage_text_smaller'),
                          tooltip: 'Letra más pequeña',
                          icon: const Icon(Icons.text_decrease),
                          onPressed: settings.fontSize <= kStageMinFont
                              ? null
                              : () => stage.changeFontSize(-4),
                        ),
                        IconButton(
                          key: const Key('stage_text_bigger'),
                          tooltip: 'Letra más grande',
                          icon: const Icon(Icons.text_increase),
                          onPressed: settings.fontSize >= kStageMaxFont
                              ? null
                              : () => stage.changeFontSize(4),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
