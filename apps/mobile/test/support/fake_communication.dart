import 'dart:async';

import 'package:idp_san_blas/core/network/api_exception.dart';
import 'package:idp_san_blas/core/realtime/realtime_source.dart';
import 'package:idp_san_blas/core/realtime/sse.dart';
import 'package:idp_san_blas/features/announcements/data/announcement.dart';
import 'package:idp_san_blas/features/comments/data/comment.dart';
import 'package:idp_san_blas/features/comments/data/communication_repository.dart';

const sinConexion = ApiException(ApiException.sinConexion, 'No se pudo conectar con el servidor.');

/// Conexión en vivo simulada: cada `connect()` abre un flujo que la prueba controla.
class FakeRealtimeSource implements RealtimeSource {
  StreamController<RealtimeEvent>? _current;
  var connects = 0;

  /// Si es true, los intentos de conexión fallan (sin señal).
  bool offline = false;

  bool get isOpen => _current != null && !_current!.isClosed;

  @override
  Stream<RealtimeEvent> connect() {
    connects++;
    if (offline) return Stream.error(sinConexion);
    final controller = StreamController<RealtimeEvent>();
    _current = controller;
    scheduleMicrotask(() => controller.add(const RealtimeEvent('ready')));
    return controller.stream;
  }

  void emit(String type, Map<String, dynamic> data) => _current?.add(RealtimeEvent(type, data));

  /// Corta la conexión actual (el cliente reintenta con espera exponencial).
  void drop() => _current?.close();
}

CommentAuthor authorOf(String id, String username, String name, {String avatar = 'piano_green'}) =>
    CommentAuthor(id: id, username: username, displayName: name, avatarKey: avatar);

const bobAuthor = CommentAuthor(
  id: 'u9',
  username: 'bob',
  displayName: 'Bob Díaz',
  avatarKey: 'drums_orange',
);

Map<String, dynamic> commentJson(Comment c) => {
      'id': c.id,
      'targetType': c.target.type,
      'targetId': c.target.id,
      'body': c.body,
      'clientId': c.clientId,
      'createdAt': c.createdAt.toUtc().toIso8601String(),
      'editedAt': c.editedAt?.toUtc().toIso8601String(),
      'author': {
        'id': c.author.id,
        'username': c.author.username,
        'displayName': c.author.displayName,
        'avatarKey': c.author.avatarKey,
        'deleted': c.author.deleted,
      },
    };

/// Comentarios y comunicados en memoria, con las reglas de la API.
class FakeCommunicationRepository implements CommunicationRepository {
  FakeCommunicationRepository({this.pageSize = 30, List<Announcement>? announcements})
      : _announcements = [...?announcements];

  final int pageSize;
  final stored = <Comment>[];
  final List<Announcement> _announcements;
  final calls = <String>[];
  ApiException? failWith;

  /// Autor de lo que se publica desde la app (el usuario de la prueba).
  CommentAuthor me = const CommentAuthor(
    id: 'u1',
    username: 'ana',
    displayName: 'Ana Pérez',
    avatarKey: 'guitar_blue',
  );
  var _next = 100;
  DateTime clock = DateTime(2026, 12, 10, 18);

  void _check() {
    if (failWith != null) throw failWith!;
  }

  /// Agrega un comentario existente (escrito por otro) sin pasar por la API.
  Comment seed(CommentTarget target, String body, {CommentAuthor author = bobAuthor, DateTime? at}) {
    final c = Comment(
      id: 'c${_next++}',
      target: target,
      body: body,
      createdAt: at ?? (clock = clock.add(const Duration(minutes: 1))),
      author: author,
    );
    stored.add(c);
    return c;
  }

  List<Comment> _thread(CommentTarget t) =>
      [for (final c in stored) if (c.target == t) c]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<CommentPage> comments(CommentTarget target, {String? cursor}) async {
    calls.add('comments:$target${cursor == null ? '' : ':$cursor'}');
    _check();
    final all = _thread(target);
    final start = cursor == null ? 0 : all.indexWhere((c) => c.id == cursor) + 1;
    final page = all.skip(start).take(pageSize).toList();
    final more = start + pageSize < all.length;
    return CommentPage(page, more ? page.last.id : null);
  }

  @override
  Future<Comment> createComment(CommentTarget target, String body, {required String clientId}) async {
    calls.add('create:$target:$body');
    _check();
    final existing = stored.where((c) => c.clientId == clientId).firstOrNull;
    if (existing != null) return existing;
    clock = clock.add(const Duration(minutes: 1));
    final c = Comment(
      id: 'c${_next++}',
      target: target,
      body: body,
      createdAt: clock,
      clientId: clientId,
      author: me,
    );
    stored.add(c);
    return c;
  }

  @override
  Future<Comment> updateComment(String id, String body) async {
    calls.add('update:$id:$body');
    _check();
    final i = stored.indexWhere((c) => c.id == id);
    final old = stored[i];
    return stored[i] = Comment(
      id: old.id,
      target: old.target,
      body: body,
      createdAt: old.createdAt,
      editedAt: clock,
      clientId: old.clientId,
      author: old.author,
    );
  }

  @override
  Future<void> deleteComment(String id) async {
    calls.add('delete:$id');
    _check();
    stored.removeWhere((c) => c.id == id);
  }

  // ---- Comunicados ----

  void addAnnouncement(Announcement a) => _announcements.insert(0, a);

  /// Mensajes sin leer por setlist (lo que respondería la API).
  final unreadSetlists = <String, int>{};
  var unreadTeam = 0;
  final readMarks = <String>[];

  @override
  Future<Map<String, int>> unreadComments(String targetType) async {
    calls.add('unread:$targetType');
    if (targetType == 'team') return unreadTeam == 0 ? {} : {'general': unreadTeam};
    return targetType == 'setlist' ? {...unreadSetlists} : {};
  }

  @override
  Future<void> markCommentsRead(CommentTarget target) async {
    readMarks.add('${target.type}:${target.id}');
    if (target.type == 'setlist') unreadSetlists.remove(target.id);
    if (target.type == 'team') unreadTeam = 0;
  }

  @override
  Future<List<Announcement>> announcements() async {
    calls.add('announcements');
    _check();
    return [..._announcements]..sort((a, b) {
        if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
        return b.createdAt.compareTo(a.createdAt);
      });
  }

  @override
  Future<int> unreadCount() async {
    calls.add('unread');
    _check();
    return _announcements.where((a) => !a.read).length;
  }

  @override
  Future<Announcement> createAnnouncement(String title, String body, {bool pinned = false}) async {
    calls.add('announce:$title:$pinned');
    _check();
    final a = Announcement(
      id: 'an${_next++}',
      title: title,
      body: body,
      pinned: pinned,
      read: true,
      createdAt: clock,
      authorName: me.displayName,
      authorAvatarKey: me.avatarKey,
    );
    _announcements.insert(0, a);
    return a;
  }

  @override
  Future<void> markRead(String id) async {
    calls.add('read:$id');
    _check();
    final i = _announcements.indexWhere((a) => a.id == id);
    _announcements[i] = _announcements[i].copyWith(read: true);
  }
}
