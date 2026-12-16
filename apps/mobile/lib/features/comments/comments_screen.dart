import 'package:flutter/material.dart';

import '../../core/dates.dart';
import 'comment_thread.dart';
import 'data/comment.dart';

/// Ruta de la conversación de un setlist o un día: `/chat/<tipo>/<id>?titulo=`.
String chatLocation(CommentTarget target, String title) =>
    Uri(path: '/chat/${target.type}/${target.id}', queryParameters: {'titulo': title}).toString();

/// Conversación a pantalla completa (sin barra inferior, para dejar espacio al teclado).
class CommentsScreen extends StatelessWidget {
  const CommentsScreen({super.key, required this.target, this.title});

  final CommentTarget target;
  final String? title;

  String get _fallbackTitle => switch (target.type) {
        'day' => formatDayShort(parseDay(target.id) ?? DateTime.now()),
        'setlist' => 'Setlist',
        'team' => 'Chat del equipo',
        _ => 'Alabanza',
      };

  @override
  Widget build(BuildContext context) {
    final subject = title ?? _fallbackTitle;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(target.type == 'team' ? 'Equipo' : 'Comentarios'),
            Text(
              subject,
              key: const Key('chat_subject'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: CommentThread(
          target: target,
          emptyText: switch (target.type) {
            'day' => 'Aún no hay comentarios de este día.',
            'team' => 'Aún no hay mensajes. Escribe el primero para todo el equipo.',
            _ => 'Aún no hay comentarios de este setlist.',
          },
        ),
      ),
    );
  }
}
