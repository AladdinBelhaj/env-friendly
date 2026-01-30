import 'package:flutter/material.dart';

enum PuzzleType {
  dragDrop,
  tapSequence,
  countItems,
  findDifference,
  sortItems,
  matchPairs,
  interactive,
}

class PuzzleOption {
  final String id;
  final String labelAr;
  final String? hint;
  final bool isCorrect;
  final Offset? position;

  const PuzzleOption({
    required this.id,
    required this.labelAr,
    this.hint,
    required this.isCorrect,
    this.position,
  });

  PuzzleOption copyWith({
    String? id,
    String? labelAr,
    String? hint,
    bool? isCorrect,
    Offset? position,
  }) {
    return PuzzleOption(
      id: id ?? this.id,
      labelAr: labelAr ?? this.labelAr,
      hint: hint ?? this.hint,
      isCorrect: isCorrect ?? this.isCorrect,
      position: position ?? this.position,
    );
  }
}

class EnvironmentalPuzzle {
  final String id;
  final int puzzleNumber;
  final String questionAr;
  final String hintAr;
  final String educationalTipAr;
  final PuzzleType type;
  final List<PuzzleOption> options;
  final List<String> correctAnswerIds;
  final int timeLimit;
  final String descriptionImagePath;

  const EnvironmentalPuzzle({
    required this.id,
    required this.puzzleNumber,
    required this.questionAr,
    required this.hintAr,
    required this.educationalTipAr,
    required this.type,
    required this.options,
    required this.correctAnswerIds,
    required this.timeLimit,
    required this.descriptionImagePath,
  });

  bool isSolved(List<String> selectedIds) {
    if (selectedIds.length != correctAnswerIds.length) return false;
    return selectedIds.toSet().containsAll(correctAnswerIds);
  }

  static List<EnvironmentalPuzzle> getAllPuzzles() {
    return [
      EnvironmentalPuzzle(
        id: 'puzzle_1',
        puzzleNumber: 1,
        questionAr: 'ساعد النباتات على النمو!',
        hintAr: 'النباتات تحتاج شيئاً من السماء...',
        educationalTipAr: 'ضوء الشمس ضروري لعملية التمثيل الضوئي ونمو النباتات',
        type: PuzzleType.interactive,
        options: [], // Not used for this interactive type
        correctAnswerIds: ['sun_revealed'],
        timeLimit: 60,
        descriptionImagePath: 'assets/images/nature_scene.png',
      ),
      EnvironmentalPuzzle(
        id: 'puzzle_river',
        puzzleNumber: 2,
        questionAr: 'نظف النهر!',
        hintAr: 'المياه الراكدة تجمع النفايات. نحتاج لتدفق المياه...',
        educationalTipAr: 'جريان المياه الطبيعي يساعد في تنظيف النهر والحفاظ على الحياة السمكية',
        type: PuzzleType.interactive,
        options: [],
        correctAnswerIds: ['river_clean'],
        timeLimit: 60,
        descriptionImagePath: 'assets/images/river.png',
      ),
      // Level 3: Save Energy
      EnvironmentalPuzzle(
        id: 'puzzle_solar',
        puzzleNumber: 3,
        questionAr: 'نحتاج إلى طاقة نظيفة! قم بتوجيه اللوحة الشمسية لشحن البطارية.',
        hintAr: 'أدر اللوحة الشمسية لتواجه الشمس.',
        educationalTipAr: 'الطاقة الشمسية هي مصدر نظيف ومتجدد للطاقة يقلل من التلوث.',
        type: PuzzleType.interactive,
        options: [],
        correctAnswerIds: ['solar_solved'],
        timeLimit: 60,
        descriptionImagePath: 'assets/images/solar_panel.png',
      ),
    ];
  }

  static EnvironmentalPuzzle getPuzzleByNumber(int number) {
    final puzzles = getAllPuzzles();
    if (number > 0 && number <= puzzles.length) {
      return puzzles[number - 1];
    }
    return puzzles[0];
  }
}

class PuzzleGameState {
  final int currentPuzzleNumber;
  final int totalPuzzles;
  final int score;
  final int mistakes;
  final Duration timeRemaining;
  final bool isGameComplete;
  final bool isPuzzleSolved;
  final List<String> selectedAnswers;

  const PuzzleGameState({
    required this.currentPuzzleNumber,
    required this.totalPuzzles,
    required this.score,
    required this.mistakes,
    required this.timeRemaining,
    required this.isGameComplete,
    required this.isPuzzleSolved,
    required this.selectedAnswers,
  });

  factory PuzzleGameState.initial(int totalPuzzles, {int initialPuzzleNumber = 1}) {
    return PuzzleGameState(
      currentPuzzleNumber: initialPuzzleNumber,
      totalPuzzles: totalPuzzles,
      score: 0,
      mistakes: 0,
      timeRemaining: const Duration(minutes: 5),
      isGameComplete: false,
      isPuzzleSolved: false,
      selectedAnswers: [],
    );
  }

  PuzzleGameState copyWith({
    int? currentPuzzleNumber,
    int? totalPuzzles,
    int? score,
    int? mistakes,
    Duration? timeRemaining,
    bool? isGameComplete,
    bool? isPuzzleSolved,
    List<String>? selectedAnswers,
  }) {
    return PuzzleGameState(
      currentPuzzleNumber: currentPuzzleNumber ?? this.currentPuzzleNumber,
      totalPuzzles: totalPuzzles ?? this.totalPuzzles,
      score: score ?? this.score,
      mistakes: mistakes ?? this.mistakes,
      timeRemaining: timeRemaining ?? this.timeRemaining,
      isGameComplete: isGameComplete ?? this.isGameComplete,
      isPuzzleSolved: isPuzzleSolved ?? this.isPuzzleSolved,
      selectedAnswers: selectedAnswers ?? this.selectedAnswers,
    );
  }

  double getProgressPercentage() {
    return (currentPuzzleNumber / totalPuzzles * 100).clamp(0, 100);
  }

  Color getScoreColor() {
    if (score >= 4500) return const Color(0xFF4CAF50);
    if (score >= 3000) return const Color(0xFF8BC34A);
    if (score >= 1500) return const Color(0xFFFFEB3B);
    return const Color(0xFFFF9800);
  }
}
