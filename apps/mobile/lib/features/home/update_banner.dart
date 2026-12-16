import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/update/app_update.dart';
import '../../core/widgets/link_opener.dart';

/// Aviso de Inicio cuando hay una versión nueva en GitHub Releases.
/// "Descargar" abre el APK en el navegador; "Más tarde" lo oculta hasta el próximo arranque.
class UpdateBanner extends ConsumerWidget {
  const UpdateBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final release = ref.watch(availableUpdateProvider).valueOrNull;
    if (release == null || ref.watch(updateDismissedProvider)) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final onColor = scheme.onTertiaryContainer;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Card(
        key: const Key('update_banner'),
        margin: EdgeInsets.zero,
        color: scheme.tertiaryContainer,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.system_update, color: onColor),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hay una actualización',
                          style: TextStyle(color: onColor, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'La versión ${release.version} está lista para instalar.',
                          style: TextStyle(color: onColor),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    key: const Key('update_later'),
                    style: TextButton.styleFrom(
                      foregroundColor: onColor,
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () => ref.read(updateDismissedProvider.notifier).state = true,
                    child: const Text('Más tarde'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    key: const Key('update_download'),
                    style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                    icon: const Icon(Icons.download),
                    label: const Text('Descargar'),
                    onPressed: () => _download(context, ref, release),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _download(BuildContext context, WidgetRef ref, AppRelease release) async {
    final messenger = ScaffoldMessenger.of(context);
    final opened = await ref.read(linkOpenerProvider)(release.downloadUrl);
    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(content: Text('No se pudo abrir la descarga. Inténtalo de nuevo.')),
      );
    }
  }
}
