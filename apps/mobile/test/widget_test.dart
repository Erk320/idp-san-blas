import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

void main() {
  testWidgets('con sesión guardada arranca en Inicio con las 5 pestañas', (tester) async {
    await pumpApp(tester, FakeAuthRepository(signedInAs: testUser));

    for (final label in ['Inicio', 'Setlists', 'Calendario', 'Comunicados', 'Perfil']) {
      expect(find.widgetWithText(NavigationDestination, label), findsOneWidget);
    }

    await tester.tap(find.widgetWithText(NavigationDestination, 'Calendario'));
    await tester.pumpAndSettle();
    expect(find.text('Aquí estará el calendario de servicios y ensayos.'), findsOneWidget);
  });
}
