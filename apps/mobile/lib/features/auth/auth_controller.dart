import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import 'data/app_user.dart';

sealed class AuthState {
  const AuthState();
}

/// Arrancando: revisando si hay una sesión guardada.
class AuthUnknown extends AuthState {
  const AuthUnknown();
}

class SignedOut extends AuthState {
  const SignedOut({this.message});

  /// Aviso para la pantalla de login (p. ej. "Tu sesión expiró").
  final String? message;
}

class SignedIn extends AuthState {
  const SignedIn(this.user);
  final AppUser user;
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(AuthController.new);

/// Usuario actual, o null si no hay sesión.
final currentUserProvider = Provider<AppUser?>((ref) {
  final state = ref.watch(authControllerProvider);
  return state is SignedIn ? state.user : null;
});

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    Future.microtask(_restore);
    return const AuthUnknown();
  }

  Future<void> _restore() async {
    final repo = ref.read(authRepositoryProvider);
    if (!await repo.hasSession()) {
      state = const SignedOut();
      return;
    }
    // Con la cuenta guardada se entra al instante (con lo guardado en el teléfono) y se
    // confirma en segundo plano: así no se espera a que el servidor gratuito despierte.
    final cached = await repo.cachedUser();
    if (cached != null) {
      state = SignedIn(cached);
      unawaited(revalidate());
      return;
    }
    try {
      state = SignedIn(await repo.me());
    } on ApiException catch (e) {
      if (e.isNetwork) {
        state = SignedOut(message: e.message);
      } else {
        await repo.clearSession();
        state = SignedOut(message: e.message);
      }
    }
  }

  Future<void> login(String username, String password) async {
    final user = await ref.read(authRepositoryProvider).login(username, password);
    state = SignedIn(user);
  }

  Future<void> confirmPasswordReset(String username, String code, String newPassword) async {
    final user = await ref
        .read(authRepositoryProvider)
        .confirmPasswordReset(username, code, newPassword);
    state = SignedIn(user);
  }

  Future<void> register({
    required String username,
    required String displayName,
    required String password,
    required String avatarKey,
  }) async {
    final user = await ref.read(authRepositoryProvider).register(
          username: username,
          displayName: displayName,
          password: password,
          avatarKey: avatarKey,
        );
    state = SignedIn(user);
  }

  Future<void> updateProfile({String? username, String? displayName, String? avatarKey}) async {
    final current = _user;
    final user = await ref
        .read(authRepositoryProvider)
        .updateProfile(username: username, displayName: displayName, avatarKey: avatarKey);
    state = SignedIn(user.copyWith(mustChangeMasterPassword: current?.mustChangeMasterPassword));
  }

  Future<void> changePassword(String currentPassword, String newPassword) async {
    final current = _user;
    final user = await ref.read(authRepositoryProvider).changePassword(currentPassword, newPassword);
    state = SignedIn(user.copyWith(mustChangeMasterPassword: current?.mustChangeMasterPassword));
  }

  /// Devuelve true si a continuación hay que definir una nueva Master Password.
  Future<bool> elevate(String masterPassword) async {
    final result = await ref.read(authRepositoryProvider).elevate(masterPassword);
    state = SignedIn(result.user);
    return result.mustChangeMasterPassword;
  }

  Future<void> changeMasterPassword(String newMasterPassword) async {
    final repo = ref.read(authRepositoryProvider);
    await repo.changeMasterPassword(newMasterPassword);
    final user = _user;
    if (user != null) {
      final updated = user.copyWith(mustChangeMasterPassword: false);
      await repo.cacheUser(updated);
      state = SignedIn(updated);
    }
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const SignedOut();
  }

  /// Vuelve a pedir la cuenta al servidor (p. ej. un admin la aprobó, la deshabilitó o le
  /// quitó el rol). Si el servidor ya no acepta la sesión, el cliente HTTP la cierra.
  Future<void> revalidate() async {
    if (state is! SignedIn) return;
    final repo = ref.read(authRepositoryProvider);
    try {
      final user = await repo.me();
      await repo.cacheUser(user);
      if (state is SignedIn) state = SignedIn(user);
    } on ApiException catch (e) {
      if (!e.isNetwork && state is SignedIn) {
        await repo.clearSession();
        state = SignedOut(message: e.message);
      }
    }
  }

  /// Lo llama el cliente HTTP cuando el servidor rechaza la sesión.
  void sessionExpired() {
    if (state is SignedIn) {
      ref.read(authRepositoryProvider).clearSession();
      state = const SignedOut(message: 'Tu sesión expiró o fue cerrada. Inicia sesión de nuevo.');
    }
  }

  AppUser? get _user {
    final s = state;
    return s is SignedIn ? s.user : null;
  }
}
