import 'package:flutter/material.dart';

/// Mensaje centrado (vacío o error) que se puede arrastrar para recargar.
class MessageView extends StatelessWidget {
  const MessageView({super.key, required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final (String, VoidCallback)? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 56, color: theme.colorScheme.primary),
                  const SizedBox(height: 12),
                  Text(text, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
                  if (action case (final label, final onPressed)) ...[
                    const SizedBox(height: 12),
                    OutlinedButton(onPressed: onPressed, child: Text(label)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
