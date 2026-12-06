import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'admin_providers.dart';

/// Entrada al panel desde Perfil, con aviso de cuentas pendientes.
class AdminPanelTile extends ConsumerWidget {
  const AdminPanelTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingUsersCountProvider);
    return ListTile(
      key: const Key('profile_admin_panel'),
      leading: const Icon(Icons.admin_panel_settings_outlined),
      title: const Text('Panel de administración'),
      subtitle: Text(pending > 0 ? _pendingLabel(pending) : 'Usuarios, papelera y auditoría'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (pending > 0) Badge(label: Text('$pending')),
          const Icon(Icons.chevron_right),
        ],
      ),
      onTap: () => context.go('/perfil/admin'),
    );
  }
}

String _pendingLabel(int n) =>
    n == 1 ? '1 cuenta espera aprobación' : '$n cuentas esperan aprobación';

class AdminPanelScreen extends ConsumerWidget {
  const AdminPanelScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingUsersCountProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Administración')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                ListTile(
                  key: const Key('admin_users'),
                  leading: const Icon(Icons.group_outlined),
                  title: const Text('Usuarios'),
                  subtitle: Text(
                    pending > 0 ? _pendingLabel(pending) : 'Aprobar, deshabilitar o eliminar cuentas',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (pending > 0) Badge(label: Text('$pending')),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                  onTap: () => context.go('/perfil/admin/usuarios'),
                ),
                ListTile(
                  key: const Key('admin_trash'),
                  leading: const Icon(Icons.delete_outline),
                  title: const Text('Papelera'),
                  subtitle: const Text('Alabanzas quitadas de la biblioteca'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/perfil/admin/papelera'),
                ),
                ListTile(
                  key: const Key('admin_audit'),
                  leading: const Icon(Icons.history),
                  title: const Text('Auditoría'),
                  subtitle: const Text('Quién hizo qué y cuándo'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/perfil/admin/auditoria'),
                ),
                ListTile(
                  key: const Key('admin_master_password'),
                  leading: const Icon(Icons.key_outlined),
                  title: const Text('Cambiar Master Password'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/master-password'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
