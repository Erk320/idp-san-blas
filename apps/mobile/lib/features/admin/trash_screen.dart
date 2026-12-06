import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../core/network/api_exception.dart';
import 'admin_providers.dart';
import 'data/admin_models.dart';
import 'users_screen.dart';

class TrashScreen extends ConsumerWidget {
  const TrashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trash = ref.watch(trashProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Papelera')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: trash.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => AdminErrorView(
                message: e is ApiException ? e.message : 'No se pudo cargar.',
                onRetry: () => ref.invalidate(trashProvider),
              ),
              data: (songs) => songs.isEmpty
                  ? const Center(
                      key: Key('trash_empty'),
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('La papelera está vacía.', textAlign: TextAlign.center),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () => ref.refresh(trashProvider.future),
                      child: ListView.builder(
                        padding: const EdgeInsets.only(bottom: 24),
                        itemCount: songs.length,
                        itemBuilder: (context, i) {
                          final s = songs[i];
                          return ListTile(
                            key: Key('trash_${s.id}'),
                            minVerticalPadding: 8,
                            leading: const Icon(Icons.music_note_outlined),
                            title: Text(s.title),
                            subtitle: Text([
                              if (s.author != null && s.author!.isNotEmpty) s.author!,
                              'Tono ${s.originalKey}',
                              'quitada el ${formatDayShort(s.deletedAt)}',
                            ].join(' · ')),
                            trailing: TextButton(
                              key: Key('restore_${s.id}'),
                              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                              onPressed: () => _restore(context, ref, s),
                              child: const Text('Restaurar'),
                            ),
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

  Future<void> _restore(BuildContext context, WidgetRef ref, TrashedSong song) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await restoreSong(ref, song);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('"${song.title}" volvió a la biblioteca.')));
    } on ApiException catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}
