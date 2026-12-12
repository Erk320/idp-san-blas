import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

/// Pautas de accesibilidad de Flutter: objetivos táctiles ≥ 48 dp, botones con nombre
/// para el lector de pantalla y contraste de texto suficiente.
Future<void> expectAccessible(WidgetTester tester, String screen) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline), reason: screen);
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline), reason: screen);
  await expectLater(tester, meetsGuideline(textContrastGuideline), reason: screen);
}

Future<void> openTab(WidgetTester tester, String label) =>
    tapOn(tester, find.widgetWithText(NavigationDestination, label));

void main() {
  testWidgets('pantallas de inicio de sesión', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester, FakeAuthRepository());
    await expectAccessible(tester, 'login');
    await tapOn(tester, find.text('¿No tienes cuenta? Regístrate'));
    await expectAccessible(tester, 'registro');
    handle.dispose();
  });

  testWidgets('alabanzas y modo escenario', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin));
    await expectAccessible(tester, 'inicio');
    await tapOn(tester, find.widgetWithText(ListTile, 'Cuán grande es Él'));
    await expectAccessible(tester, 'alabanza');
    await tapOn(tester, find.byKey(const Key('song_stage')));
    await expectAccessible(tester, 'escenario');
    handle.dispose();
  });

  testWidgets('setlists, tocar y calendario', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin));
    await openTab(tester, 'Setlists');
    await expectAccessible(tester, 'setlists');
    await tapOn(tester, find.text('Culto dom 13 dic'));
    await expectAccessible(tester, 'detalle del setlist');
    await tapOn(tester, find.byKey(const Key('play_setlist')));
    await expectAccessible(tester, 'tocar');
    await tapOn(tester, find.byKey(const Key('stage_toggle')));
    await expectAccessible(tester, 'tocar en modo escenario');
    await tapOn(tester, find.byType(BackButton));
    await openTab(tester, 'Calendario');
    await expectAccessible(tester, 'calendario');
    handle.dispose();
  });

  testWidgets('comunicados y perfil', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin));
    await openTab(tester, 'Comunicados');
    await expectAccessible(tester, 'comunicados');
    await openTab(tester, 'Perfil');
    await expectAccessible(tester, 'perfil');
    handle.dispose();
  });
}
