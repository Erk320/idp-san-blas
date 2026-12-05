import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idp_san_blas/app.dart';

void main() {
  testWidgets('la app arranca con las 5 pestañas y navega entre ellas', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: IdpApp()));
    await tester.pumpAndSettle();

    for (final label in ['Inicio', 'Setlists', 'Calendario', 'Comunicados', 'Perfil']) {
      expect(find.widgetWithText(NavigationDestination, label), findsOneWidget);
    }

    await tester.tap(find.widgetWithText(NavigationDestination, 'Calendario'));
    await tester.pumpAndSettle();
    expect(find.text('Aquí estará el calendario de servicios y ensayos.'), findsOneWidget);
  });
}
