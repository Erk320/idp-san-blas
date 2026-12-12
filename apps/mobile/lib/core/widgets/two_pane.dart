import 'package:flutter/material.dart';

/// Tabletas (lado corto > 600 dp): lista a la izquierda y detalle a la derecha.
/// Un teléfono en horizontal sigue con una sola columna.
bool useTwoPanes(BuildContext context) => MediaQuery.sizeOf(context).shortestSide > 600;

/// Lista fija junto al navegador del detalle. En pantallas angostas solo muestra [detail].
class TwoPaneLayout extends StatelessWidget {
  const TwoPaneLayout({super.key, required this.list, required this.detail});

  final Widget list;
  final Widget detail;

  @override
  Widget build(BuildContext context) {
    if (!useTwoPanes(context)) return detail;
    final width = MediaQuery.sizeOf(context).width;
    return Row(
      children: [
        SizedBox(
          key: const Key('list_pane'),
          width: (width * 0.4).clamp(300.0, 420.0),
          child: list,
        ),
        const VerticalDivider(width: 1),
        Expanded(child: detail),
      ],
    );
  }
}

/// Lo que se ve en el panel de detalle antes de elegir algo.
class PanePlaceholder extends StatelessWidget {
  const PanePlaceholder({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      key: const Key('pane_placeholder'),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 56, color: theme.colorScheme.primary),
                const SizedBox(height: 12),
                Text(text, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
