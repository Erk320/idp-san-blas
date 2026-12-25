import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idp_san_blas/core/network/api_exception.dart';

import 'support/fakes.dart';

Future<void> openSong(WidgetTester tester, String title) async {
  await tapOn(tester, find.widgetWithText(ListTile, title));
  expect(find.byKey(const Key('key_header')), findsOneWidget);
}

String keyHeaderText(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('key_header'))).data!;

void main() {
  group('Inicio', () {
    testWidgets('lista todas las alabanzas con su tono', (tester) async {
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser));
      expect(find.widgetWithText(ListTile, 'Alabad'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Cuán grande es Él'), findsOneWidget);
      expect(find.text('Tradicional · adoración · lenta'), findsOneWidget);
      expect(find.text('Bb'), findsOneWidget);
      expect(find.byKey(const Key('add_song')), findsNothing, reason: 'solo admin');
    });

    testWidgets('busca por fragmento de letra sin tildes, en el teléfono', (tester) async {
      final songs = FakeSongsRepository();
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser), songs: songs);

      await tester.enterText(find.byKey(const Key('song_search')), 'corazon entona');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(songs.calls.where((c) => c.startsWith('list')), isEmpty, reason: 'sin pedir al servidor');
      expect(find.widgetWithText(ListTile, 'Cuán grande es Él'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Alabad'), findsNothing);

      await tester.enterText(find.byKey(const Key('song_search')), 'no existe');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('No se encontraron alabanzas.'), findsOneWidget);
      await tapOn(tester, find.text('Quitar filtros'));
      expect(find.widgetWithText(ListTile, 'Alabad'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Cuán grande es Él'), findsOneWidget);
    });

    testWidgets('filtra por etiqueta y por tono con chips', (tester) async {
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser));
      await tapOn(tester, find.widgetWithText(FilterChip, 'rápida'));
      expect(find.widgetWithText(ListTile, 'Alabad'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Cuán grande es Él'), findsNothing);

      await tapOn(tester, find.widgetWithText(FilterChip, 'rápida'));
      await tester.scrollUntilVisible(
        find.widgetWithText(FilterChip, 'Tono G'),
        100,
        scrollable: find.descendant(
          of: find.ancestor(of: find.byType(FilterChip).first, matching: find.byType(ListView)),
          matching: find.byType(Scrollable),
        ),
      );
      await tapOn(tester, find.widgetWithText(FilterChip, 'Tono G'));
      expect(find.widgetWithText(ListTile, 'Cuán grande es Él'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Alabad'), findsNothing);
    });

    testWidgets('sin conexión muestra el error y permite reintentar', (tester) async {
      final songs = FakeSongsRepository()
        ..failWith = const ApiException(ApiException.sinConexion, 'Sin conexión con el servidor.');
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser), songs: songs);
      expect(find.text('Sin conexión con el servidor.'), findsOneWidget);
      expect(find.byKey(const Key('offline_banner')), findsOneWidget);

      songs.failWith = null;
      await tapOn(tester, find.text('Reintentar').first);
      expect(find.widgetWithText(ListTile, 'Alabad'), findsOneWidget);
      expect(find.byKey(const Key('offline_banner')), findsNothing);
    });

    testWidgets('biblioteca vacía', (tester) async {
      await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin),
          songs: FakeSongsRepository([]));
      expect(find.text('Aún no hay alabanzas. Agrega la primera con el botón +.'), findsOneWidget);
    });
  });

  group('Alabanza', () {
    testWidgets('muestra acordes sobre la letra y secciones', (tester) async {
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser));
      await openSong(tester, 'Cuán grande es Él');
      expect(keyHeaderText(tester), 'Tono: G (original)');
      expect(find.text('Tradicional · 72 BPM · 4/4'), findsOneWidget);
      expect(find.text('ESTROFA'), findsOneWidget);
      expect(find.text('CORO'), findsOneWidget);
      expect(find.text('D/F# '), findsOneWidget);
      expect(find.text('templar '), findsOneWidget, reason: 'sílaba bajo el acorde C');
      expect(find.byKey(const Key('edit_song')), findsNothing, reason: 'solo admin');
    });

    testWidgets('cambia el tono personal y lo recuerda en el teléfono', (tester) async {
      final db = await pumpApp(tester, FakeAuthRepository(signedInAs: testUser));
      await openSong(tester, 'Cuán grande es Él');

      await tapOn(tester, find.byKey(const Key('key_up')));
      await tapOn(tester, find.byKey(const Key('key_up')));
      expect(keyHeaderText(tester), 'Tono: A (original G, +2)');
      expect(find.text('E/G# '), findsOneWidget);
      expect(find.text('D '), findsOneWidget, reason: 'C sube a D');
      expect(await tester.runAsync(() => db.personalSemitones(testUser.id, 's1')), 2);

      await tapOn(tester, find.widgetWithText(ChoiceChip, 'F'));
      expect(keyHeaderText(tester), 'Tono: F (original G, -2)');
      expect(find.text('Bb '), findsOneWidget, reason: 'F usa bemoles');
      expect(find.text('C/E '), findsOneWidget);

      await tapOn(tester, find.text('Original'));
      expect(keyHeaderText(tester), 'Tono: G (original)');
      expect(await tester.runAsync(() => db.personalSemitones(testUser.id, 's1')), 0);

      await tapOn(tester, find.byKey(const Key('key_down')));
      // Al volver a abrir la alabanza conserva el ajuste.
      await tapOn(tester, find.byType(BackButton));
      await openSong(tester, 'Cuán grande es Él');
      expect(keyHeaderText(tester), 'Tono: F# (original G, -1)');
    });

    testWidgets('vista solo letra y tamaño de letra', (tester) async {
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser));
      await openSong(tester, 'Cuán grande es Él');
      final before = tester.getSize(find.text('templar ')).height;

      await tapOn(tester, find.byTooltip('Letra más grande'));
      expect(tester.getSize(find.text('templar ')).height, greaterThan(before));

      await tapOn(tester, find.byKey(const Key('toggle_chords')));
      expect(find.text('D/F# '), findsNothing);
      expect(find.text('Señor mi Dios, al contemplar los cielos'), findsOneWidget);
    });

    testWidgets('Mis notas: agregar, editar y borrar (solo en el teléfono)', (tester) async {
      final db = await pumpApp(tester, FakeAuthRepository(signedInAs: testUser));
      await openSong(tester, 'Cuán grande es Él');
      await tapOn(tester, find.text('Mis notas'));
      expect(find.text('Aún no tienes notas para esta alabanza.'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('note_input')), 'Entrar después del coro');
      await tester.pump();
      await tapOn(tester, find.byKey(const Key('note_save')));
      expect(find.text('Entrar después del coro'), findsOneWidget);
      expect(find.textContaining('@ana · '), findsOneWidget);
      final saved = (await tester
          .runAsync(() => db.watchNotes(userId: 'u1', targetType: 'song', targetId: 's1').first))!;
      expect(saved.single.body, 'Entrar después del coro');

      await tapOn(tester, find.byTooltip('Opciones de la nota'));
      await tapOn(tester, find.text('Editar'));
      await tester.enterText(find.byType(TextFormField).last, 'Entrar en el 2.º coro');
      await tapOn(tester, find.byKey(const Key('form_dialog_submit')));
      expect(find.text('Entrar en el 2.º coro'), findsOneWidget);

      await tapOn(tester, find.byTooltip('Opciones de la nota'));
      await tapOn(tester, find.text('Borrar'));
      await tapOn(tester, find.widgetWithText(FilledButton, 'Borrar'));
      expect(find.text('Aún no tienes notas para esta alabanza.'), findsOneWidget);
    });

    testWidgets('las notas de otro usuario del teléfono no se ven', (tester) async {
      final db = await pumpApp(tester, FakeAuthRepository(signedInAs: testUser));
      await tester.runAsync(() => db.addNote(
          userId: 'otro', username: 'beto', targetType: 'song', targetId: 's1', body: 'De Beto'));
      await openSong(tester, 'Cuán grande es Él');
      await tapOn(tester, find.text('Mis notas'));
      expect(find.text('De Beto'), findsNothing);
    });

    testWidgets('alabanza quitada en otro teléfono desaparece con el aviso en vivo', (tester) async {
      final songs = FakeSongsRepository();
      final realtime = FakeRealtimeSource();
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser),
          songs: songs, realtime: realtime);
      expect(find.widgetWithText(ListTile, 'Alabad'), findsOneWidget);
      songs.songs.removeWhere((s) => s.id == 's2');
      realtime.emit('sync', {'entity': 'song'});
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Alabad'), findsNothing);
    });
  });

  group('Admin', () {
    testWidgets('agrega una alabanza importando acordes sobre la letra', (tester) async {
      final songs = FakeSongsRepository();
      await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin), songs: songs);
      await tapOn(tester, find.byKey(const Key('add_song')));
      expect(find.text('Nueva alabanza'), findsOneWidget);

      // Sin datos no deja guardar.
      await tapOn(tester, find.byKey(const Key('song_save')));
      expect(find.text('El título es obligatorio.'), findsOneWidget);
      expect(find.text('Elige el tono.'), findsOneWidget);
      expect(songs.calls.where((c) => c.startsWith('create')), isEmpty);

      await tester.enterText(find.byKey(const Key('song_title')), 'Santo');
      await tester.enterText(find.byKey(const Key('song_bpm')), '500');
      await tester.enterText(find.byKey(const Key('song_tags')), 'Adoración, lenta');
      await tapOn(tester, find.byKey(const Key('song_key')));
      await tapOn(tester, find.text('D').last);

      await tapOn(tester, find.byKey(const Key('song_import')));
      await tester.enterText(
          find.byKey(const Key('import_input')), 'Coro:\nD      A\nSanto, santo');
      await tapOn(tester, find.byKey(const Key('form_dialog_submit')));
      expect(
        find.text('{start_of_chorus: Coro}\n[D]Santo, [A]santo\n{end_of_chorus}'),
        findsOneWidget,
      );

      await tapOn(tester, find.text('Vista previa'));
      expect(find.text('A '), findsOneWidget);
      await tapOn(tester, find.byKey(const Key('song_save')));
      expect(find.text('Entre 20 y 300.'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('song_bpm')), '');
      await tapOn(tester, find.byKey(const Key('song_save')));

      expect(songs.calls, contains('create:Santo'));
      expect(songs.songs.last.tags, ['adoración', 'lenta']);
      expect(songs.songs.last.originalKey, 'D');
      expect(keyHeaderText(tester), 'Tono: D (original)');
      expect(find.text('Santo'), findsWidgets);

      // Al volver, la lista ya la incluye.
      await tapOn(tester, find.byType(BackButton));
      expect(find.widgetWithText(ListTile, 'Santo'), findsOneWidget);
    });

    testWidgets('edita y quita una alabanza', (tester) async {
      final songs = FakeSongsRepository();
      await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin), songs: songs);
      await openSong(tester, 'Alabad');

      await tapOn(tester, find.byKey(const Key('edit_song')));
      expect(find.text('Editar alabanza'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('song_title')), 'Alabad a Dios');
      await tapOn(tester, find.byKey(const Key('song_save')));
      expect(songs.calls, contains('update:s2'));
      expect(find.text('Alabad a Dios'), findsOneWidget);

      await tapOn(tester, find.byKey(const Key('song_menu')));
      await tapOn(tester, find.text('Quitar alabanza'));
      await tapOn(tester, find.widgetWithText(FilledButton, 'Quitar'));
      expect(songs.calls, contains('delete:s2'));
      expect(find.text('Alabanza quitada.'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Alabad a Dios'), findsNothing);
    });

    testWidgets('salir del editor con cambios pide confirmación', (tester) async {
      await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin));
      await tapOn(tester, find.byKey(const Key('add_song')));
      await tester.enterText(find.byKey(const Key('song_title')), 'Borrador');
      await tester.pump();

      await tapOn(tester, find.byType(BackButton));
      expect(find.text('Descartar cambios'), findsOneWidget);
      await tapOn(tester, find.text('Cancelar'));
      expect(find.text('Nueva alabanza'), findsOneWidget);

      await tapOn(tester, find.byType(BackButton));
      await tapOn(tester, find.widgetWithText(FilledButton, 'Descartar'));
      expect(find.byKey(const Key('song_search')), findsOneWidget);
    });

    testWidgets('el error de la API se muestra en el editor', (tester) async {
      final songs = FakeSongsRepository();
      await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin), songs: songs);
      await openSong(tester, 'Alabad');
      await tapOn(tester, find.byKey(const Key('edit_song')));
      songs.failWith = const ApiException('PROHIBIDO', 'Solo un administrador puede hacer esto.');
      await tapOn(tester, find.byKey(const Key('song_save')));
      expect(find.text('Solo un administrador puede hacer esto.'), findsOneWidget);
    });
  });
}
