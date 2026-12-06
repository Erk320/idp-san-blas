import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

Future<void> openTab(WidgetTester tester, String label) =>
    tapOn(tester, find.widgetWithText(NavigationDestination, label));

String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

void main() {
  group('Setlists', () {
    testWidgets('lista con chip de fecha; los próximos primero', (tester) async {
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser));
      await openTab(tester, 'Setlists');
      expect(find.text('Culto dom 13 dic'), findsOneWidget);
      expect(find.text('dom 13 dic'), findsOneWidget);
      expect(find.text('2 alabanzas'), findsOneWidget);
      expect(find.text('Favoritas'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Culto dom 13 dic')).dy,
        lessThan(tester.getTopLeft(find.text('Favoritas')).dy),
      );
      expect(find.byKey(const Key('add_setlist')), findsNothing, reason: 'solo admin');
    });

    testWidgets('detalle con tonos asignados y vínculo al calendario', (tester) async {
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser));
      await openTab(tester, 'Setlists');
      await tapOn(tester, find.text('Culto dom 13 dic'));

      expect(find.text('A'), findsOneWidget, reason: 'tono asignado');
      expect(find.text('Original G · Inicio suave'), findsOneWidget);
      expect(find.text('Bb'), findsOneWidget);
      expect(find.byKey(const Key('edit_setlist')), findsNothing);

      // Ida y vuelta: setlist → día del calendario → setlist
      await tapOn(tester, find.textContaining('Ver en calendario'));
      expect(text(tester, const Key('month_label')), 'Diciembre 2026');
      expect(text(tester, const Key('day_sheet_title')), 'Domingo 13 de diciembre');
      expect(find.text('Culto dominical'), findsOneWidget);
      await tapOn(tester, find.text('Culto dom 13 dic · 2 alabanzas'));
      expect(find.byKey(const Key('play_setlist')), findsOneWidget);
    });

    testWidgets('tocar: tono asignado y deslizar a la siguiente', (tester) async {
      final db = await pumpApp(tester, FakeAuthRepository(signedInAs: testUser));
      await openTab(tester, 'Setlists');
      await tapOn(tester, find.text('Culto dom 13 dic'));
      await tapOn(tester, find.byKey(const Key('play_setlist')));

      expect(text(tester, const Key('player_title')), '1/2 · Cuán grande es Él');
      expect(text(tester, const Key('key_header')), 'Tono: A (asignado; original G)');
      expect(find.text('Inicio suave'), findsOneWidget);
      expect(find.text('D '), findsWidgets, reason: 'C sube a D en A');

      // El ajuste personal se suma al tono asignado.
      await tapOn(tester, find.byKey(const Key('key_up')));
      expect(text(tester, const Key('key_header')), 'Tono: Bb (asignado A, +1; original G)');
      expect(await tester.runAsync(() => db.personalSemitones(testUser.id, 's1')), 1);
      await tapOn(tester, find.text('Tono asignado'));
      expect(text(tester, const Key('key_header')), 'Tono: A (asignado; original G)');

      await tester.fling(find.byType(PageView), const Offset(-600, 0), 1500);
      await tester.pumpAndSettle();
      expect(text(tester, const Key('player_title')), '2/2 · Alabad');
      expect(text(tester, const Key('key_header')), 'Tono: Bb (original)');
    });
  });

  group('Calendario', () {
    testWidgets('mes con puntos, cambio de mes y hoja del día', (tester) async {
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser));
      await openTab(tester, 'Calendario');
      expect(text(tester, const Key('month_label')), 'Diciembre 2026');

      await tapOn(tester, find.byKey(const ValueKey('day_2026-12-17')));
      expect(text(tester, const Key('day_sheet_title')), 'Jueves 17 de diciembre');
      expect(find.text('Ensayo'), findsOneWidget);
      expect(find.text('Sin setlist'), findsOneWidget);
      expect(find.byKey(const Key('assign_setlist')), findsNothing, reason: 'solo admin');
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tapOn(tester, find.byKey(const Key('next_month')));
      expect(text(tester, const Key('month_label')), 'Enero 2027');
      await tapOn(tester, find.text('Hoy'));
      expect(text(tester, const Key('month_label')), 'Diciembre 2026');
    });

    testWidgets(
        'criterio de la fase: setlist creado desde un día aparece en Setlists con su fecha',
        (tester) async {
      final planning = FakePlanningRepository();
      await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin), planning: planning);
      await openTab(tester, 'Calendario');
      await tapOn(tester, find.byKey(const ValueKey('day_2026-12-20')));
      expect(find.text('No hay eventos este día.'), findsOneWidget);

      await tapOn(tester, find.byKey(const Key('assign_setlist')));
      expect(find.text('Culto dominical'), findsOneWidget, reason: 'título sugerido para domingo');
      await tester.enterText(find.byKey(const Key('new_setlist_name')), 'Santa Cena');
      await tapOn(tester, find.byKey(const Key('assign_submit')));
      expect(planning.calls, contains('createSetlist:Santa Cena:2026-12-20'));

      // Se abre el editor para agregar alabanzas y fijar su tono.
      await tapOn(tester, find.byKey(const Key('add_item')));
      await tapOn(tester, find.widgetWithText(ListTile, 'Cuán grande es Él'));
      await tapOn(tester, find.byKey(const ValueKey('item_key_0')));
      await tapOn(tester, find.text('D').last);
      await tapOn(tester, find.byKey(const Key('setlist_save')));
      expect(planning.calls, contains('items:sl100:s1@D'));
      expect(find.text('Setlist guardado.'), findsOneWidget);
      expect(find.textContaining('Ver en calendario · dom 20 dic'), findsOneWidget);

      await openTab(tester, 'Setlists');
      expect(find.text('Santa Cena'), findsOneWidget);
      expect(find.text('dom 20 dic'), findsOneWidget);
      expect(find.text('1 alabanza'), findsOneWidget);
    });

    testWidgets('asignar un setlist existente, quitarlo y agregar evento sin setlist',
        (tester) async {
      final planning = FakePlanningRepository();
      await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin), planning: planning);
      await openTab(tester, 'Calendario');
      await tapOn(tester, find.byKey(const ValueKey('day_2026-12-17')));

      await tapOn(tester, find.byTooltip('Opciones del evento'));
      await tapOn(tester, find.text('Asignar setlist').last);
      await tapOn(tester, find.text('Existente'));
      await tapOn(tester, find.byKey(const Key('existing_setlist')));
      await tapOn(tester, find.text('Favoritas').last);
      await tapOn(tester, find.byKey(const Key('assign_submit')));
      expect(find.text('Favoritas · 0 alabanzas'), findsOneWidget);

      await tapOn(tester, find.byTooltip('Opciones del evento'));
      await tapOn(tester, find.text('Quitar setlist'));
      expect(find.text('Sin setlist'), findsOneWidget);

      await tapOn(tester, find.byKey(const Key('assign_setlist')));
      await tester.enterText(find.byKey(const Key('event_title')), 'Ensayo de voces');
      await tapOn(tester, find.text('Ninguno'));
      await tapOn(tester, find.byKey(const Key('assign_submit')));
      expect(planning.calls, contains('createEvent:2026-12-17:Ensayo de voces:'));
      expect(find.text('Ensayo de voces'), findsOneWidget);
    });
  });

  group('Admin de setlists', () {
    testWidgets('crear manual, reordenar, quitar y guardar', (tester) async {
      final planning = FakePlanningRepository();
      await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin), planning: planning);
      await openTab(tester, 'Setlists');
      await tapOn(tester, find.byKey(const Key('add_setlist')));
      await tester.enterText(find.byKey(const Key('setlist_name')), 'Jóvenes');
      await tapOn(tester, find.byKey(const Key('form_dialog_submit')));
      expect(planning.calls, contains('createSetlist:Jóvenes:'));

      await tapOn(tester, find.byKey(const Key('add_item')));
      await tapOn(tester, find.widgetWithText(ListTile, 'Alabad'));
      await tapOn(tester, find.byKey(const Key('add_item')));
      await tester.enterText(find.byKey(const Key('picker_search')), 'cuan');
      await tester.pump();
      await tapOn(tester, find.widgetWithText(ListTile, 'Cuán grande es Él'));
      expect(find.text('1. Alabad'), findsOneWidget);
      expect(find.text('2. Cuán grande es Él'), findsOneWidget);

      // Arrastra la segunda arriba de la primera.
      final handle = find.byIcon(Icons.drag_handle).last;
      final gesture = await tester.startGesture(tester.getCenter(handle));
      await tester.pump(kLongPressTimeout);
      await gesture.moveBy(const Offset(0, -300));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.text('1. Cuán grande es Él'), findsOneWidget);

      await tapOn(tester, find.byKey(const Key('setlist_save')));
      expect(planning.calls, contains('items:sl100:s1@-,s2@-'));
      expect(find.byKey(const Key('play_setlist')), findsOneWidget);
    });

    testWidgets('salir del editor con cambios pide confirmación', (tester) async {
      await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin));
      await openTab(tester, 'Setlists');
      await tapOn(tester, find.text('Culto dom 13 dic'));
      await tapOn(tester, find.byKey(const Key('edit_setlist')));
      await tapOn(tester, find.byTooltip('Quitar del setlist').first);
      await tapOn(tester, find.byType(BackButton));
      expect(find.text('Descartar cambios'), findsOneWidget);
      await tapOn(tester, find.widgetWithText(FilledButton, 'Descartar'));
      expect(find.byKey(const Key('play_setlist')), findsOneWidget);
    });

    testWidgets('renombrar, duplicar a otra fecha y borrar', (tester) async {
      final planning = FakePlanningRepository();
      await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin), planning: planning);
      await openTab(tester, 'Setlists');
      await tapOn(tester, find.text('Culto dom 13 dic'));

      await tapOn(tester, find.byKey(const Key('setlist_menu')));
      await tapOn(tester, find.text('Renombrar'));
      await tester.enterText(find.byType(TextFormField), 'Culto especial');
      await tapOn(tester, find.byKey(const Key('form_dialog_submit')));
      expect(find.text('Culto especial'), findsOneWidget);

      await tapOn(tester, find.byKey(const Key('setlist_menu')));
      await tapOn(tester, find.text('Duplicar a otra fecha'));
      await tapOn(tester, find.text('21'));
      final ok = MaterialLocalizations.of(tester.element(find.byType(DatePickerDialog)));
      await tapOn(tester, find.text(ok.okButtonLabel));
      expect(find.text('Duplicar a lunes 21 de diciembre'), findsOneWidget);
      await tapOn(tester, find.byKey(const Key('form_dialog_submit')));
      expect(planning.calls, contains('duplicate:sl1:2026-12-21'));
      expect(find.textContaining('Ver en calendario · lun 21 dic'), findsOneWidget);

      await tapOn(tester, find.byKey(const Key('setlist_menu')));
      await tapOn(tester, find.text('Borrar setlist'));
      await tapOn(tester, find.widgetWithText(FilledButton, 'Borrar'));
      expect(planning.calls.where((c) => c.startsWith('deleteSetlist')), hasLength(1));
      expect(find.text('Setlist borrado.'), findsOneWidget);
    });

    testWidgets('un músico no puede abrir el editor por URL', (tester) async {
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser));
      await openTab(tester, 'Setlists');
      await tapOn(tester, find.text('Culto dom 13 dic'));
      expect(find.byKey(const Key('edit_setlist')), findsNothing);
    });
  });

  group('Inicio', () {
    testWidgets('tarjeta Próximo servicio abre el setlist', (tester) async {
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser));
      expect(find.text('Próximo servicio · dom 13 dic'), findsOneWidget);
      expect(find.text('Culto dominical · Culto dom 13 dic'), findsOneWidget);
      await tapOn(tester, find.byKey(const Key('next_service')));
      expect(find.byKey(const Key('play_setlist')), findsOneWidget);
    });

    testWidgets('sin eventos no hay tarjeta', (tester) async {
      await pumpApp(
        tester,
        FakeAuthRepository(signedInAs: testUser),
        planning: FakePlanningRepository(empty: true),
      );
      expect(find.byKey(const Key('next_service')), findsNothing);
      expect(find.widgetWithText(ListTile, 'Alabad'), findsOneWidget);
    });
  });
}
