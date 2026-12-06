import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../../announcements/data/announcement.dart';
import 'comment.dart';

/// Comentarios y comunicados en la API. Todas lanzan [ApiException] con mensaje en español.
abstract class CommunicationRepository {
  Future<CommentPage> comments(CommentTarget target, {String? cursor});
  Future<Comment> createComment(CommentTarget target, String body, {required String clientId});
  Future<Comment> updateComment(String id, String body);
  Future<void> deleteComment(String id);

  /// Comentarios de otros sin leer por conversación de un tipo (`setlist`, `song`, `day`).
  Future<Map<String, int>> unreadComments(String targetType);
  Future<void> markCommentsRead(CommentTarget target);

  Future<List<Announcement>> announcements();
  Future<int> unreadCount();
  Future<Announcement> createAnnouncement(String title, String body, {bool pinned = false});
  Future<void> markRead(String id);
}

class HttpCommunicationRepository implements CommunicationRepository {
  HttpCommunicationRepository(this._dio);

  final Dio _dio;

  @override
  Future<CommentPage> comments(CommentTarget target, {String? cursor}) async {
    final data = await _call(() => _dio.get('/comments', queryParameters: {
          'targetType': target.type,
          'targetId': target.id,
          if (cursor != null) 'cursor': cursor,
        })) as Map;
    return CommentPage(
      [
        for (final c in data['items'] as List)
          Comment.fromJson(Map<String, dynamic>.from(c as Map)),
      ],
      data['nextCursor'] as String?,
    );
  }

  @override
  Future<Comment> createComment(CommentTarget target, String body, {required String clientId}) async =>
      _comment(await _call(() => _dio.post('/comments', data: {
            'targetType': target.type,
            'targetId': target.id,
            'body': body,
            'clientId': clientId,
          })));

  @override
  Future<Comment> updateComment(String id, String body) async =>
      _comment(await _call(() => _dio.patch('/comments/$id', data: {'body': body})));

  @override
  Future<void> deleteComment(String id) => _call(() => _dio.delete('/comments/$id'));

  @override
  Future<Map<String, int>> unreadComments(String targetType) async {
    final data = await _call(
      () => _dio.get('/comments/unread', queryParameters: {'targetType': targetType}),
    ) as List;
    return {
      for (final u in data.cast<Map>()) u['targetId'] as String: u['count'] as int,
    };
  }

  @override
  Future<void> markCommentsRead(CommentTarget target) => _call(
        () => _dio.post('/comments/read', data: {'targetType': target.type, 'targetId': target.id}),
      );

  @override
  Future<List<Announcement>> announcements() async {
    final data = await _call(() => _dio.get('/announcements')) as List;
    return [for (final a in data) Announcement.fromJson(Map<String, dynamic>.from(a as Map))];
  }

  @override
  Future<int> unreadCount() async {
    final data = await _call(() => _dio.get('/announcements/unread-count')) as Map;
    return data['count'] as int;
  }

  @override
  Future<Announcement> createAnnouncement(String title, String body, {bool pinned = false}) async {
    final data = await _call(() => _dio.post('/announcements', data: {
          'title': title,
          'body': body,
          'pinned': pinned,
        }));
    return Announcement.fromJson(Map<String, dynamic>.from(data as Map));
  }

  @override
  Future<void> markRead(String id) => _call(() => _dio.post('/announcements/$id/read'));

  Comment _comment(Object? data) => Comment.fromJson(Map<String, dynamic>.from(data as Map));

  Future<Object?> _call(Future<Response<dynamic>> Function() request) async {
    try {
      return (await request()).data;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
