import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import 'admin_models.dart';

/// Panel de administración en la API (solo admins).
abstract class AdminRepository {
  Future<List<ManagedUser>> users();

  /// `active` aprueba una cuenta pendiente o habilita una deshabilitada.
  Future<ManagedUser> setStatus(String id, String status);
  Future<ManagedUser> removeAdmin(String id);
  Future<void> deleteUser(String id);

  /// Genera un código de un solo uso (cierra las sesiones de ese usuario).
  Future<ResetCode> createResetCode(String id);
  Future<void> dismissResetRequest(String id);

  Future<List<TrashedSong>> trash();
  Future<void> restoreSong(String id);

  Future<AuditPage> audit({String? cursor});
}

class HttpAdminRepository implements AdminRepository {
  HttpAdminRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<ManagedUser>> users() async {
    final data = await _call(() => _dio.get('/users')) as List;
    return [for (final u in data) ManagedUser.fromJson(Map<String, dynamic>.from(u as Map))];
  }

  @override
  Future<ManagedUser> setStatus(String id, String status) async => ManagedUser.fromJson(
        Map<String, dynamic>.from(
          await _call(() => _dio.patch('/users/$id/status', data: {'status': status})) as Map,
        ),
      );

  @override
  Future<ManagedUser> removeAdmin(String id) async => ManagedUser.fromJson(
        Map<String, dynamic>.from(
          await _call(() => _dio.patch('/users/$id/role', data: {'role': 'user'})) as Map,
        ),
      );

  @override
  Future<void> deleteUser(String id) => _call(() => _dio.delete('/users/$id'));

  @override
  Future<ResetCode> createResetCode(String id) async => ResetCode.fromJson(
        Map<String, dynamic>.from(
          await _call(() => _dio.post('/users/$id/password-reset')) as Map,
        ),
      );

  @override
  Future<void> dismissResetRequest(String id) =>
      _call(() => _dio.delete('/users/$id/password-reset-request'));

  @override
  Future<List<TrashedSong>> trash() async {
    final data = await _call(() => _dio.get('/songs/trash')) as List;
    return [for (final s in data) TrashedSong.fromJson(Map<String, dynamic>.from(s as Map))];
  }

  @override
  Future<void> restoreSong(String id) => _call(() => _dio.post('/songs/$id/restore'));

  @override
  Future<AuditPage> audit({String? cursor}) async {
    final data = await _call(() => _dio.get('/admin/audit', queryParameters: {
          if (cursor != null) 'cursor': cursor,
        })) as Map;
    return AuditPage(
      [
        for (final e in data['items'] as List)
          AuditEntry.fromJson(Map<String, dynamic>.from(e as Map)),
      ],
      data['nextCursor'] as String?,
    );
  }

  Future<Object?> _call(Future<Response<dynamic>> Function() request) async {
    try {
      return (await request()).data;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
