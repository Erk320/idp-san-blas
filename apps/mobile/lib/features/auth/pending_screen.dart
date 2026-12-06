import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/realtime/realtime_controller.dart';
import '../../core/widgets/idp_logo.dart';
import '../profile/profile_screen.dart';
import 'auth_controller.dart';

/// Cuenta recién creada: espera que un administrador la apruebe.
class PendingScreen extends ConsumerStatefulWidget {
  const PendingScreen({super.key});

  @override
  ConsumerState<PendingScreen> createState() => _PendingScreenState();
}

class _PendingScreenState extends ConsumerState<PendingScreen> {
  bool _checking = false;

  Future<void> _check() async {
    setState(() => _checking = true);
    await ref.read(authControllerProvider.notifier).revalidate();
    if (!mounted) return;
    setState(() => _checking = false);
    if (ref.read(currentUserProvider)?.isPending ?? false) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Tu cuenta todavía no fue aprobada.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    // Mantiene la conexión en vivo: al aprobarla, la API avisa y se entra sola.
    ref.watch(realtimeProvider);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: IdpLogo(size: 96)),
                  const SizedBox(height: 24),
                  Icon(Icons.hourglass_top, size: 40, color: theme.colorScheme.primary),
                  const SizedBox(height: 12),
                  Text(
                    'Tu cuenta espera la aprobación de un administrador',
                    key: const Key('pending_title'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Hola${user == null ? '' : ', ${user.displayName}'}. Cuando un administrador '
                    'apruebe tu cuenta, entrarás automáticamente.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 32),
                  FilledButton.icon(
                    key: const Key('pending_check'),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    icon: _checking
                        ? const SizedBox.square(
                            dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.refresh),
                    label: const Text('Revisar de nuevo'),
                    onPressed: _checking ? null : _check,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    key: const Key('pending_elevate'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    icon: const Icon(Icons.admin_panel_settings_outlined),
                    label: const Text('Soy administrador (Master Password)'),
                    onPressed: () => elevateWithMasterPassword(context, ref),
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    key: const Key('pending_logout'),
                    style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    icon: const Icon(Icons.logout),
                    label: const Text('Cerrar sesión'),
                    onPressed: () => ref.read(authControllerProvider.notifier).logout(),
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
