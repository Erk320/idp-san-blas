import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:idp_san_blas/core/widgets/idp_logo.dart';
import 'package:idp_san_blas/features/admin/data/admin_models.dart';
import 'package:idp_san_blas/features/announcements/data/announcement.dart';
import 'package:idp_san_blas/features/comments/data/comment.dart';

import 'support/fakes.dart';

/// Matriz mínima del plan (sección 6), con letra del sistema a 1.3×.
/// Cualquier desbordamiento (RenderFlex overflow) hace fallar la prueba.
class Device {
  const Device(this.name, this.size, this.ratio, this.padding);
  final String name;
  final Size size; // píxeles físicos
  final double ratio;
  final FakeViewPadding padding; // notch / barra de gestos, en píxeles físicos
}

const devices = [
  Device('720×1280', Size(720, 1280), 2.0, FakeViewPadding(top: 48, bottom: 96)),
  Device(
    '1080×2400 con cámara perforada',
    Size(1080, 2400),
    2.625,
    FakeViewPadding(top: 136, bottom: 63),
  ),
  Device('tablet 1600×2560', Size(1600, 2560), 2.0, FakeViewPadding(top: 48, bottom: 48)),
];

void main() {
  for (final device in devices) {
    group(device.name, () {
      testWidgets('login y registro sin recortes', (tester) async {
        configure(tester, device);
        await pumpApp(tester, FakeAuthRepository());
        expect(find.text('Entrar'), findsOneWidget);
        _expectBelowNotch(tester, find.text('idp San Blas'), device);

        await tapOn(tester, find.text('¿No tienes cuenta? Regístrate'));
        expect(find.text('Elige tu avatar'), findsOneWidget);
        _expectBelowNotch(
          tester,
          find.descendant(of: find.byType(AppBar), matching: find.text('Crear cuenta')),
          device,
        );
      });

      testWidgets('Inicio y Perfil sin recortes', (tester) async {
        configure(tester, device);
        await pumpApp(tester, FakeAuthRepository(signedInAs: testUser));
        _expectAboveGestureBar(tester, find.byType(NavigationBar), device);

        await tapOn(tester, find.widgetWithText(NavigationDestination, 'Perfil'));
        _expectBelowNotch(tester, find.text('Perfil').first, device);
        await tester.scrollUntilVisible(find.byKey(const Key('profile_credits')), 200);
        expect(find.text('by Ker320'), findsOneWidget);
        await tester.pumpAndSettle();
      });

      testWidgets('alabanza, notas y editor sin recortes', (tester) async {
        configure(tester, device);
        await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin));
        _expectBelowNotch(tester, find.byKey(const Key('song_search')), device);

        final song = find.widgetWithText(ListTile, 'Cuán grande es Él');
        await tester.scrollUntilVisible(song, 100, scrollable: find.byType(Scrollable).last);
        await tapOn(tester, song);
        _expectBelowNotch(tester, find.byKey(const Key('key_header')), device);
        await tapOn(tester, find.byKey(const Key('key_up')));
        await tapOn(tester, find.text('Mis notas'));
        expect(find.byKey(const Key('note_input')), findsOneWidget);

        await tapOn(tester, find.byKey(const Key('edit_song')));
        _expectBelowNotch(tester, find.text('Editar alabanza'), device);
        await tester.ensureVisible(find.byKey(const Key('song_content')));
        await tester.pumpAndSettle();
        await tapOn(tester, find.text('Vista previa'));
      });

      testWidgets('setlists, tocar y calendario sin recortes', (tester) async {
        configure(tester, device);
        await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin));
        _expectBelowNotch(tester, find.byKey(const Key('next_service')), device);

        await tapOn(tester, find.widgetWithText(NavigationDestination, 'Setlists'));
        await tapOn(tester, find.text('Culto dom 13 dic'));
        await tapOn(tester, find.byKey(const Key('play_setlist')));
        _expectBelowNotch(tester, find.byKey(const Key('player_title')), device);
        await tapOn(tester, find.byType(BackButton));
        await tapOn(tester, find.byKey(const Key('edit_setlist')));
        await tester.tap(find.byKey(const ValueKey('item_key_0')));
        await tester.pumpAndSettle();
        await tester.tapAt(const Offset(5, 300));
        await tester.pumpAndSettle();

        await tapOn(tester, find.widgetWithText(NavigationDestination, 'Calendario'));
        _expectBelowNotch(tester, find.byKey(const Key('month_label')), device);
        await tapOn(tester, find.byKey(const ValueKey('day_2026-12-13')));
        await tapOn(tester, find.byKey(const Key('assign_setlist')));
        expect(find.byKey(const Key('assign_submit')), findsOneWidget);
      });

      testWidgets('chats y comunicados sin recortes, también con el teclado abierto',
          (tester) async {
        configure(tester, device);
        final repo = FakeCommunicationRepository(announcements: [
          Announcement(
            id: 'a1',
            title: 'Ensayo general antes del culto especial de Navidad con todo el equipo',
            body: 'Llegar 30 minutos antes. ' * 6,
            pinned: true,
            createdAt: DateTime(2026, 12, 9, 10),
            authorName: 'Pastor Juan',
            authorAvatarKey: 'dove_blue',
          ),
        ]);
        for (var i = 0; i < 12; i++) {
          repo.seed(const CommentTarget.setlist('sl1'), 'Comentario largo número $i. ' * 4);
        }
        await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin), communication: repo);

        await tapOn(tester, find.widgetWithText(NavigationDestination, 'Setlists'));
        await tapOn(tester, find.text('Culto dom 13 dic'));
        await tapOn(tester, find.byKey(const Key('setlist_chat')));
        _expectBelowNotch(tester, find.byKey(const Key('chat_subject')), device);
        _expectInputAbove(tester, device, keyboard: 0);

        // Teclado abierto: la barra para escribir sube sobre el teclado.
        const keyboard = 320.0;
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard * device.ratio);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();
        _expectInputAbove(tester, device, keyboard: keyboard);
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();

        await tapOn(tester, find.byType(BackButton));
        await tapOn(tester, find.widgetWithText(NavigationDestination, 'Comunicados'));
        expect(find.byKey(const Key('unread_badge')), findsOneWidget);
        await tapOn(tester, find.textContaining('Ensayo general'));
        await tapOn(tester, find.byKey(const Key('add_announcement')));
        _expectBelowNotch(tester, find.text('Nuevo comunicado'), device);
        await tester.scrollUntilVisible(find.byKey(const Key('announcement_publish')), 150,
            scrollable: find.byType(Scrollable).last);
        await tester.pumpAndSettle();
      });

      testWidgets('recuperar contraseña y código del admin sin recortes', (tester) async {
        configure(tester, device);
        await pumpApp(tester, FakeAuthRepository());
        await tapOn(tester, find.byKey(const Key('login_forgot')));
        _expectBelowNotch(tester, find.text('Recuperar contraseña'), device);
        await tapOn(tester, find.text('Tengo un código'));
        await tester.scrollUntilVisible(find.byKey(const Key('forgot_submit')), 100,
            scrollable: find.byType(Scrollable).first);
        await tester.pumpAndSettle();
      });

      testWidgets('código para restablecer sin recortes', (tester) async {
        configure(tester, device);
        final admin = FakeAdminRepository(users: [
          managedUser('a1', 'pastor', displayName: 'Pastor Juan', role: 'admin'),
          managedUser('u1', 'nombre_muy_largo_para_id',
              displayName: 'Integrante con un nombre muy largo', resetRequested: true),
        ]);
        await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin), admin: admin);
        await tapOn(tester, find.widgetWithText(NavigationDestination, 'Perfil'));
        await tester.scrollUntilVisible(find.byKey(const Key('profile_admin_panel')), 150);
        await tapOn(tester, find.byKey(const Key('profile_admin_panel')));
        await tapOn(tester, find.byKey(const Key('admin_users')));
        await tapOn(tester, find.byKey(const Key('generate_reset_nombre_muy_largo_para_id')));
        expect(find.byKey(const Key('reset_code')), findsOneWidget);
        await tapOn(tester, find.text('Listo'));
      });

      testWidgets('cuenta pendiente sin recortes', (tester) async {
        configure(tester, device);
        await pumpApp(
          tester,
          FakeAuthRepository(signedInAs: testUser.copyWith(status: 'pending')),
        );
        _expectBelowNotch(tester, find.byType(IdpLogo), device);
        await tester.scrollUntilVisible(find.byKey(const Key('pending_logout')), 100);
        expect(tester.getSize(find.byKey(const Key('pending_logout'))).height,
            greaterThanOrEqualTo(48));
      });

      testWidgets('panel de administración sin recortes', (tester) async {
        configure(tester, device);
        final admin = FakeAdminRepository(
          users: [
            managedUser('a1', 'pastor', displayName: 'Pastor Juan', role: 'admin'),
            managedUser('u5', 'nuevo_con_nombre_largo',
                displayName: 'Músico con un nombre bastante largo', status: 'pending'),
            managedUser('u6', 'deshabilitado', status: 'disabled', role: 'admin'),
          ],
          trash: [
            TrashedSong(
              id: 's9',
              title: 'Una alabanza con un título muy largo para la papelera',
              author: 'Autor desconocido',
              originalKey: 'C#m',
              deletedAt: DateTime(2026, 12, 1),
            ),
          ],
          audit: [
            AuditEntry(
              id: 'e1',
              action: 'setlist.items',
              targetLabel: 'Culto de domingo por la mañana con santa cena',
              createdAt: DateTime(2026, 12, 5, 9, 30),
              actorName: 'Pastor Juan',
            ),
          ],
        );
        await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin), admin: admin);
        await tapOn(tester, find.widgetWithText(NavigationDestination, 'Perfil'));
        await tester.scrollUntilVisible(find.byKey(const Key('profile_admin_panel')), 150);
        await tapOn(tester, find.byKey(const Key('profile_admin_panel')));
        _expectBelowNotch(tester, find.text('Administración').first, device);

        await tapOn(tester, find.byKey(const Key('admin_users')));
        _expectBelowNotch(tester, find.text('Usuarios').first, device);
        expect(tester.getSize(find.byKey(const Key('approve_nuevo_con_nombre_largo'))).height,
            greaterThanOrEqualTo(48));
        await tapOn(tester, find.byType(BackButton).last);

        await tapOn(tester, find.byKey(const Key('admin_trash')));
        expect(find.textContaining('Una alabanza con un título'), findsOneWidget);
        await tapOn(tester, find.byType(BackButton).last);

        await tapOn(tester, find.byKey(const Key('admin_audit')));
        expect(find.textContaining('cambió las alabanzas del setlist'), findsOneWidget);
      });
    });
  }
}

/// La barra para escribir queda sobre la barra de gestos o sobre el teclado.
void _expectInputAbove(WidgetTester tester, Device d, {required double keyboard}) {
  final screenHeight = d.size.height / d.ratio;
  final limit = keyboard > 0 ? screenHeight - keyboard : screenHeight - _logical(d.padding.bottom, d);
  expect(tester.getRect(find.byKey(const Key('comment_send'))).bottom,
      lessThanOrEqualTo(limit + 0.5),
      reason: 'el botón Enviar debe quedar visible');
}

/// Aplica tamaño, densidad, notch y letra 1.3×; se restablece al terminar la prueba.
void configure(WidgetTester tester, Device d) {
  tester.view
    ..physicalSize = d.size
    ..devicePixelRatio = d.ratio
    ..padding = d.padding
    ..viewPadding = d.padding;
  tester.platformDispatcher.textScaleFactorTestValue = 1.3;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

double _logical(double physical, Device d) => physical / d.ratio;

void _expectBelowNotch(WidgetTester tester, Finder finder, Device d) {
  final top = tester.getTopLeft(finder.first).dy;
  expect(top, greaterThanOrEqualTo(_logical(d.padding.top, d)),
      reason: 'el contenido no debe quedar bajo el notch');
}

void _expectAboveGestureBar(WidgetTester tester, Finder finder, Device d) {
  final screenHeight = d.size.height / d.ratio;
  final navBox = tester.getRect(finder);
  // La barra se extiende hasta el borde, pero sus botones quedan sobre la barra de gestos.
  final destinations = find.descendant(of: finder, matching: find.byType(NavigationDestination));
  final lowest = tester.getRect(destinations.first).bottom;
  expect(navBox.bottom, closeTo(screenHeight, 0.5));
  expect(lowest, lessThanOrEqualTo(screenHeight - _logical(d.padding.bottom, d) + 0.5),
      reason: 'los botones no deben quedar bajo la barra de gestos');
}
