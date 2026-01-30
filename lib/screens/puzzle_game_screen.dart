import 'package:flutter/material.dart';
import 'dart:async';
import '../models/brain_puzzle.dart'; // Assuming the model is here
import '../services/game_service.dart'; // Assuming the service is here

class PuzzleGameScreen extends StatefulWidget {
  final int initialPuzzleNumber;

  const PuzzleGameScreen({super.key, this.initialPuzzleNumber = 1});

  @override
  State<PuzzleGameScreen> createState() => _PuzzleGameScreenState();
}

class _PuzzleGameScreenState extends State<PuzzleGameScreen>
    with TickerProviderStateMixin {
  final GameService _gameService = GameService();

  late PuzzleGameState _gameState;
  late EnvironmentalPuzzle _currentPuzzle;
  late List<EnvironmentalPuzzle> _allPuzzles;

  bool _showHint = false;
  bool _isPuzzleCorrect = false;
  bool _isPuzzleIncorrect = false; // NEW: State for incorrect answer feedback
  bool _showGameComplete = false;
  String? _aiFeedback;
  bool _isProcessing = false;

  late AnimationController _feedbackController;
  Timer? _countdownTimer; // CORRECTED: Removed 'late' and kept nullable

  @override
  void initState() {
    super.initState();
    _feedbackController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _initializeGame();
  }

  @override
  void dispose() {
    _feedbackController.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _initializeGame() {
    _allPuzzles = EnvironmentalPuzzle.getAllPuzzles();
    _gameState = PuzzleGameState.initial(
      _allPuzzles.length,
      initialPuzzleNumber: widget.initialPuzzleNumber,
    );
    // Ensure we don't go out of bounds if initialPuzzleNumber > length
    int puzzleIndex = (widget.initialPuzzleNumber - 1).clamp(0, _allPuzzles.length - 1);
    
    // If we're starting fresh, respect the passed number. If resetting, maybe start at 1?
    // For now, let's assume initializeGame resets to the start configuration requested.
    // However, if we want "Replay" to go back to 1, we might need logic.
    // But the user just wants to see the new level. Let's trust the widget param.
    
    if (widget.initialPuzzleNumber > _allPuzzles.length) {
       puzzleIndex = 0; // Fallback
    }

    _currentPuzzle = _allPuzzles[puzzleIndex];
    _showHint = false;
    _isPuzzleCorrect = false;
    _isPuzzleIncorrect = false;
    _showGameComplete = false;
    _aiFeedback = null;
    _isProcessing = false;
    _startCountdown();
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    // Use the time limit from the current puzzle for the initial countdown
    Duration remaining = Duration(seconds: _currentPuzzle.timeLimit);

    // If the game state already has time remaining, use that instead of resetting to the puzzle's limit
    if (_gameState.timeRemaining.inSeconds > 0) {
      remaining = _gameState.timeRemaining;
    }

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      remaining = Duration(seconds: remaining.inSeconds - 1);

      setState(() {
        _gameState = _gameState.copyWith(timeRemaining: remaining);
      });

      if (remaining.inSeconds <= 0) {
        timer.cancel();
        _endGame();
      }
    });
  }

  void _toggleAnswer(String answerId) {
    if (_isPuzzleCorrect || _isProcessing) return;

    final currentAnswers = List<String>.from(_gameState.selectedAnswers);

    if (currentAnswers.contains(answerId)) {
      currentAnswers.remove(answerId);
    } else {
      currentAnswers.add(answerId);
    }

    setState(() {
      _gameState = _gameState.copyWith(selectedAnswers: currentAnswers);
    });

    _checkPuzzleAnswer();
  }

  void _checkPuzzleAnswer() {
    final currentAnswers = _gameState.selectedAnswers;
    final isSolved = _currentPuzzle.isSolved(currentAnswers);

    if (isSolved) {
      _solvePuzzle();
      return;
    }

    // --- NEW: Logic to immediately check for incorrect selection in tap/count puzzles ---
    if (_currentPuzzle.type == PuzzleType.tapSequence ||
        _currentPuzzle.type == PuzzleType.countItems ||
        _currentPuzzle.type == PuzzleType.findDifference) {

      // Check if any selected answer is an incorrect option
      final incorrectSelection = currentAnswers.any((id) {
        final option = _currentPuzzle.options.firstWhere((opt) => opt.id == id);
        return !option.isCorrect;
      });

      // If an incorrect item is selected, handle it as a mistake immediately
      if (incorrectSelection) {
        _handleIncorrectAnswer();
      }
    }
    // For other types (dragDrop, sortItems, matchPairs), a separate "Submit" button
    // would be needed for the final check.
  }

  void _solvePuzzle() {
    _countdownTimer?.cancel(); // Stop the timer
    setState(() {
      _isPuzzleCorrect = true;
      _isProcessing = true;
    });

    _feedbackController.forward(from: 0);

    Future.delayed(const Duration(milliseconds: 300), () async {
      final newScore = _gameState.score + 750;
      setState(() {
        _gameState = _gameState.copyWith(
          score: newScore,
          isPuzzleSolved: true,
        );
      });

      await _generateFeedback(isCorrect: true);

      await Future.delayed(const Duration(milliseconds: 2500));

      if (!mounted) return;

      if (_gameState.currentPuzzleNumber < _gameState.totalPuzzles) {
        _nextPuzzle();
      } else {
        _endGame();
      }
    });
  }

  // --- NEW: Handle Incorrect Answer ---
  void _handleIncorrectAnswer() {
    _countdownTimer?.cancel(); // Stop the timer

    // Reduce score and increment mistakes (score clamped at 0)
    final newMistakes = _gameState.mistakes + 1;
    final newScore = (_gameState.score - 150).clamp(0, double.infinity).toInt(); // Penalty

    setState(() {
      _isPuzzleIncorrect = true;
      _isProcessing = true;
      _gameState = _gameState.copyWith(
        mistakes: newMistakes,
        score: newScore,
      );
    });

    _feedbackController.forward(from: 0);

    // Provide feedback
    Future.delayed(const Duration(milliseconds: 300), () async {
      await _generateFeedback(isCorrect: false);

      // Wait for feedback to be read, then reset
      await Future.delayed(const Duration(milliseconds: 3000));

      if (mounted) {
        setState(() {
          _aiFeedback = null;
          _isPuzzleIncorrect = false;
          _isProcessing = false;
          // Only reset selection if it's a multi-select type that allows retries
          _gameState = _gameState.copyWith(selectedAnswers: []);
        });
        _startCountdown(); // Resume the timer
      }
    });
  }

  Future<void> _generateFeedback({required bool isCorrect}) async {
    try {
      final feedback = await _gameService.generatePuzzleFeedback(
        puzzleNumber: _currentPuzzle.puzzleNumber,
        question: _currentPuzzle.questionAr,
        isCorrect: isCorrect,
        // Use educational tip for correct, hint for incorrect
        educationalTip: isCorrect ? _currentPuzzle.educationalTipAr : _currentPuzzle.hintAr,
      );

      if (mounted) {
        setState(() => _aiFeedback = feedback);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _aiFeedback = isCorrect ? _currentPuzzle.educationalTipAr : 'خطأ! حاول مرة أخرى.');
      }
    }
  }

  void _nextPuzzle() {
    setState(() {
      _isPuzzleCorrect = false;
      _isPuzzleIncorrect = false;
      _showHint = false;
      _aiFeedback = null;
      _gameState = _gameState.copyWith(
        currentPuzzleNumber: _gameState.currentPuzzleNumber + 1,
        selectedAnswers: [],
      );
      _currentPuzzle = _allPuzzles[_gameState.currentPuzzleNumber - 1];
      _isProcessing = false;
    });
    _startCountdown(); // Start countdown for the new puzzle
  }

  Future<void> _endGame() async {
    _countdownTimer?.cancel();

    if (_showGameComplete) return;

    setState(() => _isProcessing = true);

    final summary = await _gameService.generatePuzzleGameSummary(
      totalScore: _gameState.score,
      puzzlesSolved: _gameState.currentPuzzleNumber,
      totalPuzzles: _gameState.totalPuzzles,
      mistakes: _gameState.mistakes,
    );

    await _gameService.saveLevelAttempt(
      gameTheme: 'brain_puzzles',
      levelNumber: 1,
      score: _gameState.score,
      mistakes: _gameState.mistakes,
      completed: _gameState.currentPuzzleNumber == _gameState.totalPuzzles,
      aiFeedback: summary,
    );

    if (_gameState.currentPuzzleNumber == _gameState.totalPuzzles) {
      await _gameService.updateGameProgress(
        gameTheme: 'brain_puzzles',
        level: 1,
        score: _gameState.score,
        completed: true,
      );
    }

    if (mounted) {
      setState(() {
        _aiFeedback = summary;
        _showGameComplete = true;
        _isProcessing = false;
      });
    }
  }

  void _retryGame() {
    _initializeGame();
  }

  void _toggleHint() {
    setState(() => _showHint = !_showHint);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('لعبة الألغاز الذكية'),
        centerTitle: true,
        backgroundColor: const Color(0xFF673AB7),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Stack(
        children: [
          Column(
            children: [
              _buildTopBar(),
              Expanded(
                child: _buildPuzzleContent(),
              ),
            ],
          ),
          if (_showGameComplete) _buildGameCompleteDialog(),
          if (_isPuzzleCorrect && _aiFeedback != null) _buildCorrectFeedback(),
          if (_isPuzzleIncorrect && _aiFeedback != null) _buildIncorrectFeedback(), // NEW
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    final minutes = _gameState.timeRemaining.inMinutes;
    final seconds = _gameState.timeRemaining.inSeconds % 60;
    final progressPercent = _gameState.getProgressPercentage();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF673AB7),
            const Color(0xFF9C27B0),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'اللغز',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    '${_gameState.currentPuzzleNumber}/${_gameState.totalPuzzles}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'النقاط',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    '${_gameState.score}',
                    style: TextStyle(
                      color: _gameState.getScoreColor(),
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'الوقت',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    '$minutes:${seconds.toString().padLeft(2, '0')}',
                    style: TextStyle(
                      color: _gameState.timeRemaining.inSeconds <= 30
                          ? Colors.red
                          : Colors.greenAccent,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progressPercent / 100,
              minHeight: 8,
              backgroundColor: Colors.white.withOpacity(0.2),
              valueColor: const AlwaysStoppedAnimation<Color>(
                Colors.greenAccent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPuzzleContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildPuzzleCard(),
          const SizedBox(height: 24),
          _buildAnswerOptions(), // Wrapper calls the specific builder
          const SizedBox(height: 16),
          _buildHintButton(),
        ],
      ),
    );
  }

  Widget _buildPuzzleCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          const SizedBox(height: 16),
          Text(
            'اللغز ${_currentPuzzle.puzzleNumber}',
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _currentPuzzle.questionAr,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              height: 1.4,
            ),
          ),
          if (_showHint) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Colors.amber,
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lightbulb, color: Colors.amber, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _currentPuzzle.hintAr,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.amber,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // --- NEW: Wrapper for Answer Options based on Puzzle Type ---
  Widget _buildAnswerOptions() {
    switch (_currentPuzzle.type) {
      case PuzzleType.tapSequence:
      case PuzzleType.countItems:
      case PuzzleType.findDifference:
        return _buildMultiSelectOptions();
      case PuzzleType.dragDrop:
        return _buildDragDropContent();
      case PuzzleType.sortItems:
        return _buildSortItemsContent();
      case PuzzleType.matchPairs:
        return _buildMatchPairsContent();
      case PuzzleType.interactive:
        if (_currentPuzzle.id == 'puzzle_clouds' || _currentPuzzle.id == 'puzzle_1') {
          return CloudPuzzleWidget(
            onSolved: () {
              if (!_isPuzzleCorrect) {
                 _solvePuzzle();
              }
            },
          );
        } else if (_currentPuzzle.id == 'puzzle_river') {
          return RiverPuzzleWidget(
             onSolved: () {
              if (!_isPuzzleCorrect) {
                 _solvePuzzle();
              }
             }
          );
        } else if (_currentPuzzle.id == 'puzzle_solar') {
          return SolarPuzzleWidget(
            onSolved: () {
              if (!_isPuzzleCorrect) {
                 _solvePuzzle();
              }
            },
          );
        }
        return const SizedBox.shrink();
    }
  }

  // --- Renamed & Used for Tap/Count/FindDifference ---
  Widget _buildMultiSelectOptions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'الإجابات (اختر الخيارات الصحيحة):',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 12),
        ...List.generate(
          _currentPuzzle.options.length,
              (index) {
            final option = _currentPuzzle.options[index];
            final isSelected =
            _gameState.selectedAnswers.contains(option.id);

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GestureDetector(
                // Disable tapping if processing or solved
                onTap: _isProcessing || _isPuzzleCorrect
                    ? null
                    : () => _toggleAnswer(option.id),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF673AB7).withOpacity(0.15)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF673AB7)
                          : Colors.grey.shade300,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFF673AB7)
                                : Colors.grey,
                            width: 2,
                          ),
                          color: isSelected
                              ? const Color(0xFF673AB7)
                              : Colors.transparent,
                        ),
                        child: isSelected
                            ? const Icon(
                          Icons.check,
                          color: Colors.white,
                          size: 16,
                        )
                            : null,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          option.labelAr,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: isSelected
                                ? const Color(0xFF673AB7)
                                : Colors.black,
                          ),
                        ),
                      ),
                      if (isSelected)
                        const Icon(
                          Icons.check_circle,
                          color: Color(0xFF673AB7),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  // --- Placeholder Widgets for Complex Types ---
  Widget _buildSortItemsContent() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: const Center(
        child: Text(
          'تحدي: ترتيب العناصر (غير متاح حاليًا)',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.red,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildDragDropContent() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: const Center(
        child: Text(
          'تحدي: سحب وإفلات (غير متاح حاليًا)',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.blue,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildMatchPairsContent() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.purple.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.purple.shade200),
      ),
      child: const Center(
        child: Text(
          'تحدي: مطابقة الأزواج (غير متاح حاليًا)',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.purple,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
  // --- End Placeholder Widgets ---

  Widget _buildHintButton() {
    // Disable if solving, processing, or showing feedback
    final isDisabled = _isProcessing || _isPuzzleCorrect || _isPuzzleIncorrect;

    return ElevatedButton.icon(
      onPressed: isDisabled ? null : _toggleHint,
      icon: Icon(_showHint ? Icons.lightbulb : Icons.lightbulb_outline),
      label: Text(_showHint ? 'إخفاء التلميح' : 'اطلب تلميح'),
      style: ElevatedButton.styleFrom(
        backgroundColor:
        _showHint ? Colors.amber.shade600 : const Color(0xFF673AB7),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Widget _buildCorrectFeedback() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        // Fades in/out for a smoother transition
        color: Colors.green.withOpacity(0.9),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            const SizedBox(height: 8),
            // Mascot integration
            Image.asset('assets/images/mascotte.png', height: 80),
            const SizedBox(height: 8),
            const Icon(Icons.check_circle, color: Colors.white, size: 40),
            const SizedBox(height: 8),
            const Text(
              'إجابة صحيحة! (+750 نقطة)',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (_aiFeedback != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _aiFeedback!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ... (previous code)

  Widget _buildIncorrectFeedback() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        color: Colors.red.withOpacity(0.9),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            const SizedBox(height: 8),
             // Mascot integration
            Image.asset('assets/images/mascotte.png', height: 80),
            const SizedBox(height: 8),
            const Icon(Icons.cancel, color: Colors.white, size: 40),
            const SizedBox(height: 8),
            const Text(
              'إجابة خاطئة! (-150 نقطة)',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (_aiFeedback != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _aiFeedback!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // --- NEW: Cloud Puzzle Widget ---


  Widget _buildGameCompleteDialog() {
    final isPerfect = _gameState.currentPuzzleNumber == _gameState.totalPuzzles;

    return Container(
      color: Colors.black54,
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(32),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isPerfect ? Icons.emoji_events : Icons.check,
                  size: 64,
                  color: isPerfect ? Colors.amber : const Color(0xFF673AB7),
                ),
                const SizedBox(height: 16),
                // Mascot integration
                Image.asset('assets/images/mascotte.png', height: 120),
                const SizedBox(height: 16),
                Text(
                  isPerfect ? 'عبقري!' : 'لقد انتهيت!',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF673AB7),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF673AB7).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${_gameState.score}',
                        style: const TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF673AB7),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'النقاط الإجمالية',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildScoreStat(
                            '${_gameState.currentPuzzleNumber}/${_gameState.totalPuzzles}',
                            'الألغاز المحلة',
                          ),
                          _buildScoreStat(
                            '${_gameState.mistakes}',
                            'الأخطاء',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (_aiFeedback != null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _aiFeedback!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        height: 1.5,
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _retryGame,
                  icon: const Icon(Icons.replay),
                  label: const Text('لعب مجدداً'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF673AB7),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.home),
                  label: const Text('العودة للرئيسية'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF673AB7),
                    side: const BorderSide(
                      color: Color(0xFF673AB7),
                      width: 2,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScoreStat(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF673AB7),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }
}

class CloudPuzzleWidget extends StatefulWidget {
  final VoidCallback onSolved;

  const CloudPuzzleWidget({super.key, required this.onSolved});

  @override
  State<CloudPuzzleWidget> createState() => _CloudPuzzleWidgetState();
}



class _CloudPuzzleWidgetState extends State<CloudPuzzleWidget> with SingleTickerProviderStateMixin {
  // Use nullable offsets to indicate "initial state" (centered)
  Offset? cloud1Pos;
  Offset? cloud2Pos;
  Offset? cloud3Pos;

  bool isSunDataRevealed = false;
  double plantGrowth = 0.0; // 0.0 to 1.0

  late AnimationController _growthController;

  @override
  void initState() {
    super.initState();
    _growthController = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 2)
    )..addListener(() {
      setState(() {
        plantGrowth = _growthController.value;
      });
    });
  }

  @override
  void dispose() {
    _growthController.dispose();
    super.dispose();
  }

  void checkSunVisibility(double centerX) {
    // Sun center is at (centerX, 80)
    // Cloud center is pos + (50, 30) because width=100, height=60
    final sunCenter = Offset(centerX, 80);
    const safeDistance = 100.0; // Increased required distance

    // Helper to get effective position
    Offset getCenter(Offset? pos) {
      if (pos == null) return sunCenter; // If null, it's ON the sun roughly
      return pos + const Offset(50, 30);
    }

    double dist1 = (getCenter(cloud1Pos) - sunCenter).distance;
    double dist2 = (getCenter(cloud2Pos) - sunCenter).distance;
    double dist3 = (getCenter(cloud3Pos) - sunCenter).distance;

    if (dist1 > safeDistance && dist2 > safeDistance && dist3 > safeDistance) {
      if (!isSunDataRevealed) {
        startGrowth();
      }
    }
  }

  void startGrowth() {
    setState(() {
      isSunDataRevealed = true;
    });
    _growthController.forward().then((_) {
       widget.onSolved();
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final centerX = constraints.maxWidth / 2;
        
        // Initial positions centered on the sun (which is at top:40, center width)
        // Cloud width 100. CenterX - 50 puts it exactly middle.
        
        final effectiveCloud1 = cloud1Pos ?? Offset(centerX - 50, 40);
        final effectiveCloud2 = cloud2Pos ?? Offset(centerX - 80, 50); // Slight overlap
        final effectiveCloud3 = cloud3Pos ?? Offset(centerX - 20, 60);

        return Container(
          height: 350,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.blue.shade300),
            image: const DecorationImage(
              image: AssetImage('assets/images/bg_first.jpg'),
              fit: BoxFit.cover,
            ),
          ),
          child: Stack(
            children: [
              // 1. The Sun (Goal)
              Positioned(
                top: 40,
                left: 0,
                right: 0,
                child: GestureDetector(
                  onTap: () {
                    // Misleading interaction
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('الشمس ساخنة جداً! لا يمكنك لمسها.', textAlign: TextAlign.right),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  },
                  child: Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 1000),
                      width: 100, // Slightly larger for the image
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: isSunDataRevealed 
                                ? Colors.orangeAccent.withOpacity(0.6) 
                                : Colors.transparent, 
                            blurRadius: isSunDataRevealed ? 60 : 0,
                            spreadRadius: isSunDataRevealed ? 20 : 0,
                          )
                        ],
                      ),
                      child: Image.asset('assets/images/sun.png', fit: BoxFit.contain),
                    ),
                  ),
                ),
              ),

              // 2. The Plants (Bottom)
              Positioned(
                bottom: 20,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _buildPlant(Colors.green),
                    _buildPlant(Colors.teal),
                    _buildPlant(Colors.lightGreen),
                  ],
                ),
              ),

              // 3. Draggable Clouds
              Positioned(
                left: effectiveCloud1.dx,
                top: effectiveCloud1.dy,
                child: _buildCloud(effectiveCloud1, (newPos) {
                  setState(() => cloud1Pos = newPos);
                  checkSunVisibility(centerX);
                }),
              ),
              Positioned(
                left: effectiveCloud2.dx,
                top: effectiveCloud2.dy,
                child: _buildCloud(effectiveCloud2, (newPos) {
                  setState(() => cloud2Pos = newPos);
                  checkSunVisibility(centerX);
                }),
              ),
              Positioned(
                left: effectiveCloud3.dx,
                top: effectiveCloud3.dy,
                child: _buildCloud(effectiveCloud3, (newPos) {
                  setState(() => cloud3Pos = newPos);
                  checkSunVisibility(centerX);
                }),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPlant(Color color) {
    // Height grows from 20 to 100
    final currentHeight = 20.0 + (80.0 * plantGrowth);
    
    return GestureDetector(
      onTap: () {
         // Misleading interaction
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('النباتات تحتاج شيئاً لتنمو...', textAlign: TextAlign.right),
              duration: Duration(seconds: 1),
            ),
          );
      },
      child: Container(
        width: 40,
        height: currentHeight,
        alignment: Alignment.bottomCenter,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (plantGrowth > 0.5)
              const Icon(Icons.local_florist, color: Colors.pink, size: 20),
            Expanded(
              child: Container(
                width: 10,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCloud(Offset currentPos, Function(Offset) onDragUpdate) {
    return GestureDetector(
      onPanUpdate: (details) {
         onDragUpdate(currentPos + details.delta); 
      },
      child: Image.asset(
        'assets/images/cloud.png',
        width: 120, // Increased size slightly for better touch target
        height: 80,
        fit: BoxFit.contain,
      ),
    );
  }
}

class RiverPuzzleWidget extends StatefulWidget {
  final VoidCallback onSolved;

  const RiverPuzzleWidget({super.key, required this.onSolved});

  @override
  State<RiverPuzzleWidget> createState() => _RiverPuzzleWidgetState();
}

class _RiverPuzzleWidgetState extends State<RiverPuzzleWidget> {
  bool isFishVisible = false;
  
  // Use Alignment to guarantee visibility within the container relative to center.
  // Y: -1.0 (Top) to 1.0 (Bottom). 0.0 (Center).
  // User wants them "up" but visible. Let's aim for -0.4 to 0.1 range.
  // User also wants them narrower (closer width). X: -0.3 to 0.3 range.
  List<Alignment> trashAlignments = [
    const Alignment(-0.3, -0.4),
    const Alignment(0.25, -0.5),
    const Alignment(-0.1, -0.1),
    const Alignment(0.35, -0.2),
    const Alignment(0.05, -0.6),
  ];

  // Fish appear in similar zones
  final List<Alignment> fishAlignments = [
    const Alignment(-0.2, -0.3),
    const Alignment(0.2, -0.2),
    const Alignment(0.0, -0.1),
  ];

  void _removeTrash(int index) {
    if (isFishVisible) return; 

    setState(() {
      trashAlignments.removeAt(index);
    });

    if (trashAlignments.isEmpty) {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (!mounted) return;
        setState(() {
          isFishVisible = true;
        });
        
        Future.delayed(const Duration(seconds: 2), () {
          if (!mounted) return;
          widget.onSolved();
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 350,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blue.shade300),
        image: const DecorationImage(
          image: AssetImage('assets/images/river.jpg'), 
          fit: BoxFit.cover,
        ),
      ),
      child: Stack(
        children: [
          // 1. Fish (Appears after trash leaves)
          if (isFishVisible)
            ...fishAlignments.asMap().entries.map((entry) {
              final idx = entry.key;
              final align = entry.value;
              return Align(
                alignment: align,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: Duration(milliseconds: 800 + (idx * 200)),
                  curve: Curves.elasticOut,
                  builder: (context, value, child) {
                    return Transform.scale(
                      scale: value,
                      child: child,
                    );
                  },
                  child: Image.asset(
                    'assets/images/fish.png',
                    width: 60,
                    height: 40,
                  ),
                ),
              );
            }),

          // 2. Trash items
          ...trashAlignments.asMap().entries.map((entry) {
            final idx = entry.key;
            final align = entry.value;
            return Align(
              // Key needs to be unique to the ITEM, not the index if list changes?
              // Actually if we remove at index, re-rendering with shifting indices is fine for simple removal.
              alignment: align,
              child: GestureDetector(
                key: ValueKey('trash_$idx'), 
                onTap: () => _removeTrash(idx),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 1.0, end: 1.1),
                  duration: const Duration(milliseconds: 1000),
                  curve: Curves.easeInOut,
                  builder: (context, scale, child) {
                    return Transform.scale(scale: scale, child: child);
                  },
                  onEnd: () {},
                  child: Container(
                    // Add a glow/shadow to ensure visibility against background
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 10,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Image.asset(
                      'assets/images/trash.png',
                      width: 60,
                      height: 60,
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class SolarPuzzleWidget extends StatefulWidget {
  final VoidCallback onSolved;
  const SolarPuzzleWidget({super.key, required this.onSolved});

  @override
  State<SolarPuzzleWidget> createState() => _SolarPuzzleWidgetState();
}

class _SolarPuzzleWidgetState extends State<SolarPuzzleWidget> {
  double _rotation = 0.0; 
  double _batteryLevel = 0.0;
  bool _isCharging = false;
  late Timer _chargeTimer;

  // Target angle: Sun is Top Right. 
  final double _targetAngle = 3.14159 / 4; // 45 degrees
  final double _tolerance = 0.5; // Generous tolerance

  @override
  void initState() {
    super.initState();
    _chargeTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (_isCharging && _batteryLevel < 1.0) {
        setState(() {
          _batteryLevel += 0.04; // Charge in ~2.5 seconds
          if (_batteryLevel >= 1.0) {
            _batteryLevel = 1.0;
            _onWin();
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _chargeTimer.cancel();
    super.dispose();
  }

  void _onWin() {
    _chargeTimer.cancel();
    // Turn on lights or show feedback
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) widget.onSolved();
    });
  }

  void _updateRotation(DragUpdateDetails details) {
    setState(() {
      _rotation += details.delta.dx * 0.01;
      _checkAlignment();
    });
  }

  void _checkAlignment() {
    // Normalize current rotation to 0..2pi roughly
    double current = _rotation % (2 * 3.14159);
    if (current < 0) current += 2 * 3.14159; 

    // Target is around 45 deg (0.78 rad)
    // Distance check on circle
    double diff = (current - _targetAngle).abs();
    if (diff > 3.14159) diff = 2 * 3.14159 - diff;

    bool aligned = diff < _tolerance;
    
    // Feedback on alignment state change
    if (aligned != _isCharging) {
      setState(() {
        _isCharging = aligned;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 400,
      decoration: BoxDecoration(
        color: Colors.lightBlue.shade100, 
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blue.shade300),
      ),
      child: Stack(
        children: [
          // 1. Sun (Top Right)
          Positioned(
            top: 20,
            right: 20,
            child: Image.asset(
              'assets/images/sun.png',
              width: 100, // Slightly larger than the 80 icon
              height: 100,
            ),
          ),

          // 2. Ground
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 100,
            child: Container(color: Colors.green.shade300),
          ),

          // 3. House & Solar Panel
          Positioned(
            bottom: 20,
            left: 0,
            right: 0,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Solar Panel (Rotatable)
                  GestureDetector(
                    onPanUpdate: _updateRotation,
                    child: Transform.rotate(
                      angle: _rotation,
                      child: Container(
                        width: 100,
                        height: 60,
                        decoration: BoxDecoration(
                          color: Colors.black87,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _isCharging ? Colors.yellowAccent : Colors.grey,
                            width: 3,
                          ),
                          boxShadow: [
                             if (_isCharging)
                              BoxShadow(color: Colors.yellow.withOpacity(0.6), blurRadius: 15, spreadRadius: 2)
                          ],
                        ),
                        child: const Icon(Icons.grid_view, color: Colors.white24, size: 40),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // House Icon
                  Icon(
                    Icons.home, 
                    size: 160, 
                    color: Colors.brown.shade400
                  ),
                ],
              ),
            ),
          ),

          // 4. Lights (Windows) - Visual Feedback
          Positioned(
             bottom: 80,
             left: 0,
             right: 0,
             child: Row(
               mainAxisAlignment: MainAxisAlignment.center,
               children: [
                 Icon(Icons.window, color: _batteryLevel >= 1.0 ? Colors.yellow : Colors.blueGrey.shade800, size: 40),
                 const SizedBox(width: 40),
                 Icon(Icons.window, color: _batteryLevel >= 1.0 ? Colors.yellow : Colors.blueGrey.shade800, size: 40),
               ],
             ),
          ),

          // 5. Battery Indicator
          Positioned(
            top: 20,
            left: 20,
            child: Column(
              children: [
                const Text("Battery", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                const SizedBox(height: 5),
                Container(
                  width: 24,
                  height: 100,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.blueGrey),
                    borderRadius: BorderRadius.circular(4),
                    color: Colors.white70,
                  ),
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    width: 24,
                    height: 100 * _batteryLevel,
                    color: _batteryLevel >= 1.0 ? Colors.green : Colors.lightGreenAccent,
                  ),
                ),
                if (_isCharging)
                  const Padding(
                    padding: EdgeInsets.only(top: 5),
                    child: Icon(Icons.bolt, color: Colors.amber, size: 24),
                  ),
              ],
            ),
          ),
          

        ],
      ),
    );
  }
}