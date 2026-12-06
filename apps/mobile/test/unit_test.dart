import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:idp_san_blas/core/avatars.dart';
import 'package:idp_san_blas/core/router.dart';
import 'package:idp_san_blas/core/validators.dart';
import 'package:idp_san_blas/features/auth/auth_controller.dart';

import 'support/fakes.dart';

void main() {
  group('avatares', () {
    test('27 claves (con violín), iguales a las de la API', () {
      // Mismo orden y contenido que services/api/src/common/avatars.ts.
      const icons = ['guitar', 'piano', 'mic', 'drums', 'bass', 'violin', 'dove', 'cross', 'note'];
      const colors = ['blue', 'green', 'orange'];
      expect(avatarKeys, [
        for (final i in icons)
          for (final c in colors) '${i}_$c',
      ]);
      expect(avatarKeys, contains(defaultAvatarKey));
      expect(avatarKeys, hasLength(27));
      // Cada ícono tiene su dibujo en assets/avatars.
      for (final i in icons) {
        expect(File('assets/avatars/$i.svg').existsSync(), isTrue, reason: i);
      }
      expect(avatarSpec('violin_green').label, 'Violín verde');
    });

    test('clave desconocida usa el avatar por defecto', () {
      expect(avatarSpec('dragon_purple').label, avatarSpec(defaultAvatarKey).label);
      expect(avatarSpec('mic_orange').label, 'Micrófono naranja');
    });
  });

  group('validaciones', () {
    test('ID', () {
      expect(validateUsername('juan.perez_2'), isNull);
      expect(validateUsername('  JUAN '), isNull);
      expect(validateUsername('ab'), isNotNull);
      expect(validateUsername('con espacio'), isNotNull);
      expect(validateUsername('josé'), isNotNull);
      expect(validateUsername(''), 'Escribe tu ID.');
    });

    test('contraseña y nombre', () {
      expect(validateNewPassword('1234567'), 'Mínimo 8 caracteres.');
      expect(validateNewPassword('12345678'), isNull);
      expect(validateDisplayName('   '), 'Escribe tu nombre.');
      expect(validateDisplayName('x' * 61), 'Máximo 60 caracteres.');
    });
  });

  group('redirecciones', () {
    const admin = testUser;
    final mustChange = admin.copyWith(role: 'admin', mustChangeMasterPassword: true);

    test('arrancando muestra la pantalla de carga', () {
      expect(authRedirect(const AuthUnknown(), '/inicio'), '/cargando');
      expect(authRedirect(const AuthUnknown(), '/cargando'), isNull);
    });

    test('sin sesión solo permite login y registro', () {
      expect(authRedirect(const SignedOut(), '/perfil'), '/login');
      expect(authRedirect(const SignedOut(), '/cargando'), '/login');
      expect(authRedirect(const SignedOut(), '/registro'), isNull);
    });

    test('con sesión sale de login hacia Inicio', () {
      expect(authRedirect(const SignedIn(admin), '/login'), '/inicio');
      expect(authRedirect(const SignedIn(admin), '/cargando'), '/inicio');
      expect(authRedirect(const SignedIn(admin), '/perfil'), isNull);
    });

    test('admin con Master Password inicial queda en la pantalla de cambio', () {
      expect(authRedirect(SignedIn(mustChange), '/inicio'), '/master-password');
      expect(authRedirect(SignedIn(mustChange), '/master-password'), isNull);
    });
  });
}
