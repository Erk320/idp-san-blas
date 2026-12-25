import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/sync/team_data_controller.dart';
import '../../core/widgets/idp_logo.dart';
import '../auth/auth_controller.dart';
import '../comments/team_chat_button.dart';
import '../songs/data/song.dart';
import '../songs/songs_providers.dart';
import 'next_service_card.dart';
import 'update_banner.dart';

/// Inicio: buscador y lista de todas las alabanzas, con filtros por etiqueta y tono.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.selectedId});

  /// En tabletas: la alabanza abierta en el panel de detalle.
  final String? selectedId;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final _search = TextEditingController(text: ref.read(songQueryProvider).q);
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() {}); // muestra u oculta el botón de borrar
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      ref.read(songQueryProvider.notifier).setText(value);
    });
  }

  void _clearAll() {
    _debounce?.cancel();
    _search.clear();
    ref.read(songQueryProvider.notifier).clear();
    setState(() {});
  }

  Future<void> _refresh() => syncTeamData(ref);

  @override
  Widget build(BuildContext context) {
    final isAdmin = ref.watch(currentUserProvider)?.isAdmin ?? false;
    final query = ref.watch(songQueryProvider);
    final facets = ref.watch(songFacetsProvider);
    final results = ref.watch(songResultsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            IdpLogo(size: 44),
            SizedBox(width: 12),
            Flexible(child: Text('idp San Blas', overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const TeamChatButton(),
          if (isAdmin) ...[
            const SizedBox(height: 12),
            FloatingActionButton(
              key: const Key('add_song'),
              // En tableta la lista vive junto a otras pantallas: sin animación compartida.
              heroTag: null,
              tooltip: 'Agregar alabanza',
              onPressed: () => context.go('/inicio/nueva'),
              child: const Icon(Icons.add),
            ),
          ],
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const UpdateBanner(),
            const NextServiceCard(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: TextField(
                key: const Key('song_search'),
                controller: _search,
                onChanged: _onSearchChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Buscar por título, autor o letra',
                  prefixIcon: const Icon(Icons.search),
                  border: const OutlineInputBorder(),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Borrar búsqueda',
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _search.clear();
                            _onSearchChanged('');
                          },
                        ),
                ),
              ),
            ),
            if (facets.tags.isNotEmpty || facets.keys.isNotEmpty)
              SizedBox(
                height: 56,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  children: [
                    for (final tag in facets.tags)
                      _FilterChip(
                        label: tag,
                        selected: query.tag == tag,
                        onTap: () => ref.read(songQueryProvider.notifier).toggleTag(tag),
                      ),
                    for (final key in facets.keys)
                      _FilterChip(
                        label: 'Tono $key',
                        selected: query.key == key,
                        onTap: () => ref.read(songQueryProvider.notifier).toggleKey(key),
                      ),
                  ],
                ),
              ),
            SizedBox(
              height: 4,
              child: results.isLoading && results.hasValue ? const LinearProgressIndicator() : null,
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: results.when(
                  skipLoadingOnReload: true,
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (error, _) => _Message(
                    icon: Icons.cloud_off,
                    text: errorMessage(error),
                    action: ('Reintentar', _refresh),
                  ),
                  data: (songs) {
                    if (songs.isEmpty && query.isEmpty) {
                      return _Message(
                        icon: Icons.library_music_outlined,
                        text: isAdmin
                            ? 'Aún no hay alabanzas. Agrega la primera con el botón +.'
                            : 'Aún no hay alabanzas en la biblioteca.',
                      );
                    }
                    if (songs.isEmpty) {
                      return _Message(
                        icon: Icons.search_off,
                        text: 'No se encontraron alabanzas.',
                        action: ('Quitar filtros', _clearAll),
                      );
                    }
                    return ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      // Espacio para los botones flotantes (chat y, para admin, agregar).
                      padding: EdgeInsets.only(bottom: isAdmin ? 160 : 88),
                      itemCount: songs.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) =>
                          _SongTile(songs[i], selected: songs[i].id == widget.selectedId),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SongTile extends StatelessWidget {
  const _SongTile(this.song, {this.selected = false});

  final SongSummary song;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final details = [
      if (song.author != null && song.author!.isNotEmpty) song.author!,
      ...song.tags,
    ].join(' · ');
    return ListTile(
      minVerticalPadding: 12,
      selected: selected,
      title: Text(song.title),
      subtitle:
          details.isEmpty ? null : Text(details, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Container(
        constraints: const BoxConstraints(minWidth: 48),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: scheme.secondaryContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          song.originalKey,
          textAlign: TextAlign.center,
          semanticsLabel: 'Tono ${song.originalKey}',
          style: TextStyle(color: scheme.onSecondaryContainer, fontWeight: FontWeight.bold),
        ),
      ),
      onTap: () => context.go('/inicio/alabanza/${song.id}'),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: FilterChip(label: Text(label), selected: selected, onSelected: (_) => onTap()),
    );
  }
}

/// Mensaje centrado que se puede arrastrar para recargar.
class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final (String, VoidCallback)? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 56, color: theme.colorScheme.primary),
                  const SizedBox(height: 12),
                  Text(text, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
                  if (action case (final label, final onPressed)) ...[
                    const SizedBox(height: 12),
                    OutlinedButton(onPressed: onPressed, child: Text(label)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
