import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idp_san_blas/app.dart';
import 'package:idp_san_blas/core/network/api_exception.dart';
import 'package:idp_san_blas/core/database/local_database.dart';
import 'package:idp_san_blas/core/dates.dart';
import 'package:idp_san_blas/core/providers.dart';
import 'package:idp_san_blas/core/screen_awake.dart';
import 'package:idp_san_blas/core/update/app_update.dart';
import 'package:idp_san_blas/core/widgets/link_opener.dart';
import 'package:idp_san_blas/features/auth/data/app_user.dart';
import 'package:idp_san_blas/features/announcements/announcements_providers.dart';
import 'package:idp_san_blas/features/auth/data/auth_repository.dart';
import 'package:idp_san_blas/features/comments/comments_providers.dart';
import 'package:idp_san_blas/core/realtime/realtime_controller.dart';
import 'package:idp_san_blas/core/sync/team_data_controller.dart';
import 'package:idp_san_blas/features/setlists/planning_providers.dart';
import 'package:idp_san_blas/features/songs/data/song.dart';
import 'package:idp_san_blas/features/songs/data/songs_repository.dart';
import 'package:idp_san_blas/features/songs/songs_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:idp_san_blas/features/admin/admin_providers.dart';

import 'fake_admin.dart';
import 'fake_communication.dart';
import 'fake_planning.dart';
import 'fake_sync.dart';

export 'fake_admin.dart';
export 'fake_communication.dart';
export 'fake_planning.dart';
export 'fake_sync.dart';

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

  /// Código que generó un admin para restablecer la contraseña de `ana`.
  String? resetCode;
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
      status: 'pending',
    );
  }

  /// Si se asigna, `me()` falla así (p. ej. sesión revocada al deshabilitar la cuenta).
  ApiException? meFailsWith;

  /// Lo que hace un admin desde su teléfono: aprobar la cuenta pendiente.
  void approveCurrent() => _user = _user!.copyWith(status: 'active');

  @override
  Future<void> requestPasswordReset(String username) async {
    calls.add('resetRequest:$username');
  }

  @override
  Future<AppUser> confirmPasswordReset(String username, String code, String newPassword) async {
    calls.add('resetConfirm:$username');
    final normalized = code.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
    if (username != testUser.username ||
        resetCode == null ||
        normalized != resetCode!.replaceAll('-', '')) {
      throw const ApiException(
        'CODIGO_INVALIDO',
        'El código no es correcto o ya venció. Pide uno nuevo a un administrador.',
      );
    }
    resetCode = null;
    password = newPassword;
    return _user = testUser;
  }

  /// Si se asigna, `me()` espera a que se complete (servidor dormido despertando).
  Completer<void>? meGate;

  @override
  Future<AppUser> me() async {
    calls.add('me');
    await meGate?.future;
    if (meFailsWith != null) throw meFailsWith!;
    return _user!;
  }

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
    _user = _user!.copyWith(
      role: 'admin',
      status: 'active',
      mustChangeMasterPassword: masterMustChange,
    );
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

const testAdmin = AppUser(
  id: 'a1',
  username: 'pastor',
  displayName: 'Pastor Juan',
  avatarKey: 'dove_white',
  role: 'admin',
);

const sampleSong = Song(
  id: 's1',
  title: 'Cuán grande es Él',
  author: 'Tradicional',
  originalKey: 'G',
  bpm: 72,
  timeSignature: '4/4',
  tags: ['adoración', 'lenta'],
  content: '{start_of_verse: Estrofa}\n[G]Señor mi Dios, al con[C]templar los [G]cielos\n'
      '{end_of_verse}\n\n{start_of_chorus}\n[G]Mi corazón en[D/F#]tona la can[G]ción\n'
      '{end_of_chorus}',
);

const otherSong = Song(
  id: 's2',
  title: 'Alabad',
  originalKey: 'Bb',
  tags: ['rápida'],
  content: '[Bb]Alabad al Se[F]ñor',
);

/// Biblioteca de alabanzas en memoria; imita la búsqueda de la API.
class FakeSongsRepository implements SongsRepository {
  FakeSongsRepository([List<Song>? songs])
      : songs = [
          ...(songs ?? [sampleSong, otherSong])
        ];

  final List<Song> songs;
  final calls = <String>[];
  ApiException? failWith;
  var _nextId = 100;

  static String _plain(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'\[[^\]]*\]'), '')
      .replaceAll(RegExp('[áà]'), 'a')
      .replaceAll(RegExp('[éè]'), 'e')
      .replaceAll(RegExp('[íì]'), 'i')
      .replaceAll(RegExp('[óò]'), 'o')
      .replaceAll(RegExp('[úùü]'), 'u')
      .replaceAll('ñ', 'n');

  void _check() {
    if (failWith != null) throw failWith!;
  }

  @override
  Future<List<SongSummary>> list([SongQuery query = const SongQuery()]) async {
    calls.add('list:${query.q}');
    _check();
    final q = _plain(query.q.trim());
    return [
      for (final s in [...songs]..sort((a, b) => a.title.compareTo(b.title)))
        if ((q.isEmpty || _plain('${s.title} ${s.author ?? ''} ${s.content}').contains(q)) &&
            (query.tag == null || s.tags.contains(query.tag)) &&
            (query.key == null || s.originalKey == query.key))
          s,
    ];
  }

  @override
  Future<Song> get(String id) async {
    _check();
    return songs.firstWhere(
      (s) => s.id == id,
      orElse: () => throw const ApiException(
        'ALABANZA_NO_ENCONTRADA',
        'La alabanza no existe o fue quitada.',
      ),
    );
  }

  Song _build(String id, SongInput i) => Song(
        id: id,
        title: i.title,
        author: i.author,
        originalKey: i.originalKey,
        bpm: i.bpm,
        timeSignature: i.timeSignature,
        tags: i.tags,
        referenceUrl: i.referenceUrl,
        content: i.content,
      );

  @override
  Future<Song> create(SongInput input) async {
    calls.add('create:${input.title}');
    _check();
    final song = _build('s${_nextId++}', input);
    songs.add(song);
    return song;
  }

  @override
  Future<Song> update(String id, SongInput input) async {
    calls.add('update:$id');
    _check();
    final song = _build(id, input);
    songs[songs.indexWhere((s) => s.id == id)] = song;
    return song;
  }

  @override
  Future<void> delete(String id) async {
    calls.add('delete:$id');
    _check();
    songs.removeWhere((s) => s.id == id);
  }
}

/// Monta la app completa con repositorios falsos y SQLite en memoria.
/// Registra si la pantalla debería quedarse encendida (sin tocar el plugin).
class FakeScreenAwake implements ScreenAwake {
  bool on = false;

  @override
  Future<void> keepOn(bool on) async => this.on = on;
}

/// Releases de GitHub en memoria: sin red en las pruebas.
class FakeReleaseSource implements ReleaseSource {
  FakeReleaseSource([this.release]);

  AppRelease? release;
  Object? failWith;
  var calls = 0;

  @override
  Future<AppRelease?> latest() async {
    calls++;
    if (failWith != null) throw failWith!;
    return release;
  }
}

Future<LocalDatabase> pumpApp(
  WidgetTester tester,
  FakeAuthRepository repo, {
  FakeSongsRepository? songs,
  FakePlanningRepository? planning,
  FakeCommunicationRepository? communication,
  FakeRealtimeSource? realtime,
  FakeAdminRepository? admin,
  FakeSyncRepository? sync,
  FakeScreenAwake? awake,
  List<Uri>? openedLinks,
  String appVersion = '',
  FakeReleaseSource? releases,
  LocalDatabase? database,
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sharedPrefs = await SharedPreferences.getInstance();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final db = database ?? LocalDatabase(NativeDatabase.memory());
  final songsRepo = songs ?? FakeSongsRepository();
  final planningRepo = planning ?? FakePlanningRepository();
  addTearDown(() async {
    // Desmonta la app antes de cerrar la base para cancelar sus consultas activas.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1)); // timers de drift al cancelar consultas
    // Cerrar la base necesita E/S real, fuera del reloj simulado de la prueba.
    await tester.runAsync(db.close);
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPrefs),
        authRepositoryProvider.overrideWithValue(repo),
        songsRepositoryProvider.overrideWithValue(songsRepo),
        planningRepositoryProvider.overrideWithValue(planningRepo),
        syncRepositoryProvider
            .overrideWithValue(sync ?? FakeSyncRepository(songsRepo, planningRepo)),
        todayProvider.overrideWithValue(testToday),
        localDatabaseProvider.overrideWithValue(db),
        communicationRepositoryProvider
            .overrideWithValue(communication ?? FakeCommunicationRepository()),
        realtimeSourceProvider.overrideWithValue(realtime ?? FakeRealtimeSource()),
        pulseAnimationsProvider.overrideWithValue(false),
        adminRepositoryProvider.overrideWithValue(admin ?? FakeAdminRepository()),
        screenAwakeProvider.overrideWithValue(awake ?? FakeScreenAwake()),
        appVersionProvider.overrideWithValue(appVersion),
        releaseSourceProvider.overrideWithValue(releases ?? FakeReleaseSource()),
        linkOpenerProvider.overrideWithValue((uri) async {
          openedLinks?.add(uri);
          return true;
        }),
      ],
      child: const IdpApp(),
    ),
  );
  await tester.pumpAndSettle();
  return db;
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
