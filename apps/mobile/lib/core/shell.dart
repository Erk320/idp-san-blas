import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/announcements/pulsing_badge.dart';
import '../features/comments/comments_providers.dart';
import 'sync/offline_banner.dart';
import 'sync/team_data_controller.dart';

/// Contenedor con la barra inferior de 5 pestañas.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Mantiene vivo el envío del outbox mientras hay sesión (reenvía al reconectar).
    ref.watch(outboxServiceProvider);
    // Mantiene la caché del equipo y su sincronización mientras hay sesión.
    ref.watch(teamDataProvider.select((_) => null));
    return Scaffold(
      body: navigationShell,
      // NavigationBar ya respeta la barra de gestos inferior (SafeArea interno).
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const OfflineBanner(),
          NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.library_music_outlined),
            selectedIcon: Icon(Icons.library_music),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: SetlistsNavIcon(selected: false),
            selectedIcon: SetlistsNavIcon(selected: true),
            label: 'Setlists',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Calendario',
          ),
          NavigationDestination(
            icon: AnnouncementsNavIcon(selected: false),
            selectedIcon: AnnouncementsNavIcon(selected: true),
            label: 'Comunicados',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
          ),
        ],
      ),
    );
  }
}
