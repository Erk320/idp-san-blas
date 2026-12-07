import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/validators.dart';
import '../../core/widgets/form_layout.dart';
import 'auth_controller.dart';

enum _Mode { request, code }

/// "¿Olvidaste tu contraseña?": pedir ayuda a un admin o usar el código que entregó.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  var _mode = _Mode.request;
  bool _loading = false;
  bool _requested = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_username, _code, _password, _confirm]) {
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
    final username = normalizeUsername(_username.text);
    try {
      if (_mode == _Mode.request) {
        await ref.read(authRepositoryProvider).requestPasswordReset(username);
        if (mounted) setState(() => _requested = true);
      } else {
        await ref
            .read(authControllerProvider.notifier)
            .confirmPasswordReset(username, _code.text, _password.text);
      }
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _setMode(_Mode mode) => setState(() {
        _mode = mode;
        _error = null;
        _requested = false;
      });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return FormLayout(
      appBar: AppBar(
        title: const Text('Recuperar contraseña'),
        leading: BackButton(onPressed: () => context.go('/login')),
      ),
      children: [
        SegmentedButton<_Mode>(
          key: const Key('forgot_mode'),
          style: SegmentedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          segments: const [
            ButtonSegment(
              value: _Mode.request,
              label: Text('Pedir ayuda'),
              icon: Icon(Icons.support_agent),
            ),
            ButtonSegment(
              value: _Mode.code,
              label: Text('Tengo un código'),
              icon: Icon(Icons.pin_outlined),
            ),
          ],
          selected: {_mode},
          onSelectionChanged: _loading ? null : (s) => _setMode(s.first),
        ),
        const SizedBox(height: 16),
        Text(
          _mode == _Mode.request
              ? 'Escribe tu ID. Un administrador verá tu pedido y te dará un código '
                  'para elegir una contraseña nueva.'
              : 'Escribe tu ID, el código que te dio un administrador y tu contraseña nueva.',
          style: muted,
        ),
        const SizedBox(height: 16),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('forgot_username'),
                controller: _username,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction:
                    _mode == _Mode.request ? TextInputAction.done : TextInputAction.next,
                onFieldSubmitted: _mode == _Mode.request ? (_) => _submit() : null,
                validator: (v) => validateRequired(v?.trim(), 'Escribe tu ID.'),
                decoration: const InputDecoration(
                  labelText: 'ID',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
              ),
              if (_mode == _Mode.code) ...[
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('forgot_code'),
                  controller: _code,
                  autocorrect: false,
                  enableSuggestions: false,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.next,
                  validator: (v) => validateRequired(v?.trim(), 'Escribe el código.'),
                  decoration: const InputDecoration(
                    labelText: 'Código',
                    hintText: 'ABC-123',
                    prefixIcon: Icon(Icons.pin_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                PasswordField(
                  key: const Key('forgot_password'),
                  controller: _password,
                  label: 'Contraseña nueva',
                  autofillHints: const [AutofillHints.newPassword],
                  validator: validateNewPassword,
                ),
                const SizedBox(height: 16),
                PasswordField(
                  key: const Key('forgot_confirm'),
                  controller: _confirm,
                  label: 'Repite la contraseña',
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  validator: validateMatches(() => _password.text),
                ),
              ],
            ],
          ),
        ),
        FormErrorText(_error),
        if (_requested)
          Container(
            key: const Key('forgot_requested'),
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Semantics(
              liveRegion: true,
              child: Text(
                'Listo. Si el ID existe, un administrador verá tu pedido. '
                'Cuando te dé el código, elige "Tengo un código".',
                style: TextStyle(color: theme.colorScheme.onSecondaryContainer),
              ),
            ),
          ),
        const SizedBox(height: 24),
        PrimaryButton(
          key: const Key('forgot_submit'),
          label: _mode == _Mode.request ? 'Pedir ayuda a un administrador' : 'Cambiar y entrar',
          loading: _loading,
          onPressed: _submit,
        ),
      ],
    );
  }
}

