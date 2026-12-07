import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idp_san_blas/core/network/api_exception.dart';
import 'package:idp_san_blas/core/router.dart';
import 'package:idp_san_blas/features/auth/auth_controller.dart';
import 'package:idp_san_blas/features/admin/audit_screen.dart';
import 'package:idp_san_blas/features/admin/data/admin_models.dart';
import 'package:idp_san_blas/features/auth/data/app_user.dart';

import 'support/fakes.dart';

const pendingUser = AppUser(
  id: 'u5',
  username: 'nuevo',
  displayName: 'Nuevo Músico',
  avatarKey: 'bass_green',
  role: 'user',
  status: 'pending',
);

Future<void> openAdminPanel(WidgetTester tester, FakeAdminRepository admin) async {
  await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin), admin: admin);
  await tapOn(tester, find.widgetWithText(NavigationDestination, 'Perfil'));
  await tapOn(tester, find.byKey(const Key('profile_admin_panel')));
}

FakeAdminRepository teamAdmin() => FakeAdminRepository(users: [
      managedUser('a1', 'pastor', displayName: 'Pastor Juan', role: 'admin'),
      managedUser('u1', 'ana', displayName: 'Ana Pérez'),
      managedUser('u5', 'nuevo', displayName: 'Nuevo Músico', status: 'pending'),
    ]);

void main() {
  resetPasswordTests();

  group('cuenta pendiente', () {
    testWidgets('al registrarse espera la aprobación y no ve el equipo', (tester) async {
      final repo = FakeAuthRepository(signedInAs: pendingUser);
      await pumpApp(tester, repo);
      expect(find.byKey(const Key('pending_title')), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      // Revisar sin aprobación: sigue esperando.
      await tapOn(tester, find.byKey(const Key('pending_check')));
      expect(find.text('Tu cuenta todavía no fue aprobada.'), findsOneWidget);
      expect(find.byKey(const Key('pending_title')), findsOneWidget);
    });

    testWidgets('entra sola cuando un admin la aprueba (aviso en vivo)', (tester) async {
      final repo = FakeAuthRepository(signedInAs: pendingUser);
      final realtime = FakeRealtimeSource();
      await pumpApp(tester, repo, realtime: realtime);
      expect(find.byKey(const Key('pending_title')), findsOneWidget);

      repo.approveCurrent();
      realtime.emit('session', {'userId': pendingUser.id});
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets('con la Master Password queda aprobada y admin', (tester) async {
      final repo = FakeAuthRepository(signedInAs: pendingUser)..masterMustChange = false;
      await pumpApp(tester, repo);
      await tapOn(tester, find.byKey(const Key('pending_elevate')));
      await tester.enterText(fieldByKey('elevate_master'), 'Master Password');
      await tapOn(tester, find.byKey(const Key('form_dialog_submit')));
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets('puede cerrar sesión', (tester) async {
      final repo = FakeAuthRepository(signedInAs: pendingUser);
      await pumpApp(tester, repo);
      await tapOn(tester, find.byKey(const Key('pending_logout')));
      expect(repo.calls, contains('logout'));
      expect(find.text('Entrar'), findsOneWidget);
    });
  });

  testWidgets('deshabilitada desde otro teléfono: pierde la sesión de inmediato (criterio)',
      (tester) async {
    final repo = FakeAuthRepository(signedInAs: testUser);
    final realtime = FakeRealtimeSource();
    await pumpApp(tester, repo, realtime: realtime);
    expect(find.byType(NavigationBar), findsOneWidget);

    repo.meFailsWith = const ApiException('CUENTA_DESHABILITADA', 'Tu cuenta está deshabilitada.');
    realtime.emit('session', {'userId': testUser.id});
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Entrar'), findsOneWidget);
    expect(find.text('Tu cuenta está deshabilitada.'), findsOneWidget);
  });

  testWidgets('un músico no ve el panel ni entra por la ruta', (tester) async {
    await pumpApp(tester, FakeAuthRepository(signedInAs: testUser));
    await tapOn(tester, find.widgetWithText(NavigationDestination, 'Perfil'));
    expect(find.byKey(const Key('profile_admin_panel')), findsNothing);
  });

  group('usuarios', () {
    testWidgets('avisa de pendientes y los aprueba', (tester) async {
      final admin = teamAdmin();
      await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin), admin: admin);
      await tapOn(tester, find.widgetWithText(NavigationDestination, 'Perfil'));
      expect(find.text('1 cuenta espera aprobación'), findsOneWidget);

      await tapOn(tester, find.byKey(const Key('profile_admin_panel')));
      await tapOn(tester, find.byKey(const Key('admin_users')));
      expect(find.text('Esperan aprobación'), findsOneWidget);
      expect(find.byKey(const Key('pending_nuevo')), findsOneWidget);

      await tapOn(tester, find.byKey(const Key('approve_nuevo')));
      expect(admin.calls, contains('status:u5:active'));
      expect(find.text('Nuevo Músico ya puede entrar.'), findsOneWidget);
      expect(find.text('Esperan aprobación'), findsNothing);
      expect(find.byKey(const Key('user_nuevo')), findsOneWidget);
    });

    testWidgets('rechazar elimina la cuenta pendiente', (tester) async {
      final admin = teamAdmin();
      await openAdminPanel(tester, admin);
      await tapOn(tester, find.byKey(const Key('admin_users')));
      await tapOn(tester, find.byKey(const Key('reject_nuevo')));
      await tapOn(tester, find.widgetWithText(FilledButton, 'Rechazar'));
      expect(admin.calls, contains('delete:u5'));
      expect(find.byKey(const Key('pending_nuevo')), findsNothing);
    });

    testWidgets('deshabilita y habilita; sin acciones sobre uno mismo', (tester) async {
      final admin = teamAdmin();
      await openAdminPanel(tester, admin);
      await tapOn(tester, find.byKey(const Key('admin_users')));
      expect(find.text('Pastor Juan (tú)'), findsOneWidget);
      expect(find.byKey(const Key('user_menu_pastor')), findsNothing);

      await tapOn(tester, find.byKey(const Key('user_menu_ana')));
      await tapOn(tester, find.text('Deshabilitar').last);
      expect(find.textContaining('perderá la sesión de inmediato'), findsOneWidget);
      await tapOn(tester, find.widgetWithText(FilledButton, 'Deshabilitar'));
      expect(admin.calls, contains('status:u1:disabled'));
      expect(find.text('Deshabilitado'), findsOneWidget);

      await tapOn(tester, find.byKey(const Key('user_menu_ana')));
      await tapOn(tester, find.text('Habilitar'));
      expect(admin.calls, contains('status:u1:active'));
      expect(find.text('Deshabilitado'), findsNothing);
    });

    testWidgets('muestra el error de la API', (tester) async {
      final admin = teamAdmin()
        ..failWith = const ApiException(
          'ULTIMO_ADMIN',
          'La app debe tener al menos un administrador activo.',
        );
      await openAdminPanel(tester, admin);
      await tapOn(tester, find.byKey(const Key('admin_users')));
      await tapOn(tester, find.byKey(const Key('user_menu_ana')));
      await tapOn(tester, find.text('Eliminar'));
      expect(find.textContaining('No se puede deshacer'), findsOneWidget);
      await tapOn(tester, find.widgetWithText(FilledButton, 'Eliminar'));
      expect(find.text('La app debe tener al menos un administrador activo.'), findsOneWidget);
      expect(find.byKey(const Key('user_ana')), findsOneWidget);
    });

    testWidgets('la lista se actualiza en vivo con una cuenta nueva', (tester) async {
      final admin = teamAdmin();
      final realtime = FakeRealtimeSource();
      await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin),
          admin: admin, realtime: realtime);
      await tapOn(tester, find.widgetWithText(NavigationDestination, 'Perfil'));
      await tapOn(tester, find.byKey(const Key('profile_admin_panel')));
      await tapOn(tester, find.byKey(const Key('admin_users')));

      admin.stored.add(managedUser('u7', 'luis', status: 'pending'));
      realtime.emit('users', {'action': 'registered', 'userId': 'u7'});
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('pending_luis')), findsOneWidget);
    });
  });

  testWidgets('papelera: restaura una alabanza', (tester) async {
    final admin = FakeAdminRepository(trash: [
      TrashedSong(
        id: 's9',
        title: 'Vieja canción',
        originalKey: 'D',
        deletedAt: DateTime(2026, 12, 1),
      ),
    ]);
    await openAdminPanel(tester, admin);
    await tapOn(tester, find.byKey(const Key('admin_trash')));
    expect(find.text('Vieja canción'), findsOneWidget);

    await tapOn(tester, find.byKey(const Key('restore_s9')));
    expect(admin.calls, contains('restore:s9'));
    expect(find.text('"Vieja canción" volvió a la biblioteca.'), findsOneWidget);
    expect(find.byKey(const Key('trash_empty')), findsOneWidget);
  });

  testWidgets('auditoría: frases legibles y "Ver más"', (tester) async {
    final admin = FakeAdminRepository(audit: [
      for (var i = 0; i < 3; i++)
        AuditEntry(
          id: 'e$i',
          action: i == 0 ? 'user.approve' : 'song.create',
          target: i == 0 ? 'user:u5' : 'song:s$i',
          targetLabel: i == 0 ? 'NUEVO (@nuevo)' : 'Canción $i',
          createdAt: DateTime(2026, 12, 5, 10, i),
          actorName: 'Pastor Juan',
          actorUsername: 'pastor',
        ),
    ])
      ..auditPageSize = 2;
    await openAdminPanel(tester, admin);
    await tapOn(tester, find.byKey(const Key('admin_audit')));
    expect(find.text('Pastor Juan aprobó la cuenta de NUEVO (@nuevo)'), findsOneWidget);
    expect(find.text('Pastor Juan creó la alabanza Canción 2'), findsNothing);

    await tapOn(tester, find.byKey(const Key('audit_more')));
    expect(find.text('Pastor Juan creó la alabanza Canción 2'), findsOneWidget);
    expect(find.byKey(const Key('audit_more')), findsNothing);
  });

  test('redirecciones de cuentas pendientes y del panel', () {
    const pending = SignedIn(pendingUser);
    for (final path in ['/inicio', '/perfil', '/perfil/admin', '/chat/day/2026-12-13']) {
      expect(authRedirect(pending, path), '/pendiente');
    }
    expect(authRedirect(pending, '/pendiente'), isNull);
    expect(authRedirect(const SignedIn(testUser), '/pendiente'), '/inicio');
    expect(authRedirect(const SignedIn(testUser), '/perfil/admin/usuarios'), '/perfil');
    expect(authRedirect(const SignedIn(testAdmin), '/perfil/admin/usuarios'), isNull);
    expect(authRedirect(const SignedOut(), '/pendiente'), '/login');
  });

  test('frases de auditoría', () {
    AuditEntry entry(String action, {String? label, String? actor = 'ANA'}) => AuditEntry(
          id: '1',
          action: action,
          targetLabel: label,
          createdAt: DateTime(2026),
          actorName: actor,
        );
    expect(auditSentence(entry('user.elevate', label: 'ANA (@ana)')), 'ANA se hizo administrador');
    expect(auditSentence(entry('master_password.change')), 'ANA cambió la Master Password');
    expect(auditSentence(entry('song.delete', label: 'X', actor: null)),
        'Usuario eliminado envió a la papelera X');
    expect(auditActionLabels.length, 22);
  });
}

void resetPasswordTests() {
  group('restablecer contraseña', () {
    testWidgets('el usuario pide ayuda desde el login', (tester) async {
      final repo = FakeAuthRepository();
      await pumpApp(tester, repo);
      await tapOn(tester, find.byKey(const Key('login_forgot')));
      expect(find.text('Recuperar contraseña'), findsOneWidget);

      await tapOn(tester, find.byKey(const Key('forgot_submit')));
      expect(find.text('Escribe tu ID.'), findsOneWidget);
      await tester.enterText(fieldByKey('forgot_username'), ' Ana ');
      await tapOn(tester, find.byKey(const Key('forgot_submit')));
      expect(repo.calls, contains('resetRequest:ana'));
      expect(find.byKey(const Key('forgot_requested')), findsOneWidget);
    });

    testWidgets('con el código elige contraseña nueva y entra', (tester) async {
      final repo = FakeAuthRepository()..resetCode = 'K7P-4QX';
      await pumpApp(tester, repo);
      await tapOn(tester, find.byKey(const Key('login_forgot')));
      await tapOn(tester, find.text('Tengo un código'));

      await tester.enterText(fieldByKey('forgot_username'), 'ana');
      await tester.enterText(fieldByKey('forgot_code'), 'AAA-AAA');
      await tester.enterText(fieldByKey('forgot_password'), 'nueva-clave-456');
      await tester.enterText(fieldByKey('forgot_confirm'), 'otra-cosa-789');
      await tapOn(tester, find.byKey(const Key('forgot_submit')));
      expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);

      await tester.enterText(fieldByKey('forgot_confirm'), 'nueva-clave-456');
      await tapOn(tester, find.byKey(const Key('forgot_submit')));
      expect(find.textContaining('El código no es correcto'), findsOneWidget);

      await tester.enterText(fieldByKey('forgot_code'), 'k7p4qx');
      await tapOn(tester, find.byKey(const Key('forgot_submit')));
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(repo.password, 'nueva-clave-456');
    });

    testWidgets('el admin ve el pedido, genera el código y lo copia', (tester) async {
      final admin = FakeAdminRepository(users: [
        managedUser('a1', 'pastor', displayName: 'Pastor Juan', role: 'admin'),
        managedUser('u1', 'ana', displayName: 'Ana Pérez', resetRequested: true),
      ]);
      await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin), admin: admin);
      await tapOn(tester, find.widgetWithText(NavigationDestination, 'Perfil'));
      expect(find.text('1 pedido de contraseña'), findsOneWidget);

      await tapOn(tester, find.byKey(const Key('profile_admin_panel')));
      await tapOn(tester, find.byKey(const Key('admin_users')));
      expect(find.text('Pidieron restablecer contraseña'), findsOneWidget);
      await tapOn(tester, find.byKey(const Key('generate_reset_ana')));
      expect(admin.calls, contains('resetCode:u1'));
      expect(find.text('K7P-4QX'), findsOneWidget);

      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform,
          (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      await tapOn(tester, find.byKey(const Key('copy_reset_code')));
      expect(copied, contains('K7P-4QX'));

      await tapOn(tester, find.text('Listo'));
      expect(find.text('Pidieron restablecer contraseña'), findsNothing);
      expect(find.text('Código pendiente'), findsOneWidget);
    });

    testWidgets('el admin restablece sin pedido (con confirmación) o descarta un pedido',
        (tester) async {
      final admin = FakeAdminRepository(users: [
        managedUser('a1', 'pastor', displayName: 'Pastor Juan', role: 'admin'),
        managedUser('u1', 'ana', displayName: 'Ana Pérez'),
        managedUser('u2', 'bob', displayName: 'Bob Díaz', resetRequested: true),
      ]);
      await openAdminPanel(tester, admin);
      await tapOn(tester, find.byKey(const Key('admin_users')));

      await tapOn(tester, find.byKey(const Key('dismiss_reset_bob')));
      expect(admin.calls, contains('dismissReset:u2'));
      expect(find.byKey(const Key('reset_request_bob')), findsNothing);

      await tapOn(tester, find.byKey(const Key('user_menu_ana')));
      await tapOn(tester, find.text('Restablecer contraseña'));
      expect(find.textContaining('perderá la sesión'), findsOneWidget);
      await tapOn(tester, find.widgetWithText(FilledButton, 'Generar código'));
      expect(find.byKey(const Key('reset_code')), findsOneWidget);
    });
  });
}
