import 'package:flutter/material.dart';

enum WasteType {
  bottle,
  plastic,
  glass,
  paper,
  can,
  bag,
  tire,
  metal,
  organic, // Added organic type
}

class CleanupObject {
  final String id;
  final WasteType type;
  final String nameAr;
  final String emoji;
  final Offset position;
  final Size size;
  final bool isRemoved;

  const CleanupObject({
    required this.id,
    required this.type,
    required this.nameAr,
    required this.emoji,
    required this.position,
    required this.size,
    this.isRemoved = false,
  });

  // Add this method to convert string to WasteType
  static WasteType stringToWasteType(String typeString) {
    switch (typeString.toLowerCase()) {
      case 'plastic':
      case 'plastique': // French fallback
      case 'بلاستيك': // Arabic fallback
      case 'plastico': // Spanish fallback
        return WasteType.plastic;
      case 'paper':
      case 'papier':
      case 'ورق':
      case 'papel':
        return WasteType.paper;
      case 'glass':
      case 'verre':
      case 'زجاج':
      case 'vidrio':
        return WasteType.glass;
      case 'metal':
      case 'métal':
      case 'معادن':
      case 'metal':
        return WasteType.metal;
      case 'bottle':
      case 'bouteille':
      case 'زجاجة':
      case 'botella':
        return WasteType.bottle;
      case 'can':
      case 'boîte':
      case 'علبة':
      case 'lata':
        return WasteType.can;
      case 'bag':
      case 'sac':
      case 'حقيبة':
      case 'bolsa':
        return WasteType.bag;
      case 'tire':
      case 'pneu':
      case 'إطار':
      case 'neumatico':
        return WasteType.tire;
      case 'organic':
      case 'organique':
      case 'عضوي':
      case 'organico':
        return WasteType.organic;
      default:
        return WasteType.plastic; // Default fallback
    }
  }

  CleanupObject copyWith({
    String? id,
    WasteType? type,
    String? nameAr,
    String? emoji,
    Offset? position,
    Size? size,
    bool? isRemoved,
  }) {
    return CleanupObject(
      id: id ?? this.id,
      type: type ?? this.type,
      nameAr: nameAr ?? this.nameAr,
      emoji: emoji ?? this.emoji,
      position: position ?? this.position,
      size: size ?? this.size,
      isRemoved: isRemoved ?? this.isRemoved,
    );
  }

  bool containsPoint(Offset point) {
    final left = position.dx - size.width / 2;
    final top = position.dy - size.height / 2;
    final right = left + size.width;
    final bottom = top + size.height;

    // Debug logging
    // print('Checking point $point against object $id at ($left, $top, $right, $bottom)');

    return point.dx >= left &&
        point.dx <= right &&
        point.dy >= top &&
        point.dy <= bottom;
  }

  // Get color based on waste type for visual distinction
  Color get wasteColor {
    switch (type) {
      case WasteType.plastic:
        return Colors.red.withOpacity(0.7);
      case WasteType.paper:
        return Colors.blue.withOpacity(0.7);
      case WasteType.glass:
        return Colors.green.withOpacity(0.7);
      case WasteType.metal:
        return Colors.orange.withOpacity(0.7);
      case WasteType.bottle:
        return Colors.purple.withOpacity(0.7);
      case WasteType.can:
        return Colors.yellow.withOpacity(0.7);
      case WasteType.bag:
        return Colors.brown.withOpacity(0.7);
      case WasteType.tire:
        return Colors.grey.withOpacity(0.7);
      case WasteType.organic:
        return Colors.lightGreen.withOpacity(0.7);
    }
  }

  // Get border color based on waste type
  Color get borderColor {
    switch (type) {
      case WasteType.plastic:
        return Colors.red;
      case WasteType.paper:
        return Colors.blue;
      case WasteType.glass:
        return Colors.green;
      case WasteType.metal:
        return Colors.orange;
      case WasteType.bottle:
        return Colors.purple;
      case WasteType.can:
        return Colors.amber;
      case WasteType.bag:
        return Colors.brown;
      case WasteType.tire:
        return Colors.grey;
      case WasteType.organic:
        return Colors.lightGreen;
    }
  }

  static String getWasteEmoji(WasteType type) {
    switch (type) {
      case WasteType.bottle:
        return '🍾';
      case WasteType.plastic:
        return '🛍️';
      case WasteType.glass:
        return '🥤';
      case WasteType.paper:
        return '📄';
      case WasteType.can:
        return '🥫';
      case WasteType.bag:
        return '👜';
      case WasteType.tire:
        return '🛞';
      case WasteType.metal:
        return '⚙️';
      case WasteType.organic:
        return '🍎'; // Apple emoji for organic waste
    }
  }

  static String getWasteNameAr(WasteType type) {
    switch (type) {
      case WasteType.bottle:
        return 'زجاجة';
      case WasteType.plastic:
        return 'كيس بلاستيك';
      case WasteType.glass:
        return 'كأس';
      case WasteType.paper:
        return 'ورق';
      case WasteType.can:
        return 'علبة';
      case WasteType.bag:
        return 'حقيبة';
      case WasteType.tire:
        return 'إطار';
      case WasteType.metal:
        return 'معادن';
      case WasteType.organic:
        return 'نفايات عضوية';
    }
  }

  // Get description for each waste type
  static String getWasteDescriptionAr(WasteType type) {
    switch (type) {
      case WasteType.bottle:
        return 'زجاجات بلاستيكية أو زجاجية';
      case WasteType.plastic:
        return 'أكياس وأغلفة بلاستيكية';
      case WasteType.glass:
        return 'زجاجات وكؤوس زجاجية';
      case WasteType.paper:
        return 'أوراق وكرتون';
      case WasteType.can:
        return 'علب معدنية للمشروبات';
      case WasteType.bag:
        return 'حقائب وأكياس قماش';
      case WasteType.tire:
        return 'إطارات السيارات';
      case WasteType.metal:
        return 'معادن مختلفة';
      case WasteType.organic:
        return 'فضلات الطعام والنباتات';
    }
  }

  @override
  String toString() {
    return 'CleanupObject{id: $id, type: $type, position: $position, size: $size, isRemoved: $isRemoved}';
  }
}

class CleanupLevel {
  final int levelNumber;
  final String descriptionAr;
  final int targetObjects;
  final Duration timeLimit;
  final List<WasteType> wasteTypes;
  final String imageHint; // Added hint for what kind of image to use

  const CleanupLevel({
    required this.levelNumber,
    required this.descriptionAr,
    required this.targetObjects,
    required this.timeLimit,
    required this.wasteTypes,
    this.imageHint = 'صورة تحتوي على نفايات متنوعة',
  });

  static List<CleanupLevel> getAllLevels() {
    return [
      const CleanupLevel(
        levelNumber: 1,
        descriptionAr: 'تنظيف الحديقة من النفايات البسيطة',
        targetObjects: 3, // Reduced for easier testing
        timeLimit: Duration(minutes: 2),
        wasteTypes: [WasteType.bottle, WasteType.plastic, WasteType.paper],
        imageHint: 'صورة لحديقة أو مكان خارجي',
      ),
      const CleanupLevel(
        levelNumber: 2,
        descriptionAr: 'تنظيف الشارع من أنواع مختلفة من النفايات',
        targetObjects: 5, // Reduced for easier testing
        timeLimit: Duration(minutes: 3),
        wasteTypes: [
          WasteType.bottle,
          WasteType.plastic,
          WasteType.can,
          WasteType.paper,
          WasteType.glass,
        ],
        imageHint: 'صورة لشارع أو مكان عام',
      ),
      const CleanupLevel(
        levelNumber: 3,
        descriptionAr: 'تنظيف الساحة من كل أنواع النفايات',
        targetObjects: 8, // Reduced for easier testing
        timeLimit: Duration(minutes: 4),
        wasteTypes: [
          WasteType.bottle,
          WasteType.plastic,
          WasteType.glass,
          WasteType.can,
          WasteType.paper,
          WasteType.bag,
          WasteType.metal,
          WasteType.organic,
        ],
        imageHint: 'صورة لساحة أو مكان واسع',
      ),
    ];
  }

  // Get level by number
  static CleanupLevel? getLevel(int levelNumber) {
    final levels = getAllLevels();
    if (levelNumber >= 1 && levelNumber <= levels.length) {
      return levels[levelNumber - 1];
    }
    return null;
  }

  // Check if level exists
  static bool levelExists(int levelNumber) {
    return levelNumber >= 1 && levelNumber <= getAllLevels().length;
  }

  @override
  String toString() {
    return 'CleanupLevel{level: $levelNumber, target: $targetObjects, time: ${timeLimit.inMinutes}min}';
  }
}

class CleanupGameState {
  final int score;
  final int objectsRemoved;
  final int totalObjects;
  final Duration timeRemaining;
  final bool isLevelComplete;
  final bool isTimeUp;
  final double cleanupPercentage;
  final DateTime? startTime;
  final DateTime? endTime;

  const CleanupGameState({
    required this.score,
    required this.objectsRemoved,
    required this.totalObjects,
    required this.timeRemaining,
    required this.isLevelComplete,
    required this.isTimeUp,
    required this.cleanupPercentage,
    this.startTime,
    this.endTime,
  });

  factory CleanupGameState.initial(int totalObjects) {
    return CleanupGameState(
      score: 0,
      objectsRemoved: 0,
      totalObjects: totalObjects,
      timeRemaining: const Duration(minutes: 3),
      isLevelComplete: false,
      isTimeUp: false,
      cleanupPercentage: 0,
      startTime: DateTime.now(),
    );
  }

  CleanupGameState copyWith({
    int? score,
    int? objectsRemoved,
    int? totalObjects,
    Duration? timeRemaining,
    bool? isLevelComplete,
    bool? isTimeUp,
    double? cleanupPercentage,
    DateTime? startTime,
    DateTime? endTime,
  }) {
    return CleanupGameState(
      score: score ?? this.score,
      objectsRemoved: objectsRemoved ?? this.objectsRemoved,
      totalObjects: totalObjects ?? this.totalObjects,
      timeRemaining: timeRemaining ?? this.timeRemaining,
      isLevelComplete: isLevelComplete ?? this.isLevelComplete,
      isTimeUp: isTimeUp ?? this.isTimeUp,
      cleanupPercentage: cleanupPercentage ?? this.cleanupPercentage,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
    );
  }

  String getStatusAr() {
    if (isTimeUp) return 'انتهى الوقت!';
    if (isLevelComplete) return 'تم التنظيف!';
    return 'جاري التنظيف...';
  }

  Color getStatusColor() {
    if (isTimeUp) return const Color(0xFFF44336);
    if (isLevelComplete) return const Color(0xFF4CAF50);
    return const Color(0xFF2196F3);
  }

  // Calculate accuracy percentage
  double get accuracy {
    if (totalObjects == 0) return 0.0;
    return (objectsRemoved / totalObjects) * 100;
  }

  // Get time spent
  Duration get timeSpent {
    if (startTime == null) return Duration.zero;
    final end = endTime ?? DateTime.now();
    return end.difference(startTime!);
  }

  // Get performance rating
  String get performanceRating {
    if (isLevelComplete) {
      if (timeSpent.inSeconds < timeRemaining.inSeconds / 2) {
        return 'ممتاز';
      } else {
        return 'جيد جداً';
      }
    } else if (isTimeUp) {
      if (accuracy >= 70) {
        return 'جيد';
      } else {
        return 'يحسن المحاولة';
      }
    }
    return 'قيد التقدم';
  }

  @override
  String toString() {
    return 'CleanupGameState{score: $score, removed: $objectsRemoved/$totalObjects, time: ${timeRemaining.inSeconds}s, complete: $isLevelComplete}';
  }
}

// Extension for WasteType to get display properties
extension WasteTypeExtension on WasteType {
  String get displayNameAr => CleanupObject.getWasteNameAr(this);
  String get emoji => CleanupObject.getWasteEmoji(this);
  String get descriptionAr => CleanupObject.getWasteDescriptionAr(this);
  Color get color {
    switch (this) {
      case WasteType.plastic:
        return Colors.red.withOpacity(0.7);
      case WasteType.paper:
        return Colors.blue.withOpacity(0.7);
      case WasteType.glass:
        return Colors.green.withOpacity(0.7);
      case WasteType.metal:
        return Colors.orange.withOpacity(0.7);
      case WasteType.bottle:
        return Colors.purple.withOpacity(0.7);
      case WasteType.can:
        return Colors.yellow.withOpacity(0.7);
      case WasteType.bag:
        return Colors.brown.withOpacity(0.7);
      case WasteType.tire:
        return Colors.grey.withOpacity(0.7);
      case WasteType.organic:
        return Colors.lightGreen.withOpacity(0.7);
    }
  }
  Color get borderColor {
    switch (this) {
      case WasteType.plastic:
        return Colors.red;
      case WasteType.paper:
        return Colors.blue;
      case WasteType.glass:
        return Colors.green;
      case WasteType.metal:
        return Colors.orange;
      case WasteType.bottle:
        return Colors.purple;
      case WasteType.can:
        return Colors.amber;
      case WasteType.bag:
        return Colors.brown;
      case WasteType.tire:
        return Colors.grey;
      case WasteType.organic:
        return Colors.lightGreen;
    }
  }
}

// Helper class for game utilities
class CleanupGameUtils {
  // Calculate score based on performance
  static int calculateScore({
    required int baseScore,
    required int objectsRemoved,
    required int targetObjects,
    required Duration timeRemaining,
    required Duration totalTime,
  }) {
    final completionBonus = (objectsRemoved / targetObjects) * 100;
    final timeBonus = (timeRemaining.inSeconds / totalTime.inSeconds) * 50;
    return (baseScore + completionBonus + timeBonus).round();
  }

  // Get motivational message based on performance
  static String getMotivationalMessage({
    required bool completed,
    required int objectsRemoved,
    required int targetObjects,
    required Duration timeRemaining,
  }) {
    if (completed) {
      if (timeRemaining.inSeconds > 30) {
        return 'مذهل! أنت بطل البيئة! 🎉';
      } else {
        return 'أحسنت! أنقذت الكوكب في اللحظات الأخيرة! ⏰';
      }
    } else {
      final progress = (objectsRemoved / targetObjects) * 100;
      if (progress >= 70) {
        return 'كانت محاولة رائعة! حاول مرة أخرى لتكمل المهمة! 💪';
      } else {
        return 'لا تستسلم! كل محاولة تقربنا من عالم أنظف! 🌍';
      }
    }
  }

  // Validate object position within screen bounds
  static Offset validatePosition(Offset position, Size screenSize, Size objectSize) {
    final halfWidth = objectSize.width / 2;
    final halfHeight = objectSize.height / 2;

    double x = position.dx;
    double y = position.dy;

    // Ensure object stays within screen bounds
    x = x.clamp(halfWidth, screenSize.width - halfWidth);
    y = y.clamp(halfHeight, screenSize.height - halfHeight);

    return Offset(x, y);
  }
}