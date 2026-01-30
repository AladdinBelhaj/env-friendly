import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class GameService {
  final SupabaseClient _supabase = Supabase.instance.client;
  late final GenerativeModel _model;

  GameService() {
    final apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
    _model = GenerativeModel(
      model: 'gemini-pro',
      apiKey: apiKey,
    );
  }

  Future<Map<String, dynamic>?> getGameProgress(String gameTheme) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return null;

    final response = await _supabase
        .from('game_progress')
        .select()
        .eq('user_id', userId)
        .eq('game_theme', gameTheme)
        .maybeSingle();

    if (response == null) {
      await _supabase.from('game_progress').insert({
        'user_id': userId,
        'game_theme': gameTheme,
        'current_level': 1,
        'highest_level': 0,
        'total_score': 0,
      });

      return {
        'current_level': 1,
        'highest_level': 0,
        'total_score': 0,
      };
    }

    return response;
  }

  Future<void> updateGameProgress({
    required String gameTheme,
    required int level,
    required int score,
    required bool completed,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    final progress = await getGameProgress(gameTheme);
    if (progress == null) return;

    final currentLevel = progress['current_level'] as int;
    final highestLevel = progress['highest_level'] as int;
    final totalScore = progress['total_score'] as int;

    final newHighestLevel = completed && level > highestLevel ? level : highestLevel;
    final newCurrentLevel = completed ? level + 1 : currentLevel;

    await _supabase
        .from('game_progress')
        .update({
      'current_level': newCurrentLevel,
      'highest_level': newHighestLevel,
      'total_score': totalScore + score,
      'updated_at': DateTime.now().toIso8601String(),
    })
        .eq('user_id', userId)
        .eq('game_theme', gameTheme);
  }

  Future<void> saveLevelAttempt({
    required String gameTheme,
    required int levelNumber,
    required int score,
    required int mistakes,
    required bool completed,
    String? aiFeedback,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    await _supabase.from('level_attempts').insert({
      'user_id': userId,
      'game_theme': gameTheme,
      'level_number': levelNumber,
      'score': score,
      'mistakes': mistakes,
      'completed': completed,
      'ai_feedback': aiFeedback,
    });
  }

  Future<String> generateAIFeedback({
    required String gameTheme,
    required int levelNumber,
    required int mistakes,
    required List<String> mistakeDetails,
    required bool completed,
  }) async {
    try {
      final prompt = '''
أنت مدرب بيئي ذكي يساعد الأطفال على تعلم إدارة النفايات.
اللاعب في المستوى $levelNumber من لعبة إدارة النفايات.

النتيجة:
- عدد الأخطاء: $mistakes
- تفاصيل الأخطاء: ${mistakeDetails.join('، ')}
- هل أكمل المستوى: ${completed ? 'نعم' : 'لا'}

قدم تعليقاً تشجيعياً وتعليمياً باللغة العربية في 2-3 جمل:
1. إذا نجح: امدحه وذكّره بنصيحة بيئية مهمة
2. إذا أخطأ: وضّح الخطأ بلطف وعلّمه الطريقة الصحيحة
3. استخدم لغة بسيطة مناسبة للأطفال

التعليق:
''';

      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);
      return response.text?.trim() ?? 'أحسنت! استمر في التعلم!';
    } catch (e) {
      return completed
          ? 'رائع! لقد أكملت المستوى بنجاح! استمر في حماية البيئة!'
          : 'حاول مرة أخرى! تذكر: كل نوع من النفايات له مكانه الخاص.';
    }
  }

  Future<String> generateMistakeFeedback({
    required String itemName,
    required String correctBin,
    required String wrongBin,
  }) async {
    try {
      final prompt = '''
أنت مدرب بيئي للأطفال. اللاعب وضع "$itemName" في سلة "$wrongBin" بدلاً من "$correctBin".

أعطِ نصيحة قصيرة في جملة واحدة باللغة العربية توضح:
- لماذا هذا خطأ
- ما هو المكان الصحيح

استخدم لغة بسيطة ولطيفة.

النصيحة:
''';

      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);
      return response.text?.trim() ?? 'حاول وضع $itemName في سلة $correctBin المرة القادمة!';
    } catch (e) {
      return 'المكان الصحيح لـ $itemName هو سلة $correctBin!';
    }
  }

  Future<String> generateClimateFeedback({
    required String scenario,
    required String choice,
    required String impact,
    required String educationalTip,
  }) async {
    try {
      final prompt = '''
أنت مستشار بيئي ذكي يساعد الأطفال على فهم التغير المناخي.

السيناريو: $scenario
القرار الذي اتخذه اللاعب: $choice
التأثير: $impact

نصيحة تعليمية: $educationalTip

قدم تعليقاً باللغة العربية في 2-3 جمل يشرح:
1. لماذا هذا القرار جيد أو سيء للمناخ
2. التأثير الفعلي على البيئة
3. نصيحة عملية للمستقبل

استخدم لغة بسيطة وتشجيعية مناسبة للأطفال.

التعليق:
''';

      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);
      return response.text?.trim() ?? educationalTip;
    } catch (e) {
      return educationalTip;
    }
  }

  Future<String> generateClimateLevelSummary({
    required int levelNumber,
    required int earthHealth,
    required int goodChoices,
    required int badChoices,
    required List<String> choiceHistory,
  }) async {
    try {
      final prompt = '''
أنت مستشار بيئي ذكي. اللاعب أنهى المستوى $levelNumber من لعبة التغير المناخي.

النتيجة النهائية:
- صحة الكوكب: $earthHealth%
- قرارات صحيحة: $goodChoices
- قرارات خاطئة: $badChoices

قدم ملخصاً تقييمياً باللغة العربية في 3-4 جمل:
1. تقييم أداء اللاعب بشكل عام
2. التأثير الذي أحدثه على صحة الكوكب
3. نصيحة رئيسية للمستويات القادمة
4. رسالة تشجيعية أو تحفيزية

استخدم لغة إيجابية ومشجعة حتى لو كان الأداء ضعيفاً.

الملخص:
''';

      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);
      return response.text?.trim() ??
          'لقد أكملت المستوى! تذكر أن كل قرار صغير يؤثر على كوكبنا. استمر في التعلم واتخاذ قرارات صديقة للبيئة!';
    } catch (e) {
      return earthHealth >= 50
          ? 'أحسنت! حافظت على صحة كوكبنا. كل قرار بيئي يصنع فرقاً!'
          : 'لا بأس! تعلمنا من أخطائنا. حاول مرة أخرى واتخذ قرارات أفضل للمناخ!';
    }
  }

  Future<String> generateCityBuildingFeedback({
    required String buildingName,
    required String impact,
    required String description,
  }) async {
    try {
      final prompt = '''
أنت مستشار تخطيط مدن مستدام يساعد الأطفال على بناء مدن صديقة للبيئة.

المبنى الذي تم وضعه: $buildingName
الوصف: $description
التأثير: $impact

قدم تعليقاً قصيراً في جملة واحدة باللغة العربية يوضح:
- هل هذا خيار جيد أم سيء للمدينة
- التأثير البيئي الرئيسي

استخدم لغة بسيطة وتشجيعية للأطفال.

التعليق:
''';

      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);
      return response.text?.trim() ?? description;
    } catch (e) {
      return description;
    }
  }

  Future<String> generateCitySummary({
    required int levelNumber,
    required Map<String, int> metrics,
    required int buildingsPlaced,
    required int budgetRemaining,
  }) async {
    try {
      final prompt = '''
أنت مستشار تخطيط مدن مستدام. اللاعب أنهى المستوى $levelNumber من لعبة المدن المستدامة.

نتائج المدينة:
- مستوى الاستدامة: ${metrics['sustainability']}%
- الطاقة: ${metrics['energy']}%
- التلوث: ${metrics['pollution']}%
- السعادة: ${metrics['happiness']}%
- الاقتصاد: ${metrics['economy']}%
- عدد المباني: $buildingsPlaced
- الميزانية المتبقية: $budgetRemaining

قدم تقييماً شاملاً باللغة العربية في 3-4 جمل:
1. تقييم عام لاستدامة المدينة
2. أبرز نقاط القوة (مؤشرات جيدة)
3. أبرز نقاط الضعف (مؤشرات تحتاج تحسين)
4. نصيحة رئيسية للمستويات القادمة

استخدم لغة مشجعة وتعليمية مناسبة للأطفال.

التقييم:
''';

      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);
      return response.text?.trim() ??
          'لقد بنيت مدينة جميلة! تذكر أن التوازن بين البيئة والتطور هو مفتاح المدينة المستدامة.';
    } catch (e) {
      final sustainability = metrics['sustainability'] ?? 50;
      return sustainability >= 60
          ? 'رائع! بنيت مدينة مستدامة. استمر في التوازن بين البيئة والتطور!'
          : 'مدينتك تحتاج المزيد من المباني الخضراء. حاول تقليل التلوث في المستوى القادم!';
    }
  }

  Future<String> generateCleanupSummary({
    required int levelNumber,
    required int objectsRemoved,
    required int targetObjects,
    required int score,
    required bool timeUp,
  }) async {
    try {
      final prompt = '''
أنت معلم بيئي ذكي يساعد الأطفال على تنظيف البيئة. اللاعب أنهى المستوى $levelNumber من لعبة التنظيف التفاعلية.

النتائج:
- النفايات التي تم تنظيفها: $objectsRemoved من $targetObjects
- النقاط المحققة: $score
- هل انتهى الوقت: ${timeUp ? 'نعم' : 'لا'}

قدم تقييماً باللغة العربية في 2-3 جمل:
1. تقييم عام للأداء
2. تحفيز إيجابي (حتى لو لم ينجح)
3. نصيحة للمستقبل

استخدم لغة بسيطة ومشجعة للأطفال.

التقييم:
''';

      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);
      return response.text?.trim() ??
          'أحسنت على محاولتك! التنظيف مهم جداً لحماية بيئتنا!';
    } catch (e) {
      if (objectsRemoved >= targetObjects && !timeUp) {
        return 'رائع جداً! نظفت كل النفايات! الآن البيئة أنظف وأجمل!';
      } else if (timeUp) {
        return 'انتهى الوقت! لا تقلق، حاول مرة أخرى وستحسّن من سرعتك!';
      } else {
        return 'جيد! حاول إيجاد والتقاط كل النفايات في المستوى القادم!';
      }
    }
  }

  Future<String> generatePuzzleFeedback({
    required int puzzleNumber,
    required String question,
    required bool isCorrect,
    required String educationalTip,
  }) async {
    try {
      final prompt = '''
أنت معلم بيئي ذكي يساعد الأطفال على حل الألغاز البيئية. اللاعب أجاب عن اللغز رقم $puzzleNumber بشكل صحيح.

السؤال: $question
الإجابة: صحيحة
المعلومة التعليمية: $educationalTip

قدم تعليقاً تشجيعياً قصيراً في جملة واحدة باللغة العربية يتضمن:
- التهنئة بالإجابة الصحيحة
- معلومة بيئية بسيطة ومفيدة

استخدم لغة مشجعة وحماسية للأطفال.

التعليق:
''';

      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);
      return response.text?.trim() ?? educationalTip;
    } catch (e) {
      return educationalTip;
    }
  }

  Future<String> generatePuzzleGameSummary({
    required int totalScore,
    required int puzzlesSolved,
    required int totalPuzzles,
    required int mistakes,
  }) async {
    try {
      final prompt = '''
أنت معلم بيئي ذكي. اللاعب أنهى لعبة الألغاز البيئية.

النتائج:
- إجمالي النقاط: $totalScore
- عدد الألغاز المحلة: $puzzlesSolved من $totalPuzzles
- عدد الأخطاء: $mistakes

قدم تقييماً شاملاً باللغة العربية في 2-3 جمل:
1. تقييم عام للأداء
2. تحفيز إيجابي (حتى لو كان هناك أخطاء)
3. حقيقة بيئية مثيرة للاهتمام

استخدم لغة بسيطة ومشجعة للأطفال.

التقييم:
''';

      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);
      return response.text?.trim() ??
          'رائع! لقد حللت الألغاز البيئية بذكاء. تذكر أن كل خطوة نحو الحفاظ على البيئة مهمة!';
    } catch (e) {
      if (puzzlesSolved == totalPuzzles) {
        return 'عبقري! حللت كل الألغاز! أنت خبير في البيئة!';
      } else if (puzzlesSolved >= 4) {
        return 'رائع جداً! حللت معظم الألغاز!';
      } else {
        return 'جيد! استمر في التعلم عن البيئة والاستدامة!';
      }
    }
  }


}
