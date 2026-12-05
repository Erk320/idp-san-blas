import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

Future<void> openProfile(WidgetTester tester, FakeAuthRepository repo) async {
  await pumpApp(tester, repo);
  await tapOn(tester, find.widgetWithText(NavigationDestination, 'Perfil'));
}

void main() {
  testWidgets('muestra los datos del usuario', (tester) async {
    await openProfile(tester, FakeAuthRepository(signedInAs: testUser));
    expect(find.text('Ana Pérez'), findsWidgets);
    expect(find.text('@ana'), findsOneWidget);
    expect(find.text('Convertirme en administrador'), findsOneWidget);
    expect(find.text('Administrador'), findsNothing);
  });

  testWidgets('cambia el nombre', (tester) async {
    final repo = FakeAuthRepository(signedInAs: testUser);
    await openProfile(tester, repo);

    await tapOn(tester, find.byKey(const Key('profile_name')));
    await tester.enterText(find.byType(TextFormField).last, 'Ana María');
    await tapOn(tester, find.byKey(const Key('form_dialog_submit')));

    expect(find.text('Ana María'), findsWidgets);
    expect(find.text('Nombre actualizado.'), findsOneWidget);
  });

  testWidgets('cambia el avatar', (tester) async {
    final repo = FakeAuthRepository(signedInAs: testUser);
    await openProfile(tester, repo);

    await tapOn(tester, find.byKey(const Key('profile_avatar')));
    await tapOn(tester, find.byKey(const ValueKey('avatar_dove_green')));

    expect(repo.calls.last, 'update:::dove_green');
  });

  testWidgets('error de contraseña actual se muestra en el diálogo', (tester) async {
    await openProfile(tester, FakeAuthRepository(signedInAs: testUser));

    await tapOn(tester, find.byKey(const Key('profile_password')));
    final fields = find.byType(EditableText);
    await tester.enterText(fields.at(0), 'mala');
    await tester.enterText(fields.at(1), 'nueva-clave-456');
    await tester.enterText(fields.at(2), 'nueva-clave-456');
    await tapOn(tester, find.byKey(const Key('form_dialog_submit')));

    expect(find.text('La contraseña actual no es correcta.'), findsOneWidget);
  });

  testWidgets('elevación: Master Password incorrecta y luego cambio obligatorio', (tester) async {
    final repo = FakeAuthRepository(signedInAs: testUser);
    await openProfile(tester, repo);

    await tapOn(tester, find.byKey(const Key('profile_elevate')));
    await tester.enterText(fieldByKey('elevate_master'), 'otra');
    await tapOn(tester, find.byKey(const Key('form_dialog_submit')));
    expect(find.text('La Master Password no es correcta.'), findsOneWidget);

    await tester.enterText(fieldByKey('elevate_master'), 'Master Password');
    await tapOn(tester, find.byKey(const Key('form_dialog_submit')));

    // Obligado a definir una nueva Master Password, sin barra de pestañas.
    expect(find.text('Define una nueva Master Password'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.enterText(fieldByKey('master_new'), 'Master Password');
    await tester.enterText(fieldByKey('master_confirm'), 'Master Password');
    await tapOn(tester, find.text('Guardar'));
    expect(find.text('No puede ser la Master Password inicial.'), findsOneWidget);

    await tester.enterText(fieldByKey('master_new'), 'NuevaMaster2026');
    await tester.enterText(fieldByKey('master_confirm'), 'NuevaMaster2026');
    await tapOn(tester, find.text('Guardar'));

    expect(repo.calls, contains('master:NuevaMaster2026'));
    expect(find.text('Administrador'), findsOneWidget);
    expect(find.text('Cambiar Master Password'), findsOneWidget);
  });

  testWidgets('cambia el tema', (tester) async {
    await openProfile(tester, FakeAuthRepository(signedInAs: testUser));
    expect(find.text('Oscuro'), findsOneWidget);

    await tapOn(tester, find.byKey(const Key('profile_theme')));
    await tapOn(tester, find.text('Claro'));

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.light);
  });

  testWidgets('cerrar sesión vuelve al login', (tester) async {
    final repo = FakeAuthRepository(signedInAs: testUser);
    await openProfile(tester, repo);
    await tapOn(tester, find.byKey(const Key('profile_logout')));
    await tapOn(tester, find.widgetWithText(FilledButton, 'Cerrar sesión'));

    expect(repo.calls, contains('logout'));
    expect(find.text('Entrar'), findsOneWidget);
  });
}
