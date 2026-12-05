import 'package:flutter/material.dart';

import '../../core/placeholder_screen.dart';

class SetlistsScreen extends StatelessWidget {
  const SetlistsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'Setlists',
      icon: Icons.queue_music,
      message: 'Aquí estarán los setlists.',
    );
  }
}
