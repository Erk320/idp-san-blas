import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/avatars.dart';
import '../../core/network/api_exception.dart';
import '../../core/validators.dart';
import '../../core/widgets/form_layout.dart';
import 'auth_controller.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _displayName = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String _avatarKey = defaultAvatarKey;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_username, _displayName, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).register(
            username: normalizeUsername(_username.text),
            displayName: _displayName.text.trim(),
            password: _password.text,
            avatarKey: _avatarKey,
          );
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FormLayout(
      appBar: AppBar(
        title: const Text('Crear cuenta'),
        leading: BackButton(onPressed: () => context.go('/login')),
      ),
      children: [
        Center(child: AvatarView(avatarKey: _avatarKey, size: 88)),
        const SizedBox(height: 12),
        Text('Elige tu avatar', textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        AvatarPicker(
          selected: _avatarKey,
          onChanged: (key) => setState(() => _avatarKey = key),
        ),
        const SizedBox(height: 24),
        Form(
          key: _formKey,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('register_username'),
                  controller: _username,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newUsername],
                  validator: validateUsername,
                  decoration: const InputDecoration(
                    labelText: 'ID',
                    helperText: 'Con este ID inicias sesión. Ej.: juan.perez',
                    prefixIcon: Icon(Icons.alternate_email),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('register_display_name'),
                  controller: _displayName,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  validator: validateDisplayName,
                  decoration: const InputDecoration(
                    labelText: 'Nombre',
                    helperText: 'Así te verá el equipo.',
                    prefixIcon: Icon(Icons.badge_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                PasswordField(
                  key: const Key('register_password'),
                  controller: _password,
                  label: 'Contraseña',
                  autofillHints: const [AutofillHints.newPassword],
                  validator: validateNewPassword,
                ),
                const SizedBox(height: 16),
                PasswordField(
                  key: const Key('register_confirm'),
                  controller: _confirm,
                  label: 'Repite la contraseña',
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  validator: validateMatches(() => _password.text),
                ),
              ],
            ),
          ),
        ),
        FormErrorText(_error),
        const SizedBox(height: 24),
        PrimaryButton(label: 'Crear cuenta', loading: _loading, onPressed: _submit),
        const SizedBox(height: 12),
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: _loading ? null : () => context.go('/login'),
          child: const Text('Ya tengo cuenta'),
        ),
      ],
    );
  }
}
