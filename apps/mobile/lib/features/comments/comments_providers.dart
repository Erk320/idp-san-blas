import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/local_database.dart';
import '../../core/ids.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/realtime/realtime_controller.dart';
import '../auth/auth_controller.dart';
import 'data/comment.dart';
import 'data/communication_repository.dart';

final communicationRepositoryProvider = Provider<CommunicationRepository>(
  (ref) => HttpCommunicationRepository(ref.watch(dioProvider)),
);

/// Sin conexión en vivo, las conversaciones abiertas se recargan cada 30 s (PLAN §12).
const pollInterval = Duration(seconds: 30);

class CommentThreadState {
  const CommentThreadState({required this.items, this.nextCursor, this.loadingMore = false});

  /// Del más nuevo al más antiguo.
  final List<Comment> items;
  final String? nextCursor;
  final bool loadingMore;

  CommentThreadState copyWith({
    List<Comment>? items,
    String? Function()? nextCursor,
    bool? loadingMore,
  }) =>
      CommentThreadState(
        items: items ?? this.items,
        nextCursor: nextCursor != null ? nextCursor() : this.nextCursor,
        loadingMore: loadingMore ?? this.loadingMore,
      );
}

/// Inserta o reemplaza [c] manteniendo el orden del más nuevo al más antiguo.
List<Comment> upsertComment(List<Comment> items, Comment c) {
  final rest = [for (final i in items) if (i.id != c.id) i];
  final at = rest.indexWhere((i) => i.createdAt.isBefore(c.createdAt));
  return [...rest]..insert(at < 0 ? rest.length : at, c);
}

/// Chats con mensajes sin leer de un tipo (`setlist` o `team`): id de la conversación → cantidad.
/// Se actualiza con los avisos en vivo y, de respaldo, cada minuto.
final chatUnreadProvider =
    AsyncNotifierProvider.family<ChatUnreadController, Map<String, int>, String>(
  ChatUnreadController.new,
);

/// Tipos de chat que muestran aviso de no leídos.
const unreadChatTypes = {'setlist', 'team'};

/// Chats de setlists: id del setlist → cantidad.
final setlistChatUnreadProvider = chatUnreadProvider('setlist');

/// Chat general del equipo: cantidad de mensajes sin leer.
final teamChatUnreadProvider = Provider<int>(
  (ref) => ref.watch(chatUnreadProvider('team')).valueOrNull?[const CommentTarget.team().id] ?? 0,
);

class ChatUnreadController extends FamilyAsyncNotifier<Map<String, int>, String> {
  var _seq = 0;

  @override
  Future<Map<String, int>> build(String targetType) async {
    final userId = ref.watch(currentUserProvider.select((u) => u?.id));
    if (userId == null) return const {};
    final sub = ref.watch(realtimeProvider.notifier).events.listen((event) {
      if (event.type == 'ready' ||
          event.type == 'comment' &&
              (event.data['comment'] as Map?)?['targetType'] == targetType) {
        refresh();
      }
    });
    final timer = Timer.periodic(const Duration(seconds: 60), (_) => refresh());
    ref.onDispose(() {
      sub.cancel();
      timer.cancel();
    });
    return ref.read(communicationRepositoryProvider).unreadComments(arg);
  }

  /// Recarga; si se cruzan dos consultas, gana la última que empezó.
  Future<void> refresh() async {
    final seq = ++_seq;
    try {
      final counts = await ref.read(communicationRepositoryProvider).unreadComments(arg);
      if (seq == _seq) state = AsyncData(counts);
    } on ApiException {
      // Se reintenta con el próximo aviso o ciclo.
    }
  }

  /// Al abrir el chat: el aviso se apaga enseguida, sin esperar a la API.
  void clear(String targetId) {
    final current = state.valueOrNull;
    if (current == null || !current.containsKey(targetId)) return;
    _seq++; // descarta una consulta en curso que aún lo contaría
    state = AsyncData({...current}..remove(targetId));
  }
}

final commentThreadProvider = AsyncNotifierProvider.autoDispose
    .family<CommentThreadController, CommentThreadState, CommentTarget>(
  CommentThreadController.new,
);

/// Una conversación: primera página, páginas anteriores, cambios en vivo y polling de respaldo.
class CommentThreadController
    extends AutoDisposeFamilyAsyncNotifier<CommentThreadState, CommentTarget> {
  Timer? _poll;

  CommunicationRepository get _repo => ref.read(communicationRepositoryProvider);

  @override
  Future<CommentThreadState> build(CommentTarget target) async {
    final sub = ref.watch(realtimeProvider.notifier).events.listen((event) {
      if (event.type == 'ready') {
        refresh();
      } else if (event.type == 'comment') {
        _apply(CommentEvent.fromJson(event.data));
      }
    });
    ref.listen(realtimeProvider, (_, status) => _setPolling(status != RealtimeStatus.connected),
        fireImmediately: true);
    ref.onDispose(() {
      sub.cancel();
      _poll?.cancel();
    });
    final page = await _repo.comments(target);
    _markRead();
    return CommentThreadState(items: page.items, nextCursor: page.nextCursor);
  }

  /// La conversación está abierta: lo que llega ya se considera leído.
  Future<void> _markRead() async {
    final unread =
        unreadChatTypes.contains(arg.type) ? ref.read(chatUnreadProvider(arg.type).notifier) : null;
    unread?.clear(arg.id);
    try {
      await _repo.markCommentsRead(arg);
    } on ApiException {
      return; // Queda como no leído hasta la próxima vez que se abra.
    }
    await unread?.refresh();
  }

  void _setPolling(bool on) {
    if (!on) {
      _poll?.cancel();
      _poll = null;
    } else {
      _poll ??= Timer.periodic(pollInterval, (_) {
        refresh();
        ref.read(outboxServiceProvider).flush();
      });
    }
  }

  void _apply(CommentEvent event) {
    final current = state.valueOrNull;
    if (current == null || event.comment.target != arg) return;
    final mine = event.comment.author.id == ref.read(currentUserProvider)?.id;
    if (event.action == 'created' && !mine) _markRead();
    final items = event.action == 'deleted'
        ? [for (final c in current.items) if (c.id != event.comment.id) c]
        : upsertComment(current.items, event.comment);
    state = AsyncData(current.copyWith(items: items));
  }

  /// Agrega o reemplaza un comentario (el que acaba de enviar este teléfono).
  void upsert(Comment comment) => _apply(CommentEvent('created', comment));

  /// Recarga la primera página sin perder las anteriores ya cargadas. Silenciosa si falla.
  Future<void> refresh() async {
    try {
      final page = await _repo.comments(arg);
      final current = state.valueOrNull;
      if (current == null || current.nextCursor == null && page.nextCursor == null) {
        state = AsyncData(CommentThreadState(items: page.items, nextCursor: page.nextCursor));
        return;
      }
      final oldest = page.items.isEmpty ? null : page.items.last.createdAt;
      final older = [
        for (final c in current.items)
          if (oldest != null && c.createdAt.isBefore(oldest)) c,
      ];
      state = AsyncData(current.copyWith(
        items: [...page.items, ...older],
        nextCursor: older.isEmpty ? () => page.nextCursor : null,
      ));
    } on ApiException {
      // Se reintenta en el siguiente evento o ciclo de polling.
    }
  }

  /// Carga la página siguiente (más antigua).
  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || current.nextCursor == null || current.loadingMore) return;
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final page = await _repo.comments(arg, cursor: current.nextCursor);
      final latest = state.valueOrNull ?? current;
      var items = latest.items;
      for (final c in page.items) {
        items = upsertComment(items, c);
      }
      state = AsyncData(latest.copyWith(
        items: items,
        nextCursor: () => page.nextCursor,
        loadingMore: false,
      ));
    } on ApiException {
      state = AsyncData((state.valueOrNull ?? current).copyWith(loadingMore: false));
      rethrow;
    }
  }

  Future<void> edit(Comment comment, String body) async {
    upsert(await _repo.updateComment(comment.id, body));
  }

  Future<void> remove(Comment comment) async {
    await _repo.deleteComment(comment.id);
    _apply(CommentEvent('deleted', comment));
  }
}

/// Comentarios propios aún sin enviar de una conversación.
final outboxEntriesProvider = StreamProvider.autoDispose
    .family<List<OutboxComment>, CommentTarget>((ref, target) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const []);
  return ref
      .watch(localDatabaseProvider)
      .watchOutbox(userId: user.id, targetType: target.type, targetId: target.id);
});

final outboxServiceProvider = Provider<OutboxService>((ref) {
  final service = OutboxService(ref);
  final sub = ref.watch(realtimeProvider.notifier).events.listen((event) {
    if (event.type == 'ready') service.flush();
  });
  ref.onDispose(sub.cancel);
  Future.microtask(service.flush);
  return service;
});

/// Envía comentarios a través del outbox: primero se guardan en el teléfono y se borran
/// cuando la API los confirma. Sin señal quedan pendientes y se reenvían al reconectar.
class OutboxService {
  OutboxService(this._ref);

  final Ref _ref;
  var _flushing = false;
  var _again = false;

  LocalDatabase get _db => _ref.read(localDatabaseProvider);

  Future<void> send(CommentTarget target, String body) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) return;
    await _db.addToOutbox(
      clientId: newUuid(),
      userId: user.id,
      targetType: target.type,
      targetId: target.id,
      body: body,
    );
    await flush();
  }

  Future<void> retry(String clientId) async {
    await _db.setOutboxError(clientId, null);
    await flush();
  }

  Future<void> discard(String clientId) => _db.removeFromOutbox(clientId);

  /// Envía todo lo pendiente, en orden. Se detiene al primer fallo de red.
  Future<void> flush() async {
    if (_flushing) {
      _again = true;
      return;
    }
    _flushing = true;
    try {
      do {
        _again = false;
        await _flushOnce();
      } while (_again);
    } finally {
      _flushing = false;
    }
  }

  Future<void> _flushOnce() async {
    final user = _ref.read(currentUserProvider);
    if (user == null) return;
    final repo = _ref.read(communicationRepositoryProvider);
    for (final row in await _db.outboxToSend(user.id)) {
      try {
        final comment = await repo.createComment(
          CommentTarget(row.targetType, row.targetId),
          row.body,
          clientId: row.clientId,
        );
        final thread = commentThreadProvider(comment.target);
        if (_ref.exists(thread)) _ref.read(thread.notifier).upsert(comment);
        await _db.removeFromOutbox(row.clientId);
      } on ApiException catch (e) {
        // Sin señal o sesión vencida: queda pendiente y se reintenta al reconectar.
        if (e.isNetwork || e.statusCode == 401) return;
        await _db.setOutboxError(row.clientId, e.message);
      }
    }
  }
}
