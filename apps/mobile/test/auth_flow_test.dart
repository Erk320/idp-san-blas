import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

void main() {
  testWidgets('sin sesión muestra el login', (tester) async {
    await pumpApp(tester, FakeAuthRepository());
    expect(find.text('Entrar'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('valida campos vacíos y muestra el error de la API en español', (tester) async {
    final repo = FakeAuthRepository();
    await pumpApp(tester, repo);

    await tapOn(tester, find.text('Entrar'));
    expect(find.text('Escribe tu ID.'), findsOneWidget);
    expect(find.text('Escribe tu contraseña.'), findsOneWidget);

    await tester.enterText(fieldByKey('login_username'), 'ana');
    await tester.enterText(fieldByKey('login_password'), 'incorrecta');
    await tapOn(tester, find.text('Entrar'));
    expect(find.text('ID o contraseña incorrectos.'), findsOneWidget);
  });

  testWidgets('inicia sesión (ID sin importar mayúsculas) y entra a Inicio', (tester) async {
    final repo = FakeAuthRepository();
    await pumpApp(tester, repo);

    await tester.enterText(fieldByKey('login_username'), '  ANA ');
    await tester.enterText(fieldByKey('login_password'), 'clave-segura-123');
    await tapOn(tester, find.text('Entrar'));

    expect(repo.calls, contains('login:ana'));
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('registro: valida, elige avatar y queda esperando aprobación', (tester) async {
    final repo = FakeAuthRepository();
    await pumpApp(tester, repo);

    await tapOn(tester, find.text('¿No tienes cuenta? Regístrate'));
    expect(find.text('Elige tu avatar'), findsOneWidget);

    await tester.enterText(fieldByKey('register_username'), 'Con Espacio');
    await tester.enterText(fieldByKey('register_password'), 'corta');
    await tapOn(tester, find.widgetWithText(FilledButton, 'Crear cuenta'));
    expect(find.textContaining('De 3 a 30 caracteres'), findsOneWidget);
    expect(find.text('Escribe tu nombre.'), findsOneWidget);
    expect(find.text('Mínimo 8 caracteres.'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('avatar_drums_orange')));
    await tester.tap(find.byKey(const ValueKey('avatar_drums_orange')));
    await tester.enterText(fieldByKey('register_username'), 'Luis.Bateria');
    await tester.enterText(fieldByKey('register_display_name'), 'Luis');
    await tester.enterText(fieldByKey('register_password'), 'clave-segura-123');
    await tester.enterText(fieldByKey('register_confirm'), 'otra-clave-123');
    await tapOn(tester, find.widgetWithText(FilledButton, 'Crear cuenta'));
    expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);

    await tester.enterText(fieldByKey('register_confirm'), 'clave-segura-123');
    await tapOn(tester, find.widgetWithText(FilledButton, 'Crear cuenta'));

    expect(repo.calls, contains('register:luis.bateria:drums_orange'));
    expect(find.byKey(const Key('pending_title')), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });
}
