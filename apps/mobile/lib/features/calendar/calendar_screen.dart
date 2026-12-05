import 'package:flutter/material.dart';

import '../../core/placeholder_screen.dart';

class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'Calendario',
      icon: Icons.calendar_month,
      message: 'Aquí estará el calendario de servicios y ensayos.',
    );
  }
}
