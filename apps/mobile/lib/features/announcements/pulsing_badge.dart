import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'announcements_providers.dart';

/// Ícono de Comunicados: con no leídos muestra el número y "brilla" con un pulso suave.
class AnnouncementsNavIcon extends ConsumerWidget {
  const AnnouncementsNavIcon({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(unreadCountProvider).valueOrNull ?? 0;
    final icon = Icon(selected ? Icons.campaign : Icons.campaign_outlined);
    if (count == 0) return icon;
    final animate =
        ref.watch(pulseAnimationsProvider) && !MediaQuery.of(context).disableAnimations;
    return Semantics(
      label: count == 1 ? '1 comunicado sin leer' : '$count comunicados sin leer',
      child: Badge(
        key: const Key('unread_badge'),
        label: Text(count > 99 ? '99+' : '$count'),
        child: animate ? _Pulse(child: icon) : _Glow(t: 1, child: icon),
      ),
    );
  }
}

class _Pulse extends StatefulWidget {
  const _Pulse({required this.child});

  final Widget child;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _controller,
        builder: (context, child) =>
            _Glow(t: Curves.easeInOut.transform(_controller.value), child: child!),
        child: widget.child,
      );
}

/// Halo del color primario alrededor del ícono; [t] de 0 a 1.
class _Glow extends StatelessWidget {
  const _Glow({required this.t, required this.child});

  final double t;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return DecoratedBox(
      key: const Key('unread_glow'),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.25 + 0.45 * t),
            blurRadius: 6 + 10 * t,
            spreadRadius: 1 + 3 * t,
          ),
        ],
      ),
      child: Transform.scale(
        scale: 1 + 0.12 * t,
        child: IconTheme.merge(data: IconThemeData(color: primary), child: child),
      ),
    );
  }
}
