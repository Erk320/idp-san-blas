import 'package:dio/dio.dart';

import '../storage/token_store.dart';
import 'auth_interceptor.dart';

/// El plan gratuito de Render tarda hasta ~1 min en despertar: tiempos de espera generosos.
const _connectTimeout = Duration(seconds: 70);
const _receiveTimeout = Duration(seconds: 70);

/// Crea el cliente HTTP de la API con renovación automática de tokens.
Dio createApiDio({
  required String baseUrl,
  required TokenStore tokens,
  required void Function() onSessionExpired,
  HttpClientAdapter? adapter,
}) {
  BaseOptions options() => BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: _connectTimeout,
        receiveTimeout: _receiveTimeout,
        contentType: Headers.jsonContentType,
        responseType: ResponseType.json,
      );

  final dio = Dio(options());
  final plainDio = Dio(options());
  if (adapter != null) {
    dio.httpClientAdapter = adapter;
    plainDio.httpClientAdapter = adapter;
  }
  dio.interceptors.add(
    AuthInterceptor(
      tokens: tokens,
      plainDio: plainDio,
      onSessionExpired: onSessionExpired,
    ),
  );
  return dio;
}
