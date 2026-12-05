import 'package:flutter/material.dart';

import '../../core/placeholder_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'Perfil',
      icon: Icons.person,
      message: 'Aquí estarán tu perfil y los ajustes.',
    );
  }
}
