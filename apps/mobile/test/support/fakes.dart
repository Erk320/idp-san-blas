import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idp_san_blas/app.dart';
import 'package:idp_san_blas/core/network/api_exception.dart';
import 'package:idp_san_blas/core/providers.dart';
import 'package:idp_san_blas/features/auth/data/app_user.dart';
import 'package:idp_san_blas/features/auth/data/auth_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

const testUser = AppUser(
  id: 'u1',
  username: 'ana',
  displayName: 'Ana Pérez',
  avatarKey: 'guitar_blue',
  role: 'user',
);

/// Repositorio en memoria que imita las reglas de la API.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({AppUser? signedInAs, this.password = 'clave-segura-123'})
      : _user = signedInAs;

  AppUser? _user;
  String password;
  String masterPassword = 'Master Password';
  bool masterMustChange = true;
  final calls = <String>[];

  @override
  Future<bool> hasSession() async => _user != null;

  @override
  Future<AppUser?> cachedUser() async => _user;

  @override
  Future<void> cacheUser(AppUser user) async => _user = user;

  @override
  Future<void> clearSession() async => _user = null;

  @override
  Future<AppUser> login(String username, String password) async {
    calls.add('login:$username');
    if (username != testUser.username || password != this.password) {
      throw const ApiException('CREDENCIALES_INVALIDAS', 'ID o contraseña incorrectos.');
    }
    return _user = testUser;
  }

  @override
  Future<AppUser> register({
    required String username,
    required String displayName,
    required String password,
    required String avatarKey,
  }) async {
    calls.add('register:$username:$avatarKey');
    if (username == testUser.username) {
      throw const ApiException('USUARIO_EN_USO', 'Ese ID ya está en uso. Elige otro.');
    }
    return _user = AppUser(
      id: 'u2',
      username: username,
      displayName: displayName,
      avatarKey: avatarKey,
      role: 'user',
    );
  }

  @override
  Future<AppUser> me() async => _user!;

  @override
  Future<AppUser> updateProfile({String? username, String? displayName, String? avatarKey}) async {
    calls.add('update:${username ?? ''}:${displayName ?? ''}:${avatarKey ?? ''}');
    return _user = _user!.copyWith(
      username: username,
      displayName: displayName,
      avatarKey: avatarKey,
    );
  }

  @override
  Future<AppUser> changePassword(String currentPassword, String newPassword) async {
    if (currentPassword != password) {
      throw const ApiException(
        'CONTRASENA_ACTUAL_INCORRECTA',
        'La contraseña actual no es correcta.',
      );
    }
    password = newPassword;
    return _user!;
  }

  @override
  Future<ElevateResult> elevate(String masterPassword) async {
    if (masterPassword != this.masterPassword) {
      throw const ApiException(
        'MASTER_PASSWORD_INCORRECTA',
        'La Master Password no es correcta.',
      );
    }
    _user = _user!.copyWith(role: 'admin', mustChangeMasterPassword: masterMustChange);
    return ElevateResult(_user!, mustChangeMasterPassword: masterMustChange);
  }

  @override
  Future<void> changeMasterPassword(String newMasterPassword) async {
    calls.add('master:$newMasterPassword');
    masterPassword = newMasterPassword;
    masterMustChange = false;
  }

  @override
  Future<void> logout() async {
    calls.add('logout');
    _user = null;
  }
}

/// Monta la app completa con el repositorio falso.
Future<void> pumpApp(WidgetTester tester, FakeAuthRepository repo) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(repo),
      ],
      child: const IdpApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Busca el campo de texto editable dentro de un widget con [key].
Finder fieldByKey(String key) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.byType(EditableText));

/// Desplaza hasta que [finder] sea visible, toca y espera a que termine la animación.
Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
