import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/auth/auth_controller.dart';
import '../features/auth/data/auth_repository.dart';
import 'config.dart';
import 'database/local_database.dart';
import 'network/api_client.dart';
import 'storage/session_storage.dart';
import 'storage/token_store.dart';

/// Se sobrescribe en `main()` con la instancia ya cargada.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider no fue inicializado'),
);

final sessionStorageProvider = Provider<SessionStorage>((ref) => SecureSessionStorage());

final tokenStoreProvider = Provider<TokenStore>(
  (ref) => TokenStore(ref.watch(sessionStorageProvider)),
);

final dioProvider = Provider<Dio>(
  (ref) => createApiDio(
    baseUrl: ref.watch(apiBaseUrlProvider),
    tokens: ref.watch(tokenStoreProvider),
    onSessionExpired: () => ref.read(authControllerProvider.notifier).sessionExpired(),
  ),
);

/// SQLite del teléfono (notas locales, tono personal). Las pruebas usan una base en memoria.
final localDatabaseProvider = Provider<LocalDatabase>((ref) {
  final db = LocalDatabase.open();
  ref.onDispose(db.close);
  return db;
});

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => HttpAuthRepository(
    ref.watch(dioProvider),
    ref.watch(tokenStoreProvider),
    ref.watch(sessionStorageProvider),
  ),
);
