import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/announcements/announcement_editor_screen.dart';
import '../features/announcements/announcements_screen.dart';
import '../features/auth/auth_controller.dart';
import '../features/admin/admin_panel_screen.dart';
import '../features/admin/audit_screen.dart';
import '../features/admin/trash_screen.dart';
import '../features/admin/users_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/forgot_password_screen.dart';
import '../features/auth/pending_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/auth/splash_screen.dart';
import '../features/calendar/calendar_screen.dart';
import '../features/comments/comments_screen.dart';
import '../features/comments/data/comment.dart';
import '../features/home/home_screen.dart';
import '../features/profile/master_password_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/setlists/setlist_detail_screen.dart';
import '../features/setlists/setlist_editor_screen.dart';
import '../features/setlists/setlist_player_screen.dart';
import '../features/setlists/setlists_screen.dart';
import '../features/songs/song_editor_screen.dart';
import '../features/songs/song_screen.dart';
import 'shell.dart';
import 'widgets/two_pane.dart';

const _publicRoutes = {'/login', '/registro', '/recuperar'};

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
      // Cuenta nueva sin aprobar: solo la pantalla de espera.
      if (user.isPending) return location == '/pendiente' ? null : '/pendiente';
      if (_publicRoutes.contains(location) || location == '/cargando' || location == '/pendiente') {
        return '/inicio';
      }
      if (!user.isAdmin && location.startsWith('/perfil/admin')) return '/perfil';
      // Los editores (alabanzas y setlists) son solo para administradores.
      if (!user.isAdmin && _isEditor(location)) {
        if (location.startsWith('/setlists')) return '/setlists';
        if (location.startsWith('/comunicados')) return '/comunicados';
        return '/inicio';
      }
      return null;
  }
}

bool _isEditor(String location) =>
    location == '/inicio/nueva' || location == '/comunicados/nuevo' || location.endsWith('/editar');

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (previous, next) => refresh.value++);

  // El reproductor se abre sobre la barra de navegación (pantalla completa).
  final rootKey = GlobalKey<NavigatorState>();
  final router = GoRouter(
    navigatorKey: rootKey,
    initialLocation: '/cargando',
    refreshListenable: refresh,
    redirect: (context, state) =>
        authRedirect(ref.read(authControllerProvider), state.matchedLocation),
    routes: [
      GoRoute(path: '/cargando', builder: (context, state) => const SplashScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/registro', builder: (context, state) => const RegisterScreen()),
      GoRoute(path: '/recuperar', builder: (context, state) => const ForgotPasswordScreen()),
      GoRoute(path: '/pendiente', builder: (context, state) => const PendingScreen()),
      GoRoute(
        path: '/master-password',
        builder: (context, state) => const MasterPasswordScreen(),
      ),
      GoRoute(
        path: '/chat/:type/:id',
        builder: (context, state) => CommentsScreen(
          target: CommentTarget(state.pathParameters['type']!, state.pathParameters['id']!),
          title: state.uri.queryParameters['titulo'],
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            ShellRoute(
              builder: (context, state, child) => TwoPaneLayout(
                list: HomeScreen(selectedId: state.pathParameters['id']),
                detail: child,
              ),
              routes: [
                GoRoute(
                  path: '/inicio',
                  builder: (context, state) => useTwoPanes(context)
                      ? const PanePlaceholder(
                          icon: Icons.library_music_outlined,
                          text: 'Elige una alabanza para verla aquí.',
                        )
                      : const HomeScreen(),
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
                        GoRoute(
                          path: 'escenario',
                          parentNavigatorKey: rootKey,
                          builder: (context, state) =>
                              SongStageScreen(songId: state.pathParameters['id']!),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            ShellRoute(
              builder: (context, state, child) => TwoPaneLayout(
                list: SetlistsScreen(selectedId: state.pathParameters['id']),
                detail: child,
              ),
              routes: [
                GoRoute(
                  path: '/setlists',
                  builder: (context, state) => useTwoPanes(context)
                      ? const PanePlaceholder(
                          icon: Icons.queue_music,
                          text: 'Elige un setlist para verlo aquí.',
                        )
                      : const SetlistsScreen(),
                  routes: [
                    GoRoute(
                      path: ':id',
                      builder: (context, state) =>
                          SetlistDetailScreen(setlistId: state.pathParameters['id']!),
                      routes: [
                        GoRoute(
                          path: 'editar',
                          builder: (context, state) =>
                              SetlistEditorScreen(setlistId: state.pathParameters['id']!),
                        ),
                        GoRoute(
                          path: 'tocar',
                          parentNavigatorKey: rootKey,
                          builder: (context, state) => SetlistPlayerScreen(
                            setlistId: state.pathParameters['id']!,
                            initialIndex: int.tryParse(state.uri.queryParameters['i'] ?? '') ?? 0,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/calendario',
              builder: (context, state) =>
                  CalendarScreen(initialDay: state.uri.queryParameters['fecha']),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/comunicados',
              builder: (context, state) => const AnnouncementsScreen(),
              routes: [
                GoRoute(
                  path: 'nuevo',
                  builder: (context, state) => const AnnouncementEditorScreen(),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/perfil',
              builder: (context, state) => const ProfileScreen(),
              routes: [
                GoRoute(
                  path: 'admin',
                  builder: (context, state) => const AdminPanelScreen(),
                  routes: [
                    GoRoute(
                      path: 'usuarios',
                      builder: (context, state) => const UsersScreen(),
                    ),
                    GoRoute(
                      path: 'papelera',
                      builder: (context, state) => const TrashScreen(),
                    ),
                    GoRoute(
                      path: 'auditoria',
                      builder: (context, state) => const AuditScreen(),
                    ),
                  ],
                ),
              ],
            ),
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
