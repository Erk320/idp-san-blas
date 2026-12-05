import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/announcements/announcements_screen.dart';
import '../features/auth/auth_controller.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/auth/splash_screen.dart';
import '../features/calendar/calendar_screen.dart';
import '../features/home/home_screen.dart';
import '../features/profile/master_password_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/setlists/setlists_screen.dart';
import '../features/songs/song_editor_screen.dart';
import '../features/songs/song_screen.dart';
import 'shell.dart';

const _publicRoutes = {'/login', '/registro'};

/// Decide a dónde ir según la sesión. Pública para probarla sin widgets.
String? authRedirect(AuthState auth, String location) {
  switch (auth) {
    case AuthUnknown():
      return location == '/cargando' ? null : '/cargando';
    case SignedOut():
      return _publicRoutes.contains(location) ? null : '/login';
    case SignedIn(:final user):
      // Un admin recién elevado debe cambiar la Master Password antes de seguir.
      if (user.isAdmin && user.mustChangeMasterPassword) {
        return location == '/master-password' ? null : '/master-password';
      }
      if (_publicRoutes.contains(location) || location == '/cargando') return '/inicio';
      // El editor de alabanzas es solo para administradores.
      if (!user.isAdmin && _isSongEditor(location)) return '/inicio';
      return null;
  }
}

bool _isSongEditor(String location) =>
    location == '/inicio/nueva' ||
    (location.startsWith('/inicio/alabanza/') && location.endsWith('/editar'));

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (previous, next) => refresh.value++);

  final router = GoRouter(
    initialLocation: '/cargando',
    refreshListenable: refresh,
    redirect: (context, state) =>
        authRedirect(ref.read(authControllerProvider), state.matchedLocation),
    routes: [
      GoRoute(path: '/cargando', builder: (context, state) => const SplashScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/registro', builder: (context, state) => const RegisterScreen()),
      GoRoute(
        path: '/master-password',
        builder: (context, state) => const MasterPasswordScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/inicio',
              builder: (context, state) => const HomeScreen(),
              routes: [
                GoRoute(
                  path: 'nueva',
                  builder: (context, state) => const SongEditorScreen(),
                ),
                GoRoute(
                  path: 'alabanza/:id',
                  builder: (context, state) => SongScreen(songId: state.pathParameters['id']!),
                  routes: [
                    GoRoute(
                      path: 'editar',
                      builder: (context, state) =>
                          SongEditorScreen(songId: state.pathParameters['id']),
                    ),
                  ],
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/setlists', builder: (context, state) => const SetlistsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/calendario', builder: (context, state) => const CalendarScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/comunicados',
              builder: (context, state) => const AnnouncementsScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/perfil', builder: (context, state) => const ProfileScreen()),
          ]),
        ],
      ),
    ],
    errorBuilder: (context, state) => const Scaffold(
      body: SafeArea(child: Center(child: Text('Página no encontrada'))),
    ),
  );

  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
