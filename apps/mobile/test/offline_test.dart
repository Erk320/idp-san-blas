import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idp_san_blas/core/database/local_database.dart';
import 'package:idp_san_blas/core/sync/search.dart';
import 'package:idp_san_blas/core/sync/team_data.dart';
import 'package:idp_san_blas/features/calendar/data/calendar_event.dart';
import 'package:idp_san_blas/features/setlists/data/setlist.dart';
import 'package:idp_san_blas/features/songs/data/song.dart';

import 'support/fakes.dart';

/// Caché como la dejó una sincronización anterior (con señal).
Future<LocalDatabase> cachedDatabase() async {
  final db = LocalDatabase(NativeDatabase.memory());
  final snap = FakePlanningRepository().snapshot();
  await db.writeCache(CacheWrite(
    full: true,
    lastSync: DateTime.utc(2026, 12, 9, 21, 30).toIso8601String(),
    songs: {for (final s in FakeSongsRepository().songs) s.id: jsonEncode(s.toJson())},
    setlists: {for (final s in snap.setlists) s.id: jsonEncode(s.toJson())},
    events: {for (final e in snap.events) e.id: jsonEncode(e.toJson())},
  ));
  return db;
}

void main() {
  testWidgets('en modo avión abre y muestra el próximo setlist (criterio de la fase)',
      (tester) async {
    final db = await tester.runAsync(cachedDatabase);
    final songs = FakeSongsRepository();
    final planning = FakePlanningRepository();
    final sync = FakeSyncRepository(songs, planning)..offline = true;
    await pumpApp(
      tester,
      FakeAuthRepository(signedInAs: testUser),
      songs: songs,
      planning: planning,
      sync: sync,
      database: db,
      realtime: FakeRealtimeSource()..offline = true,
    );

    expect(find.byKey(const Key('offline_banner')), findsOneWidget);
    expect(find.textContaining('mostrando lo guardado'), findsOneWidget);
    expect(find.textContaining('Culto dominical · Culto dom 13 dic'), findsOneWidget);

    await tapOn(tester, find.byKey(const Key('next_service')));
    expect(find.text('Cuán grande es Él'), findsOneWidget);
    await tapOn(tester, find.byKey(const Key('play_setlist')));
    expect(
      (tester.widget<Text>(find.byKey(const Key('player_title')))).data,
      '1/2 · Cuán grande es Él',
    );
    expect(find.text('D '), findsWidgets, reason: 'la letra con acordes, en el tono asignado');
    expect(planning.calls, isEmpty, reason: 'todo salió de la caché');
    expect(songs.calls, isEmpty);
  });

  testWidgets('sin caché y sin señal explica que hace falta conexión', (tester) async {
    final songs = FakeSongsRepository();
    final planning = FakePlanningRepository();
    await pumpApp(
      tester,
      FakeAuthRepository(signedInAs: testUser),
      songs: songs,
      planning: planning,
      sync: FakeSyncRepository(songs, planning)..offline = true,
    );
    expect(find.text('No se pudo conectar con el servidor.'), findsWidgets);
  });

  testWidgets('al volver la señal se actualiza solo y el aviso desaparece', (tester) async {
    final db = await tester.runAsync(cachedDatabase);
    final songs = FakeSongsRepository();
    final planning = FakePlanningRepository();
    final sync = FakeSyncRepository(songs, planning)..offline = true;
    final realtime = FakeRealtimeSource()..offline = true;
    await pumpApp(tester, FakeAuthRepository(signedInAs: testUser),
        songs: songs, planning: planning, sync: sync, database: db, realtime: realtime);
    expect(find.byKey(const Key('offline_banner')), findsOneWidget);

    songs.songs.add(const Song(id: 's9', title: 'Nueva del domingo', originalKey: 'C', content: '[C]Hola'));
    sync.offline = false;
    realtime.offline = false;
    await tester.pump(const Duration(seconds: 2)); // reintento de la conexión en vivo
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('offline_banner')), findsNothing);
    expect(find.widgetWithText(ListTile, 'Nueva del domingo'), findsOneWidget);
  });

  group('caché del equipo', () {
    final data = TeamData(
      songs: {for (final s in FakeSongsRepository().songs) s.id: s},
      setlists: {for (final s in FakePlanningRepository().snapshot().setlists) s.id: s},
      events: {for (final e in FakePlanningRepository().snapshot().events) e.id: e},
    );

    test('busca en título, autor y letra sin acordes ni tildes', () {
      expect(data.searchSongs('CORAZON entona').map((s) => s.id), ['s1']);
      expect(data.searchSongs('tradicional').map((s) => s.id), ['s1']);
      expect(data.searchSongs('estrofa'), isEmpty, reason: 'las directivas no cuentan');
      expect(data.searchSongs('').map((s) => s.title), ['Alabad', 'Cuán grande es Él']);
      expect(normalizeForSearch('  Él   Señor '), 'el senor');
    });

    test('arma setlists y eventos con lo último de cada parte', () {
      // La alabanza s2 se quitó de la biblioteca y el setlist se renombró.
      final r = SyncResult(
        serverTime: DateTime.utc(2026, 12, 11),
        full: false,
        deletedSongIds: const ['s2'],
        setlists: [
          Setlist(
            id: 'sl1',
            name: 'Domingo renombrado',
            items: data.setlists['sl1']!.items,
          ),
        ],
        events: const [
          CalendarEvent(id: 'e3', date: '2026-12-20', title: 'Culto', setlist: null),
        ],
      );
      final next = data.apply(r);
      final sl = next.setlist('sl1')!;
      expect(sl.items.map((i) => i.song.deleted), [false, true]);
      expect(sl.events.map((e) => e.date), ['2026-12-13']);
      final events = next.eventsBetween(DateTime(2026, 12, 1), DateTime(2026, 12, 31));
      expect(events.map((e) => e.id), ['e1', 'e2', 'e3']);
      expect(events.first.setlist!.name, 'Domingo renombrado');
      expect(next.lastSync, DateTime.utc(2026, 12, 11));

      final gone = next.apply(SyncResult(
        serverTime: DateTime.utc(2026, 12, 12),
        full: false,
        deletedSetlistIds: const ['sl1'],
      ));
      expect(gone.eventsBetween(DateTime(2026, 12, 13), DateTime(2026, 12, 13)).single.setlist,
          isNull);
    });
  });
}
