import 'package:flutter/material.dart';

enum GameTheme {
  wasteManagement,
  brainPuzzles,
  sustainableCities,
  interactiveCleanup,
}

class Game {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final GameTheme theme;

  Game({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.theme,
  });
}
