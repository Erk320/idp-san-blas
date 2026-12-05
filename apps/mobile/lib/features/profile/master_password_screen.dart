import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/validators.dart';
import '../../core/widgets/form_layout.dart';
import '../auth/auth_controller.dart';

/// Definir una nueva Master Password. Si es obligatorio (primer admin), no se puede salir
/// de esta pantalla hasta cambiarla.
class MasterPasswordScreen extends ConsumerStatefulWidget {
  const MasterPasswordScreen({super.key});

  @override
  ConsumerState<MasterPasswordScreen> createState() => _MasterPasswordScreenState();
}

class _MasterPasswordScreenState extends ConsumerState<MasterPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? _validate(String? value) {
    final base = validateNewPassword(value);
    if (base != null) return base;
    if (value == 'Master Password') return 'No puede ser la Master Password inicial.';
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).changeMasterPassword(_password.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Master Password actualizada.')),
      );
      context.go('/perfil');
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final forced = ref.watch(currentUserProvider)?.mustChangeMasterPassword ?? false;
    final theme = Theme.of(context);
    return PopScope(
      canPop: !forced,
      child: FormLayout(
        appBar: AppBar(
          title: const Text('Master Password'),
          automaticallyImplyLeading: false,
          leading: forced ? null : BackButton(onPressed: () => context.go('/perfil')),
        ),
        children: [
          Icon(Icons.admin_panel_settings, size: 64, color: theme.colorScheme.primary),
          const SizedBox(height: 16),
          Text(
            forced ? 'Define una nueva Master Password' : 'Cambiar la Master Password',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            forced
                ? 'Ahora eres administrador. La Master Password inicial la conoce todo el '
                    'equipo, así que debes cambiarla antes de continuar.'
                : 'Con la Master Password otros miembros pueden volverse administradores. '
                    'Compártela solo con quien deba serlo.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PasswordField(
                  key: const Key('master_new'),
                  controller: _password,
                  label: 'Nueva Master Password',
                  autofillHints: const [AutofillHints.newPassword],
                  validator: _validate,
                ),
                const SizedBox(height: 16),
                PasswordField(
                  key: const Key('master_confirm'),
                  controller: _confirm,
                  label: 'Repite la Master Password',
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  validator: validateMatches(() => _password.text),
                ),
              ],
            ),
          ),
          FormErrorText(_error),
          const SizedBox(height: 24),
          PrimaryButton(label: 'Guardar', loading: _loading, onPressed: _submit),
        ],
      ),
    );
  }
}
