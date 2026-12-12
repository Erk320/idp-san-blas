import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../dates.dart';
import 'team_data_controller.dart';

/// Aviso sobre la barra inferior cuando no hay señal: se muestra lo guardado en el teléfono.
class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(syncStatusProvider);
    if (!status.offline) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final last = status.lastSync?.toLocal();
    final when = last == null
        ? ''
        : ' (actualizado ${formatDayShort(last)} ${two(last.hour)}:${two(last.minute)})';
    return Material(
      key: const Key('offline_banner'),
      color: scheme.secondaryContainer,
      child: Semantics(
        liveRegion: true,
        child: InkWell(
          onTap: () => syncTeamData(ref),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.cloud_off, size: 20, color: scheme.onSecondaryContainer),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Sin conexión: mostrando lo guardado$when',
                      style: TextStyle(color: scheme.onSecondaryContainer),
                    ),
                  ),
                  Text(
                    'Reintentar',
                    style: TextStyle(
                      color: scheme.onSecondaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
