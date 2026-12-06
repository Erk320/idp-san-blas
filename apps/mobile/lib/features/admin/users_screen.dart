import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/avatars.dart';
import '../../core/network/api_exception.dart';
import '../../core/widgets/form_dialog.dart';
import '../auth/auth_controller.dart';
import 'admin_providers.dart';
import 'data/admin_models.dart';

class UsersScreen extends ConsumerWidget {
  const UsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final users = ref.watch(adminUsersProvider);
    final meId = ref.watch(currentUserProvider.select((u) => u?.id));
    return Scaffold(
      appBar: AppBar(title: const Text('Usuarios')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: users.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => _ErrorView(
                message: e is ApiException ? e.message : 'No se pudo cargar.',
                onRetry: () => ref.invalidate(adminUsersProvider),
              ),
              data: (list) {
                final pending = list.where((u) => u.isPending).toList();
                final team = list.where((u) => !u.isPending).toList();
                return RefreshIndicator(
                  onRefresh: () => ref.read(adminUsersProvider.notifier).refresh(),
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: 24),
                    children: [
                      if (pending.isNotEmpty) ...[
                        const _Header('Esperan aprobación'),
                        for (final u in pending) _PendingTile(user: u),
                      ],
                      const _Header('Equipo'),
                      for (final u in team) _MemberTile(user: u, isMe: u.id == meId),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(
          text,
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(color: Theme.of(context).colorScheme.primary),
        ),
      );
}

/// Ejecuta una acción de administración y avisa del resultado o del error.
Future<void> _act(BuildContext context, Future<void> Function() action, String done) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(done)));
  } on ApiException catch (e) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(e.message)));
  }
}

class _PendingTile extends ConsumerWidget {
  const _PendingTile({required this.user});
  final ManagedUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final users = ref.read(adminUsersProvider.notifier);
    return Card(
      key: Key('pending_${user.username}'),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 4, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: AvatarView(avatarKey: user.avatarKey, size: 40),
              title: Text(user.displayName),
              subtitle: Text('@${user.username}'),
            ),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              children: [
                TextButton(
                  key: Key('reject_${user.username}'),
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: () async {
                    final ok = await confirmDialog(
                      context,
                      title: 'Rechazar cuenta',
                      message: 'Se eliminará la cuenta de ${user.displayName}. '
                          'Podrá registrarse de nuevo.',
                      confirmLabel: 'Rechazar',
                    );
                    if (ok && context.mounted) {
                      await _act(context, () => users.delete(user), 'Cuenta rechazada.');
                    }
                  },
                  child: const Text('Rechazar'),
                ),
                FilledButton.icon(
                  key: Key('approve_${user.username}'),
                  style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                  icon: const Icon(Icons.check),
                  label: const Text('Aprobar'),
                  onPressed: () => _act(
                    context,
                    () => users.approve(user),
                    '${user.displayName} ya puede entrar.',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

enum _Action { disable, enable, removeAdmin, delete }

class _MemberTile extends ConsumerWidget {
  const _MemberTile({required this.user, required this.isMe});
  final ManagedUser user;
  final bool isMe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return ListTile(
      key: Key('user_${user.username}'),
      minVerticalPadding: 8,
      leading: Opacity(
        opacity: user.isDisabled ? 0.4 : 1,
        child: AvatarView(avatarKey: user.avatarKey, size: 40),
      ),
      title: Text(isMe ? '${user.displayName} (tú)' : user.displayName),
      subtitle: Wrap(
        spacing: 6,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('@${user.username}'),
          if (user.isAdmin) _Tag('Admin', theme.colorScheme.primary),
          if (user.isDisabled) _Tag('Deshabilitado', theme.colorScheme.error),
        ],
      ),
      trailing: isMe
          ? null
          : PopupMenuButton<_Action>(
              key: Key('user_menu_${user.username}'),
              tooltip: 'Acciones',
              onSelected: (a) => _onAction(context, ref, a),
              itemBuilder: (_) => [
                if (user.isDisabled)
                  const PopupMenuItem(value: _Action.enable, child: Text('Habilitar'))
                else
                  const PopupMenuItem(value: _Action.disable, child: Text('Deshabilitar')),
                if (user.isAdmin)
                  const PopupMenuItem(value: _Action.removeAdmin, child: Text('Quitar admin')),
                const PopupMenuItem(value: _Action.delete, child: Text('Eliminar')),
              ],
            ),
    );
  }

  Future<void> _onAction(BuildContext context, WidgetRef ref, _Action action) async {
    final users = ref.read(adminUsersProvider.notifier);
    final name = user.displayName;
    switch (action) {
      case _Action.enable:
        await _act(context, () => users.enable(user), '$name puede volver a entrar.');
      case _Action.disable:
        final ok = await confirmDialog(
          context,
          title: 'Deshabilitar cuenta',
          message: '$name perderá la sesión de inmediato y no podrá entrar.',
          confirmLabel: 'Deshabilitar',
        );
        if (ok && context.mounted) {
          await _act(context, () => users.disable(user), 'Cuenta deshabilitada.');
        }
      case _Action.removeAdmin:
        final ok = await confirmDialog(
          context,
          title: 'Quitar admin',
          message: '$name seguirá en el equipo, sin permisos de administrador.',
          confirmLabel: 'Quitar',
        );
        if (ok && context.mounted) {
          await _act(context, () => users.removeAdmin(user), '$name ya no es administrador.');
        }
      case _Action.delete:
        final ok = await confirmDialog(
          context,
          title: 'Eliminar cuenta',
          message: 'Se eliminará la cuenta de $name. Sus comentarios quedarán como '
              '"Usuario eliminado". No se puede deshacer.',
          confirmLabel: 'Eliminar',
        );
        if (ok && context.mounted) {
          await _act(context, () => users.delete(user), 'Cuenta eliminada.');
        }
    }
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, this.color);
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(
          border: Border.all(color: color),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(text, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color)),
      );
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: onRetry,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
}

/// Reutilizado por papelera y auditoría.
class AdminErrorView extends _ErrorView {
  const AdminErrorView({required super.message, required super.onRetry});
}
