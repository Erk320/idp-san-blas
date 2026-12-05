import 'package:flutter/material.dart';

import '../../core/placeholder_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'idp San Blas',
      icon: Icons.library_music,
      message: 'Aquí estará la biblioteca de alabanzas.',
    );
  }
}
