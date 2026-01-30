import 'package:flutter/material.dart';

enum RecyclingType {
  plastic,
  paper,
  glass,
  organic,
}

class RecyclingItem {
  final String id;
  final RecyclingType type;
  final IconData icon;
  final Color color;
  double x; // Horizontal position (0.0 to 1.0)
  double y; // Vertical position (0.0 to 1.0)
  double speed;

  RecyclingItem({
    required this.id,
    required this.type,
    required this.icon,
    required this.color,
    required this.x,
    this.y = -0.2, // Start slightly above screen
    this.speed = 0.005,
  });

  static RecyclingItem random(String id) {
    final types = [
      {'type': RecyclingType.plastic, 'icon': Icons.local_drink, 'color': Colors.blue},
      {'type': RecyclingType.paper, 'icon': Icons.newspaper, 'color': Colors.orangeAccent},
      {'type': RecyclingType.glass, 'icon': Icons.wine_bar, 'color': Colors.greenAccent},
      {'type': RecyclingType.organic, 'icon': Icons.compost, 'color': Colors.brown},
    ];
    types.shuffle();
    final selection = types.first;
    
    return RecyclingItem(
      id: id,
      type: selection['type'] as RecyclingType,
      icon: selection['icon'] as IconData,
      color: selection['color'] as Color,
      x: (0.1 + (0.8 * (DateTime.now().microsecondsSinceEpoch % 100) / 100)), // Random X between 0.1 and 0.9
      speed: 0.002 + (DateTime.now().millisecond % 5) / 1000,
    );
  }
}
