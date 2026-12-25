import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idp_san_blas/core/update/app_update.dart';

import 'support/fakes.dart';

final _apk = Uri.parse(
  'https://github.com/Erk320/idp-san-blas/releases/download/v1.0.1/idp-san-blas-v1.0.1.apk',
);

void main() {
  group('versiones', () {
    test('lee vX.Y.Z y X.Y.Z; rechaza lo demás', () {
      expect(parseVersion('v1.2.3'), [1, 2, 3]);
      expect(parseVersion('1.10.0'), [1, 10, 0]);
      expect(parseVersion(''), isNull);
      expect(parseVersion('1.0'), isNull);
      expect(parseVersion('v1.0.0-beta'), isNull);
    });

    test('compara número por número, no como texto', () {
      expect(isNewerVersion('1.0.1', '1.0.0'), isTrue);
      expect(isNewerVersion('1.10.0', '1.9.0'), isTrue);
      expect(isNewerVersion('2.0.0', '1.99.99'), isTrue);
      expect(isNewerVersion('1.0.0', '1.0.0'), isFalse);
      expect(isNewerVersion('1.0.0', '1.0.1'), isFalse);
      expect(isNewerVersion('basura', '1.0.0'), isFalse);
    });

    test('del release de GitHub toma el APK adjunto o, si no hay, la página', () {
      final withApk = AppRelease.fromGithub({
        'tag_name': 'v1.0.1',
        'html_url': 'https://github.com/Erk320/idp-san-blas/releases/tag/v1.0.1',
        'assets': [
          {'name': 'notas.txt', 'browser_download_url': 'https://example.com/notas.txt'},
          {'name': 'idp-san-blas-v1.0.1.apk', 'browser_download_url': _apk.toString()},
        ],
      });
      expect(withApk!.version, '1.0.1');
      expect(withApk.downloadUrl, _apk);

      final noApk = AppRelease.fromGithub({
        'tag_name': 'v1.0.1',
        'html_url': 'https://github.com/Erk320/idp-san-blas/releases/tag/v1.0.1',
        'assets': <Object>[],
      });
      expect(noApk!.downloadUrl.path, endsWith('/releases/tag/v1.0.1'));

      expect(AppRelease.fromGithub({'tag_name': 'nightly', 'html_url': 'https://x.y'}), isNull);
      expect(AppRelease.fromGithub({'tag_name': 'v1.0.1', 'html_url': 'http://x.y'}), isNull);
    });
  });

  group('Aviso de actualización', () {
    final newer = FakeReleaseSource(AppRelease(version: '1.0.1', downloadUrl: _apk));

    testWidgets('con una versión nueva avisa en Inicio y descarga el APK', (tester) async {
      final opened = <Uri>[];
      await pumpApp(
        tester,
        FakeAuthRepository(signedInAs: testUser),
        appVersion: '1.0.0',
        releases: newer,
        openedLinks: opened,
      );
      expect(find.byKey(const Key('update_banner')), findsOneWidget);
      expect(find.text('Hay una actualización'), findsOneWidget);
      expect(find.text('La versión 1.0.1 está lista para instalar.'), findsOneWidget);

      await tapOn(tester, find.byKey(const Key('update_download')));
      expect(opened, [_apk]);
    });

    testWidgets('"Más tarde" oculta el aviso', (tester) async {
      await pumpApp(
        tester,
        FakeAuthRepository(signedInAs: testUser),
        appVersion: '1.0.0',
        releases: newer,
      );
      await tapOn(tester, find.byKey(const Key('update_later')));
      expect(find.byKey(const Key('update_banner')), findsNothing);
      expect(find.widgetWithText(ListTile, 'Cuán grande es Él'), findsOneWidget);
    });

    testWidgets('con la versión al día no avisa', (tester) async {
      await pumpApp(
        tester,
        FakeAuthRepository(signedInAs: testUser),
        appVersion: '1.0.1',
        releases: newer,
      );
      expect(find.byKey(const Key('update_banner')), findsNothing);
    });

    testWidgets('sin conexión con GitHub no avisa ni muestra errores', (tester) async {
      final failing = FakeReleaseSource()..failWith = Exception('sin red');
      await pumpApp(
        tester,
        FakeAuthRepository(signedInAs: testUser),
        appVersion: '1.0.0',
        releases: failing,
      );
      expect(failing.calls, 1);
      expect(find.byKey(const Key('update_banner')), findsNothing);
      expect(find.widgetWithText(ListTile, 'Cuán grande es Él'), findsOneWidget);
    });

    testWidgets('una compilación de prueba no consulta GitHub', (tester) async {
      final releases = FakeReleaseSource(AppRelease(version: '1.0.1', downloadUrl: _apk));
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser), releases: releases);
      expect(releases.calls, 0);
      expect(find.byKey(const Key('update_banner')), findsNothing);
    });
  });

  group('Versión en el perfil', () {
    Future<void> openProfile(WidgetTester tester) =>
        tapOn(tester, find.widgetWithText(NavigationDestination, 'Perfil'));

    testWidgets('muestra la versión instalada', (tester) async {
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser), appVersion: '1.0.0');
      await openProfile(tester);
      final version = find.byKey(const Key('profile_version'));
      await tester.ensureVisible(version);
      expect(find.text('Versión 1.0.0'), findsOneWidget);
    });

    testWidgets('en una compilación de prueba lo dice', (tester) async {
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser));
      await openProfile(tester);
      await tester.ensureVisible(find.byKey(const Key('profile_version')));
      expect(find.text('Versión de prueba'), findsOneWidget);
    });
  });
}
