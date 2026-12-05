import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/announcements/announcements_screen.dart';
import '../features/calendar/calendar_screen.dart';
import '../features/home/home_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/setlists/setlists_screen.dart';
import 'shell.dart';

final appRouter = GoRouter(
  initialLocation: '/inicio',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) => AppShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(path: '/inicio', builder: (context, state) => const HomeScreen()),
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
