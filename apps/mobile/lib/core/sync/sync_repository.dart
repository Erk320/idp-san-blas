import 'package:dio/dio.dart';

import '../network/api_exception.dart';
import 'team_data.dart';

abstract class SyncRepository {
  /// Sin [since] trae todo; con [since], solo lo que cambió desde entonces.
  Future<SyncResult> sync({DateTime? since});
}

class HttpSyncRepository implements SyncRepository {
  HttpSyncRepository(this._dio);

  final Dio _dio;

  @override
  Future<SyncResult> sync({DateTime? since}) async {
    try {
      final res = await _dio.get('/sync', queryParameters: {
        if (since != null) 'since': since.toUtc().toIso8601String(),
      });
      return SyncResult.fromJson(Map<String, dynamic>.from(res.data as Map));
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
