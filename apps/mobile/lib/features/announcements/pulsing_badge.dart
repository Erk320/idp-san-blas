import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../comments/comments_providers.dart';
import 'announcements_providers.dart';

/// Ícono de Comunicados: con no leídos muestra el número y "brilla" con un pulso suave.
class AnnouncementsNavIcon extends ConsumerWidget {
  const AnnouncementsNavIcon({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(unreadCountProvider).valueOrNull ?? 0;
    return UnreadIcon(
      count: count,
      icon: Icon(selected ? Icons.campaign : Icons.campaign_outlined),
      label: count == 1 ? '1 comunicado sin leer' : '$count comunicados sin leer',
      badgeKey: const Key('unread_badge'),
    );
  }
}

/// Pestaña Setlists: total de mensajes sin leer en los chats de setlists.
class SetlistsNavIcon extends ConsumerWidget {
  const SetlistsNavIcon({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final counts = ref.watch(setlistChatUnreadProvider).valueOrNull ?? const {};
    final total = counts.values.fold(0, (a, b) => a + b);
    return UnreadIcon(
      count: total,
      icon: Icon(selected ? Icons.queue_music : Icons.queue_music_outlined),
      label: unreadMessagesLabel(total),
      badgeKey: const Key('setlists_unread_badge'),
    );
  }
}

/// Ícono de chat de un setlist con sus mensajes sin leer.
class SetlistChatIcon extends ConsumerWidget {
  const SetlistChatIcon({super.key, required this.setlistId});

  final String setlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(
      setlistChatUnreadProvider.select((u) => u.valueOrNull?[setlistId] ?? 0),
    );
    return UnreadIcon(
      count: count,
      icon: const Icon(Icons.forum_outlined),
      label: unreadMessagesLabel(count),
      badgeKey: Key('chat_unread_$setlistId'),
    );
  }
}

String unreadMessagesLabel(int n) => n == 1 ? '1 mensaje sin leer' : '$n mensajes sin leer';

/// Ícono con número de no leídos y pulso suave (Comunicados, chats de setlists).
class UnreadIcon extends ConsumerWidget {
  const UnreadIcon({
    super.key,
    required this.count,
    required this.icon,
    required this.label,
    this.badgeKey,
  });

  final int count;
  final Widget icon;

  /// Texto para lectores de pantalla cuando hay no leídos.
  final String label;
  final Key? badgeKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (count == 0) return icon;
    final animate =
        ref.watch(pulseAnimationsProvider) && !MediaQuery.of(context).disableAnimations;
    return Semantics(
      label: label,
      child: Badge(
        key: badgeKey,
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
