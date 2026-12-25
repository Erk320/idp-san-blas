import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/avatars.dart';
import '../../core/network/api_exception.dart';
import '../../core/settings/theme_mode.dart';
import '../../core/update/app_update.dart';
import '../../core/validators.dart';
import '../../core/widgets/form_dialog.dart';
import '../../core/widgets/form_layout.dart';
import '../admin/admin_panel_screen.dart';
import '../auth/auth_controller.dart';
import '../auth/data/app_user.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    if (user == null) return const SizedBox.shrink();
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            // Lista corta: columna desplazable (no perezosa) para que todo exista al hacer scroll.
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(user: user),
                const SizedBox(height: 16),
                _Section(
                  title: 'Cuenta',
                  children: [
                    ListTile(
                      key: const Key('profile_name'),
                      leading: const Icon(Icons.badge_outlined),
                      title: const Text('Nombre'),
                      subtitle: Text(user.displayName),
                      trailing: const Icon(Icons.edit_outlined),
                      onTap: () => _editName(context, ref, user),
                    ),
                    ListTile(
                      key: const Key('profile_username'),
                      leading: const Icon(Icons.alternate_email),
                      title: const Text('ID'),
                      subtitle: Text(user.username),
                      trailing: const Icon(Icons.edit_outlined),
                      onTap: () => _editUsername(context, ref, user),
                    ),
                    ListTile(
                      key: const Key('profile_password'),
                      leading: const Icon(Icons.lock_outline),
                      title: const Text('Contraseña'),
                      subtitle: const Text('Cambiar contraseña'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _changePassword(context, ref),
                    ),
                  ],
                ),
                _Section(
                  title: 'Apariencia',
                  children: [
                    ListTile(
                      key: const Key('profile_theme'),
                      leading: const Icon(Icons.dark_mode_outlined),
                      title: const Text('Tema'),
                      subtitle: Text(themeModeLabel(themeMode)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _pickTheme(context, ref, themeMode),
                    ),
                  ],
                ),
                _Section(
                  title: 'Administración',
                  children: [
                    if (user.isAdmin) ...[
                      const AdminPanelTile(),
                      ListTile(
                        key: const Key('profile_master_password'),
                        leading: const Icon(Icons.key_outlined),
                        title: const Text('Cambiar Master Password'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.go('/master-password'),
                      ),
                    ] else
                      ListTile(
                        key: const Key('profile_elevate'),
                        leading: const Icon(Icons.admin_panel_settings_outlined),
                        title: const Text('Convertirme en administrador'),
                        subtitle: const Text('Requiere la Master Password'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => elevateWithMasterPassword(context, ref),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('profile_logout'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  icon: const Icon(Icons.logout),
                  label: const Text('Cerrar sesión'),
                  onPressed: () => _logout(context, ref),
                ),
                const SizedBox(height: 24),
                Text(
                  'by Ker320',
                  key: const Key('profile_credits'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall!.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                        letterSpacing: 0.5,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  _versionLabel(ref.watch(appVersionProvider)),
                  key: const Key('profile_version'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall!.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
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

  /// Las compilaciones de prueba (sin `APP_VERSION`) no tienen número de versión.
  static String _versionLabel(String version) =>
      parseVersion(version) == null ? 'Versión de prueba' : 'Versión $version';

  AuthController _auth(WidgetRef ref) => ref.read(authControllerProvider.notifier);

  void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _editName(BuildContext context, WidgetRef ref, AppUser user) async {
    final ok = await showFormDialog(
      context,
      title: 'Cambiar nombre',
      fieldCount: 1,
      initialValues: [user.displayName],
      fields: (c) => [
        TextFormField(
          controller: c[0],
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          validator: validateDisplayName,
          decoration: const InputDecoration(labelText: 'Nombre', border: OutlineInputBorder()),
        ),
      ],
      onSubmit: (v) => _auth(ref).updateProfile(displayName: v[0].trim()),
    );
    if (ok && context.mounted) _snack(context, 'Nombre actualizado.');
  }

  Future<void> _editUsername(BuildContext context, WidgetRef ref, AppUser user) async {
    final ok = await showFormDialog(
      context,
      title: 'Cambiar ID',
      fieldCount: 1,
      initialValues: [user.username],
      fields: (c) => [
        const Text('Usarás el nuevo ID para iniciar sesión.'),
        TextFormField(
          controller: c[0],
          autofocus: true,
          autocorrect: false,
          enableSuggestions: false,
          validator: validateUsername,
          decoration: const InputDecoration(labelText: 'ID', border: OutlineInputBorder()),
        ),
      ],
      onSubmit: (v) => _auth(ref).updateProfile(username: normalizeUsername(v[0])),
    );
    if (ok && context.mounted) _snack(context, 'ID actualizado.');
  }

  Future<void> _changePassword(BuildContext context, WidgetRef ref) async {
    final ok = await showFormDialog(
      context,
      title: 'Cambiar contraseña',
      fieldCount: 3,
      fields: (c) => [
        PasswordField(
          controller: c[0],
          label: 'Contraseña actual',
          validator: (v) => validateRequired(v, 'Escribe tu contraseña actual.'),
        ),
        PasswordField(
          controller: c[1],
          label: 'Nueva contraseña',
          autofillHints: const [AutofillHints.newPassword],
          validator: validateNewPassword,
        ),
        PasswordField(
          controller: c[2],
          label: 'Repite la nueva contraseña',
          autofillHints: const [AutofillHints.newPassword],
          textInputAction: TextInputAction.done,
          validator: validateMatches(() => c[1].text),
        ),
        const Text('Se cerrará la sesión en tus otros dispositivos.'),
      ],
      onSubmit: (v) => _auth(ref).changePassword(v[0], v[1]),
    );
    if (ok && context.mounted) _snack(context, 'Contraseña actualizada.');
  }

  Future<void> _pickTheme(BuildContext context, WidgetRef ref, ThemeMode current) async {
    final picked = await showDialog<ThemeMode>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Tema'),
        children: [
          for (final mode in [ThemeMode.dark, ThemeMode.light, ThemeMode.system])
            ListTile(
              title: Text(themeModeLabel(mode)),
              trailing: mode == current ? const Icon(Icons.check) : null,
              selected: mode == current,
              onTap: () => Navigator.of(context).pop(mode),
            ),
        ],
      ),
    );
    if (picked != null) await ref.read(themeModeProvider.notifier).set(picked);
  }

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final ok = await confirmDialog(
      context,
      title: 'Cerrar sesión',
      message: 'Se cerrará la sesión en todos tus dispositivos.',
      confirmLabel: 'Cerrar sesión',
    );
    if (ok) await _auth(ref).logout();
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Semantics(
          button: true,
          label: 'Cambiar avatar',
          child: InkWell(
            key: const Key('profile_avatar'),
            customBorder: const CircleBorder(),
            onTap: () => _pickAvatar(context, ref),
            child: Stack(
              children: [
                AvatarView(avatarKey: user.avatarKey, size: 96),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: theme.colorScheme.primary,
                    child: Icon(Icons.edit, size: 18, color: theme.colorScheme.onPrimary),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          user.displayName,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
        Text('@${user.username}', style: theme.textTheme.bodyLarge),
        if (user.isAdmin) ...[
          const SizedBox(height: 8),
          const Chip(
            avatar: Icon(Icons.verified_user, size: 18),
            label: Text('Administrador'),
          ),
        ],
      ],
    );
  }

  Future<void> _pickAvatar(BuildContext context, WidgetRef ref) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Elige tu avatar', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 16),
              AvatarPicker(
                selected: user.avatarKey,
                onChanged: (key) => Navigator.of(context).pop(key),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked == null || picked == user.avatarKey) return;
    try {
      await ref.read(authControllerProvider.notifier).updateProfile(avatarKey: picked);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessage(e))));
      }
    }
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary),
            ),
          ),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}

/// Diálogo "Convertirme en administrador" (Perfil y pantalla de cuenta pendiente).
/// Una cuenta pendiente queda además aprobada.
Future<void> elevateWithMasterPassword(BuildContext context, WidgetRef ref) async {
  var mustChange = false;
  final ok = await showFormDialog(
    context,
    title: 'Convertirme en administrador',
    submitLabel: 'Confirmar',
    fieldCount: 1,
    fields: (c) => [
      const Text('Escribe la Master Password que te compartió un administrador.'),
      PasswordField(
        key: const Key('elevate_master'),
        controller: c[0],
        label: 'Master Password',
        textInputAction: TextInputAction.done,
        autofillHints: const [],
        validator: (v) => validateRequired(v, 'Escribe la Master Password.'),
      ),
    ],
    onSubmit: (v) async =>
        mustChange = await ref.read(authControllerProvider.notifier).elevate(v[0]),
  );
  // Si hay que cambiar la Master Password, el router lleva a esa pantalla (que ya lo
  // explica); un aviso ahí taparía el botón Guardar.
  if (ok && !mustChange && context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Ahora eres administrador.')));
  }
}
