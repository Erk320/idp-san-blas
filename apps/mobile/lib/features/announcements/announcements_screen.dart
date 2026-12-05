import 'package:flutter/material.dart';

import '../../core/placeholder_screen.dart';

class AnnouncementsScreen extends StatelessWidget {
  const AnnouncementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'Comunicados',
      icon: Icons.campaign,
      message: 'Aquí estarán los comunicados del equipo.',
    );
  }
}
