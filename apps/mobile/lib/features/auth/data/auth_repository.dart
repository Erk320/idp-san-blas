import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/auth_interceptor.dart';
import '../../../core/storage/session_storage.dart';
import '../../../core/storage/token_store.dart';
import 'app_user.dart';

/// Resultado de elevar a admin con la Master Password.
class ElevateResult {
  const ElevateResult(this.user, {required this.mustChangeMasterPassword});
  final AppUser user;
  final bool mustChangeMasterPassword;
}

/// Operaciones de cuenta. Todas lanzan [ApiException] con mensaje en español.
abstract class AuthRepository {
  Future<bool> hasSession();
  Future<AppUser?> cachedUser();
  Future<void> cacheUser(AppUser user);
  Future<void> clearSession();

  Future<AppUser> login(String username, String password);
  Future<AppUser> register({
    required String username,
    required String displayName,
    required String password,
    required String avatarKey,
  });
  Future<AppUser> me();

  /// "¿Olvidaste tu contraseña?": un admin verá el pedido (misma respuesta si el ID no existe).
  Future<void> requestPasswordReset(String username);

  /// Con el código que dio un admin: contraseña nueva y sesión iniciada.
  Future<AppUser> confirmPasswordReset(String username, String code, String newPassword);
  Future<AppUser> updateProfile({String? username, String? displayName, String? avatarKey});
  Future<AppUser> changePassword(String currentPassword, String newPassword);
  Future<ElevateResult> elevate(String masterPassword);
  Future<void> changeMasterPassword(String newMasterPassword);
  Future<void> logout();
}

class HttpAuthRepository implements AuthRepository {
  HttpAuthRepository(this._dio, this._tokens, this._storage);

  final Dio _dio;
  final TokenStore _tokens;
  final SessionStorage _storage;
  static const _userKey = 'cached_user';
  static final _public = Options(extra: {kSkipAuth: true});

  @override
  Future<bool> hasSession() async {
    await _tokens.load();
    return _tokens.hasSession;
  }

  @override
  Future<AppUser?> cachedUser() async {
    final raw = await _storage.read(_userKey);
    if (raw == null) return null;
    try {
      return AppUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> cacheUser(AppUser user) => _storage.write(_userKey, jsonEncode(user.toJson()));

  @override
  Future<void> clearSession() async {
    await _tokens.clear();
    await _storage.delete(_userKey);
  }

  @override
  Future<AppUser> login(String username, String password) => _authenticate(
        '/auth/login',
        {'username': username, 'password': password},
      );

  @override
  Future<AppUser> register({
    required String username,
    required String displayName,
    required String password,
    required String avatarKey,
  }) =>
      _authenticate('/auth/register', {
        'username': username,
        'displayName': displayName,
        'password': password,
        'avatarKey': avatarKey,
      });

  @override
  Future<void> requestPasswordReset(String username) async {
    try {
      await _dio.post(
        '/auth/password-reset/request',
        data: {'username': username},
        options: _public,
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<AppUser> confirmPasswordReset(String username, String code, String newPassword) =>
      _authenticate('/auth/password-reset/confirm', {
        'username': username,
        'code': code,
        'newPassword': newPassword,
      });

  @override
  Future<AppUser> me() async {
    final user = AppUser.fromJson(await _call(() => _dio.get('/me')));
    await cacheUser(user);
    return user;
  }

  @override
  Future<AppUser> updateProfile({String? username, String? displayName, String? avatarKey}) async {
    final body = <String, dynamic>{
      if (username != null) 'username': username,
      if (displayName != null) 'displayName': displayName,
      if (avatarKey != null) 'avatarKey': avatarKey,
    };
    final user = AppUser.fromJson(await _call(() => _dio.patch('/me', data: body)));
    await cacheUser(user);
    return user;
  }

  @override
  Future<AppUser> changePassword(String currentPassword, String newPassword) async {
    final data = await _call(() => _dio.patch(
          '/me/password',
          data: {'currentPassword': currentPassword, 'newPassword': newPassword},
        ));
    // El servidor invalida las demás sesiones y entrega tokens nuevos para este teléfono.
    return _saveSession(data);
  }

  @override
  Future<ElevateResult> elevate(String masterPassword) async {
    final data = await _call(
      () => _dio.post('/me/elevate', data: {'masterPassword': masterPassword}),
    );
    final must = data['mustChangeMasterPassword'] as bool? ?? false;
    final user = AppUser.fromJson(data['user'] as Map<String, dynamic>)
        .copyWith(mustChangeMasterPassword: must);
    await cacheUser(user);
    return ElevateResult(user, mustChangeMasterPassword: must);
  }

  @override
  Future<void> changeMasterPassword(String newMasterPassword) async {
    try {
      await _dio.patch<void>(
        '/admin/master-password',
        data: {'newMasterPassword': newMasterPassword},
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _dio.post<void>('/auth/logout');
    } on DioException {
      // Sin conexión igual se cierra la sesión en este teléfono.
    } finally {
      await clearSession();
    }
  }

  Future<AppUser> _authenticate(String path, Map<String, dynamic> body) async {
    final data = await _call(() => _dio.post(path, data: body, options: _public));
    return _saveSession(data);
  }

  Future<AppUser> _saveSession(Map<String, dynamic> data) async {
    await _tokens.save(data['accessToken'] as String, data['refreshToken'] as String);
    final user = AppUser.fromJson(data['user'] as Map<String, dynamic>);
    await cacheUser(user);
    return user;
  }

  Future<Map<String, dynamic>> _call(Future<Response<dynamic>> Function() request) async {
    try {
      final res = await request();
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
