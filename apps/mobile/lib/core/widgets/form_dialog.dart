import 'package:flutter/material.dart';

import '../network/api_exception.dart';
import 'form_layout.dart';

/// Diálogo con formulario que ejecuta una acción asíncrona y muestra el error en línea.
/// Es dueño de sus [TextEditingController]: crea `fieldCount` y los entrega a [fields].
/// Devuelve true si la acción terminó bien.
Future<bool> showFormDialog(
  BuildContext context, {
  required String title,
  required int fieldCount,
  required List<Widget> Function(List<TextEditingController> controllers) fields,
  required Future<void> Function(List<String> values) onSubmit,
  String submitLabel = 'Guardar',
  List<String> initialValues = const [],
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => _FormDialog(
      title: title,
      fieldCount: fieldCount,
      fields: fields,
      onSubmit: onSubmit,
      submitLabel: submitLabel,
      initialValues: initialValues,
    ),
  );
  return ok ?? false;
}

class _FormDialog extends StatefulWidget {
  const _FormDialog({
    required this.title,
    required this.fieldCount,
    required this.fields,
    required this.onSubmit,
    required this.submitLabel,
    required this.initialValues,
  });

  final String title;
  final int fieldCount;
  final List<Widget> Function(List<TextEditingController> controllers) fields;
  final Future<void> Function(List<String> values) onSubmit;
  final String submitLabel;
  final List<String> initialValues;

  @override
  State<_FormDialog> createState() => _FormDialogState();
}

class _FormDialogState extends State<_FormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final List<TextEditingController> _controllers = List.generate(
    widget.fieldCount,
    (i) => TextEditingController(
      text: i < widget.initialValues.length ? widget.initialValues[i] : '',
    ),
  );
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.onSubmit(_controllers.map((c) => c.text).toList());
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, field) in widget.fields(_controllers).indexed) ...[
              if (i > 0) const SizedBox(height: 16),
              field,
            ],
            FormErrorText(_error),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const Key('form_dialog_submit'),
          onPressed: _loading ? null : _submit,
          child: _loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.submitLabel),
        ),
      ],
    );
  }
}

/// Confirmación simple; devuelve true si el usuario acepta.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return ok ?? false;
}
