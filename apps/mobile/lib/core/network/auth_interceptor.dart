import 'package:dio/dio.dart';

import '../storage/token_store.dart';

/// Opción por petición: no adjuntar el access token ni intentar renovarlo
/// (login, registro y refresh).
const kSkipAuth = 'skipAuth';
const _kRetried = 'retried';

/// Adjunta `Authorization: Bearer` y, ante un 401, renueva el par de tokens con
/// `/auth/refresh` y repite la petición una sola vez. Si la renovación es rechazada,
/// borra la sesión y avisa con [onSessionExpired].
///
/// Es un [QueuedInterceptor]: si varias peticiones fallan a la vez, solo la primera
/// renueva; las demás reutilizan el token nuevo.
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({
    required this.tokens,
    required this.plainDio,
    required this.onSessionExpired,
  });

  final TokenStore tokens;
  /// Cliente sin interceptores para renovar y reintentar: reintentar con el mismo
  /// cliente encolado podría bloquearse si el reintento también falla.
  final Dio plainDio;
  final void Function() onSessionExpired;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = tokens.accessToken;
    if (options.extra[kSkipAuth] != true && token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final opts = err.requestOptions;
    final status = err.response?.statusCode;
    final data = err.response?.data;
    final code = data is Map ? data['code'] : null;
    final authed = opts.extra[kSkipAuth] != true;

    // Cuenta deshabilitada: no hay nada que renovar.
    if (authed && status == 403 && code == 'CUENTA_DESHABILITADA') {
      await _expire();
      return handler.next(err);
    }
    if (!authed || status != 401 || opts.extra[_kRetried] == true) {
      return handler.next(err);
    }

    try {
      final sent = (opts.headers['Authorization'] as String?)?.replaceFirst('Bearer ', '');
      // Si otra petición ya renovó mientras esta esperaba en la cola, solo se reintenta.
      if (sent == null || sent == tokens.accessToken) {
        final refreshToken = tokens.refreshToken;
        if (refreshToken == null) {
          await _expire();
          return handler.next(err);
        }
        final res = await plainDio.post<Map<String, dynamic>>(
          '/auth/refresh',
          data: {'refreshToken': refreshToken},
          options: Options(extra: {kSkipAuth: true}),
        );
        await tokens.save(
          res.data!['accessToken'] as String,
          res.data!['refreshToken'] as String,
        );
      }
      final retry = opts.copyWith(extra: {...opts.extra, _kRetried: true});
      retry.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
      handler.resolve(await plainDio.fetch<dynamic>(retry));
    } on DioException catch (e) {
      final isRefresh = e.requestOptions.path.endsWith('/auth/refresh');
      final rejected = e.response?.statusCode == 401 || e.response?.statusCode == 403;
      if (isRefresh && rejected) {
        await _expire();
        return handler.next(err);
      }
      // Error de red durante la renovación o el reintento: no se cierra la sesión.
      handler.next(isRefresh ? err : e);
    }
  }

  Future<void> _expire() async {
    await tokens.clear();
    onSessionExpired();
  }
}
