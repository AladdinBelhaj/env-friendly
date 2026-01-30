import 'package:flutter/material.dart';

enum WasteBinType {
  organic,
  plastic,
  paper,
  glass,
  metal,
  hazardous,
}

class WasteBin {
  final WasteBinType type;
  final String nameAr;
  final Color color;
  final IconData icon;

  const WasteBin({
    required this.type,
    required this.nameAr,
    required this.color,
    required this.icon,
  });

  static const List<WasteBin> all = [
    WasteBin(
      type: WasteBinType.organic,
      nameAr: 'عضوية',
      color: Color(0xFF8D6E63),
      icon: Icons.eco,
    ),
    WasteBin(
      type: WasteBinType.plastic,
      nameAr: 'بلاستيك',
      color: Color(0xFFFFEB3B),
      icon: Icons.shopping_bag,
    ),
    WasteBin(
      type: WasteBinType.paper,
      nameAr: 'ورق',
      color: Color(0xFF2196F3),
      icon: Icons.description,
    ),
    WasteBin(
      type: WasteBinType.glass,
      nameAr: 'زجاج',
      color: Color(0xFF4CAF50),
      icon: Icons.wine_bar,
    ),
    WasteBin(
      type: WasteBinType.metal,
      nameAr: 'معادن',
      color: Color(0xFF9E9E9E),
      icon: Icons.settings,
    ),
    WasteBin(
      type: WasteBinType.hazardous,
      nameAr: 'خطرة',
      color: Color(0xFFF44336),
      icon: Icons.warning,
    ),
  ];

  static WasteBin fromType(WasteBinType type) {
    return all.firstWhere((bin) => bin.type == type);
  }
}

class WasteItem {
  final String id;
  final String nameAr;
  final WasteBinType correctBin;
  final IconData icon;
  final String emoji;

  const WasteItem({
    required this.id,
    required this.nameAr,
    required this.correctBin,
    required this.icon,
    required this.emoji,
  });

  static List<WasteItem> getItemsForLevel(int level) {
    final allItems = [
      const WasteItem(
        id: '1',
        nameAr: 'قشور الفواكه',
        correctBin: WasteBinType.organic,
        icon: Icons.apple,
        emoji: '🍎',
      ),
      const WasteItem(
        id: '2',
        nameAr: 'زجاجة بلاستيك',
        correctBin: WasteBinType.plastic,
        icon: Icons.local_drink,
        emoji: '🧃',
      ),
      const WasteItem(
        id: '3',
        nameAr: 'جريدة',
        correctBin: WasteBinType.paper,
        icon: Icons.newspaper,
        emoji: '📰',
      ),
      const WasteItem(
        id: '4',
        nameAr: 'زجاجة زجاج',
        correctBin: WasteBinType.glass,
        icon: Icons.wine_bar,
        emoji: '🍾',
      ),
      const WasteItem(
        id: '5',
        nameAr: 'علبة معدنية',
        correctBin: WasteBinType.metal,
        icon: Icons.soup_kitchen,
        emoji: '🥫',
      ),
      const WasteItem(
        id: '6',
        nameAr: 'بطارية',
        correctBin: WasteBinType.hazardous,
        icon: Icons.battery_full,
        emoji: '🔋',
      ),
      const WasteItem(
        id: '7',
        nameAr: 'بقايا طعام',
        correctBin: WasteBinType.organic,
        icon: Icons.restaurant,
        emoji: '🍽️',
      ),
      const WasteItem(
        id: '8',
        nameAr: 'كيس بلاستيك',
        correctBin: WasteBinType.plastic,
        icon: Icons.shopping_bag,
        emoji: '🛍️',
      ),
      const WasteItem(
        id: '9',
        nameAr: 'كرتون',
        correctBin: WasteBinType.paper,
        icon: Icons.inventory_2,
        emoji: '📦',
      ),
      const WasteItem(
        id: '10',
        nameAr: 'مرطبان زجاج',
        correctBin: WasteBinType.glass,
        icon: Icons.local_cafe,
        emoji: '🫙',
      ),
      const WasteItem(
        id: '11',
        nameAr: 'علبة ألمنيوم',
        correctBin: WasteBinType.metal,
        icon: Icons.local_drink,
        emoji: '🥤',
      ),
      const WasteItem(
        id: '12',
        nameAr: 'مبيد حشري',
        correctBin: WasteBinType.hazardous,
        icon: Icons.pest_control,
        emoji: '🦟',
      ),
      const WasteItem(
        id: '13',
        nameAr: 'قشور خضروات',
        correctBin: WasteBinType.organic,
        icon: Icons.grass,
        emoji: '🥬',
      ),
      const WasteItem(
        id: '14',
        nameAr: 'غطاء بلاستيك',
        correctBin: WasteBinType.plastic,
        icon: Icons.circle,
        emoji: '🔴',
      ),
      const WasteItem(
        id: '15',
        nameAr: 'كتاب قديم',
        correctBin: WasteBinType.paper,
        icon: Icons.book,
        emoji: '📚',
      ),
      const WasteItem(
        id: '16',
        nameAr: 'مصباح كهربائي',
        correctBin: WasteBinType.hazardous,
        icon: Icons.lightbulb,
        emoji: '💡',
      ),
      const WasteItem(
        id: '17',
        nameAr: 'قشر بيض',
        correctBin: WasteBinType.organic,
        icon: Icons.egg,
        emoji: '🥚',
      ),
      const WasteItem(
        id: '18',
        nameAr: 'أنابيب بلاستيك',
        correctBin: WasteBinType.plastic,
        icon: Icons.plumbing,
        emoji: '🔧',
      ),
      const WasteItem(
        id: '19',
        nameAr: 'مجلة',
        correctBin: WasteBinType.paper,
        icon: Icons.auto_stories,
        emoji: '📖',
      ),
      const WasteItem(
        id: '20',
        nameAr: 'نافذة زجاج',
        correctBin: WasteBinType.glass,
        icon: Icons.window,
        emoji: '🪟',
      ),
    ];

    allItems.shuffle();

    final itemsPerLevel = 3 + (level ~/ 2).clamp(0, 3);
    return allItems.take(itemsPerLevel).toList();
  }
}
