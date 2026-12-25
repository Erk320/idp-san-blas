import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/auth_controller.dart';
import '../../features/calendar/data/calendar_event.dart';
import '../../features/setlists/data/setlist.dart';
import '../../features/songs/data/song.dart';
import '../database/local_database.dart';
import '../network/api_exception.dart';
import '../providers.dart';
import '../realtime/realtime_controller.dart';
import 'sync_repository.dart';
import 'team_data.dart';

final syncRepositoryProvider = Provider<SyncRepository>(
  (ref) => HttpSyncRepository(ref.watch(dioProvider)),
);

/// Estado de la última sincronización (para el aviso "Sin conexión").
class SyncStatus {
  const SyncStatus({this.offline = false, this.lastSync});

  /// La última sincronización falló por falta de señal o servidor dormido.
  final bool offline;
  final DateTime? lastSync;
}

final syncStatusProvider = StateProvider<SyncStatus>((ref) => const SyncStatus());

/// Datos del equipo: primero lo guardado en el teléfono (al instante, también sin señal);
/// luego se actualizan con `GET /sync` al entrar, al reconectar, con el aviso en vivo `sync`,
/// al deslizar para recargar y tras cada cambio.
final teamDataProvider =
    AsyncNotifierProvider<TeamDataController, TeamData>(TeamDataController.new);

class TeamDataController extends AsyncNotifier<TeamData> {
  Future<void>? _running;
  var _again = false;

  /// Cambia en cada `build` (p. ej. al cerrar sesión): una sincronización vieja no escribe.
  var _generation = 0;
  DateTime? _lastOk;

  LocalDatabase get _db => ref.read(localDatabaseProvider);

  @override
  Future<TeamData> build() async {
    final session = ref.watch(authControllerProvider.select(_sessionKey));
    _running = null;
    _again = false;
    final generation = ++_generation;
    if (session == 'out') {
      await _db.clearCache();
      ref.read(syncStatusProvider.notifier).state = const SyncStatus();
      return TeamData();
    }
    if (session == null) return TeamData();

    final sub = ref.watch(realtimeProvider.notifier).events.listen((event) {
      if (event.type == 'sync') sync();
      // Al (re)conectar, salvo que se acabe de sincronizar.
      if (event.type == 'ready' &&
          (_lastOk == null || DateTime.now().difference(_lastOk!).inSeconds > 5)) {
        sync();
      }
    });
    ref.onDispose(sub.cancel);

    final stored = await _load();
    if (stored.lastSync == null) {
      // Primera vez en este teléfono: hay que esperar los datos del servidor.
      final result = await _fetch(null);
      if (generation != _generation) return stored;
      return _save(stored, result);
    }
    ref.read(syncStatusProvider.notifier).state = SyncStatus(lastSync: stored.lastSync);
    Future.microtask(sync);
    return stored;
  }

  /// `out` al cerrar sesión (se borra la caché); null mientras no hay una cuenta aprobada.
  static String? _sessionKey(AuthState s) => switch (s) {
        SignedOut() => 'out',
        SignedIn(:final user) when !user.isPending => 'in:${user.id}',
        _ => null,
      };

  /// Sincroniza ahora. Si ya hay una en curso, se hace otra al terminar.
  Future<void> sync() {
    if (!state.hasValue) {
      // Primera carga en curso: esperarla. Si falló (sin señal), reintentarla.
      if (state.hasError && !state.isLoading) ref.invalidateSelf();
      return future.then((_) {}, onError: (_) {});
    }
    if (_running != null) {
      _again = true;
      return _running!;
    }
    return _running = _loop().whenComplete(() => _running = null);
  }

  Future<void> _loop() async {
    do {
      _again = false;
      final current = state.valueOrNull;
      if (current == null) return;
      final generation = _generation;
      try {
        final result = await _fetch(current.lastSync);
        // Si mientras tanto se cerró la sesión, no se guarda nada.
        if (generation != _generation) return;
        final saved = await _save(state.valueOrNull ?? current, result);
        if (generation != _generation) return;
        state = AsyncData(saved);
      } on ApiException {
        // Sin señal o error del servidor: se sigue mostrando lo guardado.
      }
    } while (_again);
  }

  Future<SyncResult> _fetch(DateTime? since) async {
    try {
      final result = await ref.read(syncRepositoryProvider).sync(since: since);
      _lastOk = DateTime.now();
      return result;
    } on ApiException catch (e) {
      if (e.isNetwork) {
        final previous = ref.read(syncStatusProvider);
        ref.read(syncStatusProvider.notifier).state =
            SyncStatus(offline: true, lastSync: previous.lastSync);
      }
      rethrow;
    }
  }

  Future<TeamData> _load() async {
    final c = await _db.readCache();
    Map<String, dynamic> decode(String s) => Map<String, dynamic>.from(jsonDecode(s) as Map);
    return TeamData(
      songs: {for (final s in c.songs.map((j) => Song.fromJson(decode(j)))) s.id: s},
      setlists: {for (final s in c.setlists.map((j) => Setlist.fromJson(decode(j)))) s.id: s},
      events: {for (final e in c.events.map((j) => CalendarEvent.fromJson(decode(j)))) e.id: e},
      lastSync: c.lastSync == null ? null : DateTime.parse(c.lastSync!),
    );
  }

  Future<TeamData> _save(TeamData current, SyncResult r) async {
    await _db.writeCache(CacheWrite(
      full: r.full,
      lastSync: r.serverTime.toUtc().toIso8601String(),
      songs: {for (final s in r.songs) s.id: jsonEncode(s.toJson())},
      setlists: {for (final s in r.setlists) s.id: jsonEncode(s.toJson())},
      events: {for (final e in r.events) e.id: jsonEncode(e.toJson())},
      deletedSongs: r.deletedSongIds,
      deletedSetlists: r.deletedSetlistIds,
      deletedEvents: r.deletedEventIds,
    ));
    ref.read(syncStatusProvider.notifier).state = SyncStatus(lastSync: r.serverTime);
    return current.apply(r);
  }
}

/// Deslizar para recargar o tras un cambio: sincroniza y espera.
Future<void> syncTeamData(WidgetRef ref) => ref.read(teamDataProvider.notifier).sync();
