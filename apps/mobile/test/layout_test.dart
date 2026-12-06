import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
    });
  }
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
