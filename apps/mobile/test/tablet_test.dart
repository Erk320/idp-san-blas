import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

void setTablet(WidgetTester tester, {Size size = const Size(1280, 800)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

ListTile tile(WidgetTester tester, String title) =>
    tester.widget<ListTile>(find.widgetWithText(ListTile, title));

String text(WidgetTester tester, Key key) => tester.widget<Text>(find.byKey(key)).data!;

void main() {
  group('Tableta: lista y detalle lado a lado', () {
    testWidgets('alabanzas: la lista se queda y el detalle cambia', (tester) async {
      setTablet(tester);
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser));
      expect(find.byKey(const Key('list_pane')), findsOneWidget);
      expect(find.text('Elige una alabanza para verla aquí.'), findsOneWidget);

      await tapOn(tester, find.widgetWithText(ListTile, 'Cuán grande es Él'));
      expect(text(tester, const Key('key_header')), 'Tono: G (original)');
      expect(tile(tester, 'Cuán grande es Él').selected, isTrue);
      expect(find.byKey(const Key('song_search')), findsOneWidget, reason: 'la lista sigue');

      await tapOn(tester, find.widgetWithText(ListTile, 'Alabad'));
      expect(text(tester, const Key('key_header')), 'Tono: Bb (original)');
      expect(tile(tester, 'Alabad').selected, isTrue);
      expect(tile(tester, 'Cuán grande es Él').selected, isFalse);

      // El modo escenario sí ocupa toda la pantalla.
      await tapOn(tester, find.byKey(const Key('song_stage')));
      expect(find.byKey(const Key('list_pane')), findsNothing);
      expect(find.byType(NavigationBar), findsNothing);
      await tapOn(tester, find.byType(BackButton));
      expect(find.byKey(const Key('list_pane')), findsOneWidget);
    });

    testWidgets('setlists: detalle junto a la lista y tocar a pantalla completa', (tester) async {
      setTablet(tester, size: const Size(800, 1280));
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser));
      await tapOn(tester, find.widgetWithText(NavigationDestination, 'Setlists'));
      expect(find.text('Elige un setlist para verlo aquí.'), findsOneWidget);

      await tapOn(tester, find.text('Culto dom 13 dic'));
      expect(find.byKey(const Key('play_setlist')), findsOneWidget);
      expect(find.text('Favoritas'), findsOneWidget, reason: 'la lista sigue a la vista');
      expect(tile(tester, 'Culto dom 13 dic').selected, isTrue);

      await tapOn(tester, find.byKey(const Key('play_setlist')));
      expect(find.byKey(const Key('list_pane')), findsNothing);
      expect(text(tester, const Key('player_title')), '1/2 · Cuán grande es Él');
      await tapOn(tester, find.byType(BackButton));
      expect(find.byKey(const Key('play_setlist')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('un teléfono en horizontal sigue con una sola columna', (tester) async {
      setTablet(tester, size: const Size(844, 390));
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser));
      expect(find.byKey(const Key('list_pane')), findsNothing);
      expect(find.byKey(const Key('song_search')), findsOneWidget);
    });
  });
}
