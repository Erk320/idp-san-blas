import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idp_san_blas/features/songs/data/song.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

/// Una alabanza larga para que haya algo que desplazar.
final longSong = Song(
  id: 's1',
  title: 'Cuán grande es Él',
  originalKey: 'G',
  tags: const [],
  content: [
    for (var i = 1; i <= 40; i++) '[G]Línea número $i de la can[C]ción',
  ].join('\n'),
);

Future<void> openSong(WidgetTester tester) async {
  final song = find.widgetWithText(ListTile, 'Cuán grande es Él');
  await tester.scrollUntilVisible(song, 100, scrollable: find.byType(Scrollable).last);
  await tapOn(tester, song);
}

double sheetOffset(WidgetTester tester) => tester
    .state<ScrollableState>(
      find.descendant(of: find.byKey(const Key('song_sheet')), matching: find.byType(Scrollable)),
    )
    .position
    .pixels;

void main() {
  group('Modo escenario', () {
    testWidgets('desde una alabanza: pantalla completa, encendida y con auto-scroll',
        (tester) async {
      final awake = FakeScreenAwake();
      await pumpApp(
        tester,
        FakeAuthRepository(signedInAs: testUser),
        songs: FakeSongsRepository([longSong, otherSong]),
        awake: awake,
      );
      await openSong(tester);
      expect(awake.on, isFalse);

      await tapOn(tester, find.byKey(const Key('song_stage')));
      expect(awake.on, isTrue, reason: 'la pantalla no se apaga en el escenario');
      expect(find.byType(NavigationBar), findsNothing, reason: 'cubre la barra de navegación');
      expect(find.byKey(const Key('key_up')), findsNothing, reason: 'sin controles de tono');
      expect(find.byKey(const Key('stage_toggle')), findsNothing);

      // Auto-scroll: avanza solo y se detiene al pausar.
      expect(sheetOffset(tester), 0);
      await tester.tap(find.byKey(const Key('stage_play')));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final moved = sheetOffset(tester);
      expect(moved, greaterThan(30));
      await tester.tap(find.byKey(const Key('stage_play')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      expect(sheetOffset(tester), moved, reason: 'en pausa no se mueve');

      // Velocidad y tamaño de letra se recuerdan.
      await tapOn(tester, find.byKey(const Key('stage_faster')));
      expect(find.text('Vel. 4'), findsOneWidget);
      await tapOn(tester, find.byKey(const Key('stage_text_bigger')));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('stage_speed'), 4);
      expect(prefs.getDouble('stage_font_size'), 32);

      await tapOn(tester, find.byType(BackButton));
      expect(awake.on, isFalse, reason: 'al salir la pantalla vuelve a apagarse sola');
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets('al llegar al final el auto-scroll se detiene', (tester) async {
      await pumpApp(
        tester,
        FakeAuthRepository(signedInAs: testUser),
        songs: FakeSongsRepository([longSong, otherSong]),
        prefs: {'stage_speed': 10},
      );
      await openSong(tester);
      await tapOn(tester, find.byKey(const Key('song_stage')));
      await tester.tap(find.byKey(const Key('stage_play')));
      for (var i = 0; i < 120; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      final position = tester
          .state<ScrollableState>(find.descendant(
            of: find.byKey(const Key('song_sheet')),
            matching: find.byType(Scrollable),
          ))
          .position;
      expect(position.pixels, position.maxScrollExtent);
      expect(find.byIcon(Icons.play_arrow), findsOneWidget, reason: 'vuelve a mostrar Desplazar');
    });

    testWidgets('al tocar un setlist se activa y se recuerda; desliza en modo escenario',
        (tester) async {
      final awake = FakeScreenAwake();
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser), awake: awake);
      await tapOn(tester, find.widgetWithText(NavigationDestination, 'Setlists'));
      await tapOn(tester, find.text('Culto dom 13 dic'));
      await tapOn(tester, find.byKey(const Key('play_setlist')));
      expect(awake.on, isTrue);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byKey(const Key('stage_play')), findsNothing);
      expect(find.byKey(const Key('key_up')), findsOneWidget);

      await tapOn(tester, find.byKey(const Key('stage_toggle')));
      expect(find.byKey(const Key('stage_play')), findsOneWidget);
      expect(find.byKey(const Key('key_up')), findsNothing);
      expect(find.text('Tono: A (asignado; original G)'), findsOneWidget,
          reason: 'el tono asignado sigue a la vista');
      expect((await SharedPreferences.getInstance()).getBool('stage_enabled'), isTrue);

      await tapOn(tester, find.byKey(const Key('player_next')));
      expect(tester.widget<Text>(find.byKey(const Key('player_title'))).data, '2/2 · Alabad');
      expect(find.byKey(const Key('stage_play')), findsOneWidget);

      await tapOn(tester, find.byType(BackButton));
      expect(awake.on, isFalse);
    });

    testWidgets('en horizontal los controles caben y no hay recortes', (tester) async {
      tester.view.physicalSize = const Size(844, 390);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(left: 44, right: 44, bottom: 21);
      addTearDown(tester.view.reset);
      await pumpApp(
        tester,
        FakeAuthRepository(signedInAs: testUser),
        songs: FakeSongsRepository([longSong, otherSong]),
      );
      await openSong(tester);
      await tapOn(tester, find.byKey(const Key('song_stage')));

      for (final key in ['stage_play', 'stage_faster', 'stage_text_bigger']) {
        final rect = tester.getRect(find.byKey(Key(key)));
        expect(rect.bottom, lessThanOrEqualTo(390 - 21), reason: '$key fuera de la zona segura');
        expect(rect.left, greaterThanOrEqualTo(44), reason: key);
        expect(rect.right, lessThanOrEqualTo(844 - 44), reason: key);
      }
      expect(tester.takeException(), isNull);
    });
  });
}
