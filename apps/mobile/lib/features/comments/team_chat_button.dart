import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../announcements/pulsing_badge.dart';
import 'comments_providers.dart';
import 'comments_screen.dart';
import 'data/comment.dart';

const teamChatTitle = 'Chat del equipo';

/// Botón flotante de Inicio: abre el chat general del equipo, con aviso de no leídos.
class TeamChatButton extends ConsumerWidget {
  const TeamChatButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(teamChatUnreadProvider);
    final scheme = Theme.of(context).colorScheme;
    return FloatingActionButton(
      key: const Key('team_chat'),
      // Hay más de un botón flotante en Inicio: sin animación compartida.
      heroTag: null,
      tooltip: teamChatTitle,
      backgroundColor: scheme.secondaryContainer,
      foregroundColor: scheme.onSecondaryContainer,
      onPressed: () => context.push(chatLocation(const CommentTarget.team(), teamChatTitle)),
      child: UnreadIcon(
        count: count,
        icon: const Icon(Icons.forum_outlined),
        label: unreadMessagesLabel(count),
        badgeKey: const Key('team_chat_unread'),
      ),
    );
  }
}
