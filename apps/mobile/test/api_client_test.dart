import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idp_san_blas/core/network/api_client.dart';
import 'package:idp_san_blas/core/network/api_exception.dart';
import 'package:idp_san_blas/core/storage/session_storage.dart';
import 'package:idp_san_blas/core/storage/token_store.dart';

/// Servidor falso: responde según la ruta y el token recibido.
class FakeServer implements HttpClientAdapter {
  FakeServer(this.handler);

  final ResponseBody Function(RequestOptions options) handler;
  final requests = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add('${options.method} ${options.path} ${options.headers['Authorization'] ?? '-'}');
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody reply(int status, Object body) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

ResponseBody sessionInvalid() =>
    reply(401, {'code': 'SESION_INVALIDA', 'message': 'Tu sesión expiró.'});

void main() {
  late TokenStore tokens;
  late int expired;

  setUp(() async {
    tokens = TokenStore(MemorySessionStorage());
    await tokens.save('access-viejo', 'refresh-1');
    expired = 0;
  });

  Dio build(FakeServer server) => createApiDio(
        baseUrl: 'https://api.test/api/v1',
        tokens: tokens,
        onSessionExpired: () => expired++,
        adapter: server,
      );

  test('adjunta el access token', () async {
    final server = FakeServer((o) => reply(200, {'ok': true}));
    await build(server).get('/me');
    expect(server.requests.single, 'GET /me Bearer access-viejo');
  });

  test('ante 401 renueva el token y repite la petición', () async {
    final server = FakeServer((o) {
      if (o.path == '/auth/refresh') {
        expect(o.data, {'refreshToken': 'refresh-1'});
        return reply(200, {'accessToken': 'access-nuevo', 'refreshToken': 'refresh-2'});
      }
      return o.headers['Authorization'] == 'Bearer access-nuevo'
          ? reply(200, {'username': 'ana'})
          : sessionInvalid();
    });

    final res = await build(server).get<Map<String, dynamic>>('/me');

    expect(res.data, {'username': 'ana'});
    expect(tokens.accessToken, 'access-nuevo');
    expect(tokens.refreshToken, 'refresh-2');
    expect(server.requests, [
      'GET /me Bearer access-viejo',
      'POST /auth/refresh -',
      'GET /me Bearer access-nuevo',
    ]);
    expect(expired, 0);
  });

  test('varias peticiones con 401 a la vez renuevan una sola vez', () async {
    var refreshes = 0;
    final server = FakeServer((o) {
      if (o.path == '/auth/refresh') {
        refreshes++;
        return reply(200, {'accessToken': 'access-nuevo', 'refreshToken': 'refresh-2'});
      }
      return o.headers['Authorization'] == 'Bearer access-nuevo'
          ? reply(200, {'ok': o.path})
          : sessionInvalid();
    });
    final dio = build(server);

    final results = await Future.wait([dio.get('/me'), dio.get('/songs'), dio.get('/users')]);

    expect(results.map((r) => r.statusCode), [200, 200, 200]);
    expect(refreshes, 1);
  });

  test('si el refresh es rechazado, borra la sesión y avisa', () async {
    final server = FakeServer((o) => sessionInvalid());

    await expectLater(
      build(server).get('/me'),
      throwsA(isA<DioException>().having((e) => e.response?.statusCode, 'status', 401)),
    );
    expect(expired, 1);
    expect(tokens.hasSession, isFalse);
  });

  test('cuenta deshabilitada cierra la sesión', () async {
    final server = FakeServer(
      (o) => reply(403, {'code': 'CUENTA_DESHABILITADA', 'message': 'Deshabilitada.'}),
    );
    await expectLater(build(server).get('/me'), throwsA(isA<DioException>()));
    expect(expired, 1);
    expect(tokens.hasSession, isFalse);
  });

  test('no renueva en login (credenciales inválidas)', () async {
    final server = FakeServer(
      (o) => reply(401, {'code': 'CREDENCIALES_INVALIDAS', 'message': 'ID o contraseña incorrectos.'}),
    );
    try {
      await build(server).post(
        '/auth/login',
        data: {'username': 'ana', 'password': 'x'},
        options: Options(extra: {'skipAuth': true}),
      );
      fail('debió fallar');
    } on DioException catch (e) {
      final err = ApiException.fromDio(e);
      expect(err.code, 'CREDENCIALES_INVALIDAS');
      expect(err.message, 'ID o contraseña incorrectos.');
    }
    expect(server.requests, hasLength(1));
    expect(expired, 0);
  });

  test('sin conexión da un mensaje en español y no cierra la sesión', () {
    final err = ApiException.fromDio(
      DioException.connectionError(
        requestOptions: RequestOptions(path: '/me'),
        reason: 'sin red',
      ),
    );
    expect(err.isNetwork, isTrue);
    expect(err.message, contains('No se pudo conectar'));
    expect(expired, 0);
  });
}
