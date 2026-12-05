import 'package:dio/dio.dart';

/// Error que la UI puede mostrar tal cual: `message` siempre está en español.
class ApiException implements Exception {
  const ApiException(this.code, this.message, {this.statusCode});

  final String code;
  final String message;
  final int? statusCode;

  static const sinConexion = 'SIN_CONEXION';
  static const sinRespuesta = 'SIN_RESPUESTA';

  /// Falló la red (no hubo respuesta del servidor).
  bool get isNetwork => code == sinConexion || code == sinRespuesta;

  factory ApiException.fromDio(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['code'] is String && data['message'] is String) {
      return ApiException(
        data['code'] as String,
        data['message'] as String,
        statusCode: e.response?.statusCode,
      );
    }
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return const ApiException(
          sinRespuesta,
          'El servidor tarda en responder. Si estuvo inactivo puede tardar hasta un minuto '
          'en despertar; intenta de nuevo.',
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          sinConexion,
          'No se pudo conectar con el servidor. Revisa tu conexión a Internet.',
        );
      default:
        if (e.response == null) {
          return const ApiException(
            sinConexion,
            'No se pudo conectar con el servidor. Revisa tu conexión a Internet.',
          );
        }
        return ApiException(
          'ERROR',
          'Ocurrió un error inesperado. Intenta de nuevo.',
          statusCode: e.response?.statusCode,
        );
    }
  }

  @override
  String toString() => 'ApiException($code): $message';
}

/// Mensaje en español para cualquier error mostrado en pantalla.
String errorMessage(Object error) => error is ApiException
    ? error.message
    : 'Ocurrió un error inesperado. Intenta de nuevo.';
