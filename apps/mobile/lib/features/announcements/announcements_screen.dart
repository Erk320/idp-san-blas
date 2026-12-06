import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/avatars.dart';
import '../../core/dates.dart';
import '../../core/network/api_exception.dart';
import '../auth/auth_controller.dart';
import '../comments/comment_thread.dart';
import '../setlists/widgets/message_view.dart';
import 'announcements_providers.dart';
import 'data/announcement.dart';

/// Comunicados: fijados primero; los no leídos resaltados. Al abrir uno se marca como leído.
class AnnouncementsScreen extends ConsumerStatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  ConsumerState<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends ConsumerState<AnnouncementsScreen> {
  final _expanded = <String>{};

  void _toggle(Announcement a) {
    setState(() => _expanded.contains(a.id) ? _expanded.remove(a.id) : _expanded.add(a.id));
    if (!a.read) ref.read(announcementsProvider.notifier).markRead(a.id);
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(announcementsProvider);
    final isAdmin = ref.watch(currentUserProvider)?.isAdmin ?? false;
    final hasUnread = list.valueOrNull?.any((a) => !a.read) ?? false;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Comunicados'),
        actions: [
          if (hasUnread)
            IconButton(
              key: const Key('mark_all_read'),
              tooltip: 'Marcar todo como leído',
              onPressed: () => ref.read(announcementsProvider.notifier).markAllRead(),
              icon: const Icon(Icons.done_all),
            ),
        ],
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              key: const Key('add_announcement'),
              onPressed: () => context.go('/comunicados/nuevo'),
              icon: const Icon(Icons.campaign),
              label: const Text('Nuevo comunicado'),
            )
          : null,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => ref.read(announcementsProvider.notifier).refresh(),
          child: list.when(
            skipLoadingOnRefresh: true,
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => MessageView(
              icon: Icons.cloud_off,
              text: errorMessage(e),
              action: ('Reintentar', () => ref.invalidate(announcementsProvider)),
            ),
            data: (items) => items.isEmpty
                ? const MessageView(
                    icon: Icons.campaign_outlined,
                    text: 'Todavía no hay comunicados.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
                    itemCount: items.length,
                    itemBuilder: (context, i) => _AnnouncementCard(
                      announcement: items[i],
                      expanded: _expanded.contains(items[i].id),
                      onTap: () => _toggle(items[i]),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _AnnouncementCard extends ConsumerWidget {
  const _AnnouncementCard({
    required this.announcement,
    required this.expanded,
    required this.onTap,
  });

  final Announcement announcement;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final a = announcement;
    final unread = !a.read;
    final today = ref.watch(todayProvider);
    return Card(
      key: ValueKey('announcement_${a.id}'),
      color: unread ? scheme.primaryContainer : null,
      shape: unread
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: scheme.primary, width: 1.5),
            )
          : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (a.pinned) ...[
                    Icon(Icons.push_pin, size: 18, color: scheme.primary, semanticLabel: 'Fijado'),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: Text(
                      a.title,
                      style: theme.textTheme.titleMedium!.copyWith(
                        fontWeight: unread ? FontWeight.bold : FontWeight.w500,
                      ),
                    ),
                  ),
                  if (unread)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Badge(
                        key: ValueKey('unread_${a.id}'),
                        label: const Text('Nuevo'),
                        backgroundColor: scheme.primary,
                        textColor: scheme.onPrimary,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                a.body,
                maxLines: expanded ? null : 2,
                overflow: expanded ? null : TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (a.authorAvatarKey != null) ...[
                    AvatarView(avatarKey: a.authorAvatarKey!, size: 24),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      [
                        if (a.authorName != null) a.authorName!,
                        formatCommentTime(a.createdAt, today),
                      ].join(' · '),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  Icon(expanded ? Icons.expand_less : Icons.expand_more,
                      semanticLabel: expanded ? 'Contraer' : 'Leer completo'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
