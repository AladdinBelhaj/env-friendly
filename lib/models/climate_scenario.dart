import 'package:flutter/material.dart';

enum ImpactLevel {
  veryNegative,
  negative,
  neutral,
  positive,
  veryPositive,
}

class ClimateChoice {
  final String id;
  final String textAr;
  final ImpactLevel impact;
  final int scoreChange;
  final String feedbackAr;

  const ClimateChoice({
    required this.id,
    required this.textAr,
    required this.impact,
    required this.scoreChange,
    required this.feedbackAr,
  });
}

class ClimateScenario {
  final String id;
  final String titleAr;
  final String descriptionAr;
  final String imageEmoji;
  final List<ClimateChoice> choices;
  final String educationalTipAr;

  const ClimateScenario({
    required this.id,
    required this.titleAr,
    required this.descriptionAr,
    required this.imageEmoji,
    required this.choices,
    required this.educationalTipAr,
  });

  static List<ClimateScenario> getLevelScenarios(int level) {
    final allScenarios = [
      ClimateScenario(
        id: '1',
        titleAr: 'وسيلة النقل للمدرسة',
        descriptionAr: 'كيف تفضل الذهاب إلى المدرسة كل يوم؟',
        imageEmoji: '🚗',
        educationalTipAr: 'وسائل النقل العامة والدراجات تقلل انبعاثات الكربون بنسبة كبيرة',
        choices: [
          const ClimateChoice(
            id: 'car_alone',
            textAr: 'بالسيارة الخاصة وحدي',
            impact: ImpactLevel.veryNegative,
            scoreChange: -20,
            feedbackAr: 'السيارات الخاصة تنتج الكثير من ثاني أكسيد الكربون',
          ),
          const ClimateChoice(
            id: 'public_transport',
            textAr: 'بالحافلة العامة',
            impact: ImpactLevel.positive,
            scoreChange: 15,
            feedbackAr: 'اختيار رائع! النقل العام يقلل التلوث',
          ),
          const ClimateChoice(
            id: 'bicycle',
            textAr: 'بالدراجة الهوائية',
            impact: ImpactLevel.veryPositive,
            scoreChange: 25,
            feedbackAr: 'ممتاز! الدراجة صفر انبعاثات ومفيدة لصحتك',
          ),
          const ClimateChoice(
            id: 'walk',
            textAr: 'مشياً على الأقدام',
            impact: ImpactLevel.veryPositive,
            scoreChange: 25,
            feedbackAr: 'رائع جداً! المشي صديق للبيئة تماماً',
          ),
        ],
      ),
      ClimateScenario(
        id: '2',
        titleAr: 'استهلاك الكهرباء',
        descriptionAr: 'عند مغادرة الغرفة، ماذا تفعل بالأنوار والأجهزة؟',
        imageEmoji: '💡',
        educationalTipAr: 'إطفاء الأجهزة غير المستخدمة يوفر الطاقة ويقلل فاتورة الكهرباء',
        choices: [
          const ClimateChoice(
            id: 'leave_on',
            textAr: 'أتركها مضاءة',
            impact: ImpactLevel.veryNegative,
            scoreChange: -20,
            feedbackAr: 'ترك الأنوار مضاءة يهدر الطاقة ويزيد الانبعاثات',
          ),
          const ClimateChoice(
            id: 'sometimes_off',
            textAr: 'أطفئها أحياناً',
            impact: ImpactLevel.neutral,
            scoreChange: 5,
            feedbackAr: 'جيد، لكن حاول إطفاءها دائماً',
          ),
          const ClimateChoice(
            id: 'always_off',
            textAr: 'أطفئها دائماً',
            impact: ImpactLevel.veryPositive,
            scoreChange: 25,
            feedbackAr: 'ممتاز! توفير الطاقة عادة رائعة',
          ),
        ],
      ),
      ClimateScenario(
        id: '3',
        titleAr: 'استخدام المياه',
        descriptionAr: 'عند تنظيف أسنانك، ماذا تفعل بصنبور الماء؟',
        imageEmoji: '💧',
        educationalTipAr: 'الماء مورد ثمين، وتسخينه يستهلك طاقة كبيرة',
        choices: [
          const ClimateChoice(
            id: 'keep_running',
            textAr: 'أتركه مفتوحاً',
            impact: ImpactLevel.negative,
            scoreChange: -15,
            feedbackAr: 'ترك الماء يجري يهدر مورداً ثميناً',
          ),
          const ClimateChoice(
            id: 'close_it',
            textAr: 'أغلقه أثناء التنظيف',
            impact: ImpactLevel.veryPositive,
            scoreChange: 20,
            feedbackAr: 'رائع! توفير المياه مهم جداً للبيئة',
          ),
        ],
      ),
      ClimateScenario(
        id: '4',
        titleAr: 'اختيار الطعام',
        descriptionAr: 'في المطعم، ما الوجبة التي تختارها؟',
        imageEmoji: '🍽️',
        educationalTipAr: 'إنتاج اللحوم يستهلك موارد أكثر بكثير من الخضروات',
        choices: [
          const ClimateChoice(
            id: 'meat_daily',
            textAr: 'لحوم كل يوم',
            impact: ImpactLevel.negative,
            scoreChange: -10,
            feedbackAr: 'اللحوم اليومية تزيد البصمة الكربونية',
          ),
          const ClimateChoice(
            id: 'balanced',
            textAr: 'خضروات ولحوم معتدلة',
            impact: ImpactLevel.positive,
            scoreChange: 15,
            feedbackAr: 'توازن جيد! تقليل اللحوم يساعد البيئة',
          ),
          const ClimateChoice(
            id: 'plant_based',
            textAr: 'وجبات نباتية',
            impact: ImpactLevel.veryPositive,
            scoreChange: 25,
            feedbackAr: 'ممتاز! الوجبات النباتية الأفضل للمناخ',
          ),
        ],
      ),
      ClimateScenario(
        id: '5',
        titleAr: 'التسوق والاستهلاك',
        descriptionAr: 'عند الذهاب للتسوق، ماذا تحمل معك؟',
        imageEmoji: '🛍️',
        educationalTipAr: 'الأكياس البلاستيكية تستغرق مئات السنين للتحلل',
        choices: [
          const ClimateChoice(
            id: 'plastic_bags',
            textAr: 'أستخدم أكياس بلاستيكية جديدة',
            impact: ImpactLevel.veryNegative,
            scoreChange: -20,
            feedbackAr: 'الأكياس البلاستيكية تلوث المحيطات وتضر الحياة البحرية',
          ),
          const ClimateChoice(
            id: 'reusable_bag',
            textAr: 'أحمل كيساً قابلاً لإعادة الاستخدام',
            impact: ImpactLevel.veryPositive,
            scoreChange: 25,
            feedbackAr: 'رائع! الأكياس القابلة لإعادة الاستخدام تحمي البيئة',
          ),
        ],
      ),
      ClimateScenario(
        id: '6',
        titleAr: 'التكييف والتدفئة',
        descriptionAr: 'في الصيف الحار، كيف تبرد المنزل؟',
        imageEmoji: '❄️',
        educationalTipAr: 'التكييف يستهلك طاقة كبيرة ويساهم في الاحتباس الحراري',
        choices: [
          const ClimateChoice(
            id: 'ac_always',
            textAr: 'تكييف قوي طوال الوقت',
            impact: ImpactLevel.veryNegative,
            scoreChange: -20,
            feedbackAr: 'التكييف المستمر يستهلك طاقة هائلة',
          ),
          const ClimateChoice(
            id: 'ac_moderate',
            textAr: 'تكييف معتدل عند الحاجة',
            impact: ImpactLevel.neutral,
            scoreChange: 10,
            feedbackAr: 'جيد، لكن يمكن استخدام بدائل أفضل',
          ),
          const ClimateChoice(
            id: 'natural',
            textAr: 'أفتح النوافذ واستخدم مروحة',
            impact: ImpactLevel.veryPositive,
            scoreChange: 25,
            feedbackAr: 'ممتاز! التهوية الطبيعية صديقة للبيئة',
          ),
        ],
      ),
      ClimateScenario(
        id: '7',
        titleAr: 'زراعة الأشجار',
        descriptionAr: 'لديك مساحة فارغة في الحديقة، ماذا تفعل؟',
        imageEmoji: '🌳',
        educationalTipAr: 'الأشجار تمتص ثاني أكسيد الكربون وتنتج الأكسجين',
        choices: [
          const ClimateChoice(
            id: 'nothing',
            textAr: 'أتركها فارغة',
            impact: ImpactLevel.neutral,
            scoreChange: 0,
            feedbackAr: 'فرصة ضائعة لمساعدة البيئة',
          ),
          const ClimateChoice(
            id: 'plant_trees',
            textAr: 'أزرع أشجاراً',
            impact: ImpactLevel.veryPositive,
            scoreChange: 30,
            feedbackAr: 'رائع جداً! الأشجار رئة الكوكب',
          ),
        ],
      ),
      ClimateScenario(
        id: '8',
        titleAr: 'الأجهزة الإلكترونية',
        descriptionAr: 'هاتفك القديم لا يزال يعمل، ماذا تفعل؟',
        imageEmoji: '📱',
        educationalTipAr: 'تصنيع الأجهزة الإلكترونية يستهلك موارد نادرة ويلوث البيئة',
        choices: [
          const ClimateChoice(
            id: 'buy_new',
            textAr: 'أشتري هاتفاً جديداً',
            impact: ImpactLevel.negative,
            scoreChange: -15,
            feedbackAr: 'شراء أجهزة غير ضرورية يزيد النفايات الإلكترونية',
          ),
          const ClimateChoice(
            id: 'keep_using',
            textAr: 'أستمر في استخدامه',
            impact: ImpactLevel.veryPositive,
            scoreChange: 25,
            feedbackAr: 'ممتاز! تقليل الاستهلاك يحمي الموارد',
          ),
        ],
      ),
      ClimateScenario(
        id: '9',
        titleAr: 'المشاركة والتوعية',
        descriptionAr: 'تعلمت معلومة مهمة عن المناخ، ماذا تفعل؟',
        imageEmoji: '📢',
        educationalTipAr: 'نشر الوعي البيئي يضاعف التأثير الإيجابي',
        choices: [
          const ClimateChoice(
            id: 'keep_it',
            textAr: 'أحتفظ بها لنفسي',
            impact: ImpactLevel.neutral,
            scoreChange: 5,
            feedbackAr: 'جيد أن تتعلم، لكن المشاركة أفضل',
          ),
          const ClimateChoice(
            id: 'share_it',
            textAr: 'أشاركها مع أصدقائي وعائلتي',
            impact: ImpactLevel.veryPositive,
            scoreChange: 30,
            feedbackAr: 'رائع! نشر الوعي يغير العالم',
          ),
        ],
      ),
      ClimateScenario(
        id: '10',
        titleAr: 'إعادة التدوير',
        descriptionAr: 'تكسر لعبة قديمة، ماذا تفعل بها؟',
        imageEmoji: '♻️',
        educationalTipAr: 'إعادة التدوير والاستخدام تقلل النفايات والاستهلاك',
        choices: [
          const ClimateChoice(
            id: 'throw_away',
            textAr: 'أرميها في القمامة',
            impact: ImpactLevel.negative,
            scoreChange: -15,
            feedbackAr: 'النفايات تتراكم وتلوث البيئة',
          ),
          const ClimateChoice(
            id: 'recycle_reuse',
            textAr: 'أحاول إصلاحها أو أعيد تدويرها',
            impact: ImpactLevel.veryPositive,
            scoreChange: 25,
            feedbackAr: 'ممتاز! إعادة الاستخدام توفر الموارد',
          ),
        ],
      ),
    ];

    final scenariosPerLevel = (level <= 3) ? 1 : (level <= 6) ? 2 : 3;
    allScenarios.shuffle();
    return allScenarios.take(scenariosPerLevel).toList();
  }
}

class ClimateGameState {
  final int earthHealth;
  final int temperature;
  final String statusAr;
  final Color statusColor;
  final IconData weatherIcon;

  ClimateGameState({
    required this.earthHealth,
    required this.temperature,
    required this.statusAr,
    required this.statusColor,
    required this.weatherIcon,
  });

  factory ClimateGameState.fromHealth(int health) {
    if (health >= 80) {
      return ClimateGameState(
        earthHealth: health,
        temperature: 14 + (100 - health) ~/ 5,
        statusAr: 'كوكب صحي',
        statusColor: const Color(0xFF4CAF50),
        weatherIcon: Icons.wb_sunny,
      );
    } else if (health >= 60) {
      return ClimateGameState(
        earthHealth: health,
        temperature: 14 + (100 - health) ~/ 5,
        statusAr: 'كوكب معتدل',
        statusColor: const Color(0xFF8BC34A),
        weatherIcon: Icons.cloud,
      );
    } else if (health >= 40) {
      return ClimateGameState(
        earthHealth: health,
        temperature: 14 + (100 - health) ~/ 5,
        statusAr: 'كوكب في خطر',
        statusColor: const Color(0xFFFF9800),
        weatherIcon: Icons.cloud_queue,
      );
    } else if (health >= 20) {
      return ClimateGameState(
        earthHealth: health,
        temperature: 14 + (100 - health) ~/ 5,
        statusAr: 'كوكب مهدد',
        statusColor: const Color(0xFFFF5722),
        weatherIcon: Icons.thunderstorm,
      );
    } else {
      return ClimateGameState(
        earthHealth: health,
        temperature: 14 + (100 - health) ~/ 5,
        statusAr: 'كوكب في أزمة',
        statusColor: const Color(0xFFF44336),
        weatherIcon: Icons.warning,
      );
    }
  }
}
