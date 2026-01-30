import 'package:flutter/material.dart';
import 'dart:async';
import '../models/climate_scenario.dart';
import '../services/game_service.dart';

class ClimateGameScreen extends StatefulWidget {
  final int initialLevel;

  const ClimateGameScreen({
    super.key,
    this.initialLevel = 1,
  });

  @override
  State<ClimateGameScreen> createState() => _ClimateGameScreenState();
}

class _ClimateGameScreenState extends State<ClimateGameScreen>
    with TickerProviderStateMixin {
  final GameService _gameService = GameService();

  late int _currentLevel;
  late List<ClimateScenario> _scenarios;
  int _currentScenarioIndex = 0;

  int _earthHealth = 100;
  int _score = 0;
  int _goodChoices = 0;
  int _badChoices = 0;
  List<String> _choiceHistory = [];

  String? _feedbackMessage;
  String? _aiFeedback;
  bool _isProcessing = false;
  bool _showLevelComplete = false;
  bool _levelCompleted = false;

  late AnimationController _earthAnimController;
  late AnimationController _feedbackController;
  late Animation<double> _earthScale;

  @override
  void initState() {
    super.initState();
    _currentLevel = widget.initialLevel;

    _earthAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _feedbackController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _earthScale = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _earthAnimController, curve: Curves.easeInOut),
    );

    _initializeLevel();
  }

  @override
  void dispose() {
    _earthAnimController.dispose();
    _feedbackController.dispose();
    super.dispose();
  }

  void _initializeLevel() {
    setState(() {
      _scenarios = ClimateScenario.getLevelScenarios(_currentLevel);
      _currentScenarioIndex = 0;
      _earthHealth = 100;
      _score = 0;
      _goodChoices = 0;
      _badChoices = 0;
      _choiceHistory = [];
      _feedbackMessage = null;
      _aiFeedback = null;
      _showLevelComplete = false;
      _levelCompleted = false;
    });
  }

  Future<void> _handleChoiceSelected(ClimateChoice choice) async {
    if (_isProcessing || _levelCompleted) return;

    setState(() => _isProcessing = true);

    final scenario = _scenarios[_currentScenarioIndex];

    final healthChange = choice.scoreChange;
    final newHealth = (_earthHealth + healthChange).clamp(0, 100);

    setState(() {
      _earthHealth = newHealth;
      _score += choice.scoreChange.abs();

      if (choice.impact == ImpactLevel.positive ||
          choice.impact == ImpactLevel.veryPositive) {
        _goodChoices++;
      } else if (choice.impact == ImpactLevel.negative ||
          choice.impact == ImpactLevel.veryNegative) {
        _badChoices++;
      }

      _choiceHistory.add('${scenario.titleAr}: ${choice.textAr}');
      _feedbackMessage = choice.feedbackAr;
    });

    if (healthChange > 0) {
      _earthAnimController.forward(from: 0).then((_) {
        _earthAnimController.reverse();
      });
    }

    _feedbackController.forward(from: 0);

    final aiDetailedFeedback = await _gameService.generateClimateFeedback(
      scenario: scenario.titleAr,
      choice: choice.textAr,
      impact: choice.impact.toString(),
      educationalTip: scenario.educationalTipAr,
    );

    setState(() => _aiFeedback = aiDetailedFeedback);

    await Future.delayed(const Duration(milliseconds: 3500));

    if (!_levelCompleted) {
      if (_currentScenarioIndex < _scenarios.length - 1) {
        setState(() {
          _currentScenarioIndex++;
          _feedbackMessage = null;
          _aiFeedback = null;
        });
        setState(() => _isProcessing = false);
      } else {
        await _completeLevel();
      }
    }
  }

  Future<void> _completeLevel() async {
    if (_levelCompleted) return;

    setState(() {
      _levelCompleted = true;
      _isProcessing = true;
    });

    final completed = _earthHealth >= 50;

    final aiSummary = await _gameService.generateClimateLevelSummary(
      levelNumber: _currentLevel,
      earthHealth: _earthHealth,
      goodChoices: _goodChoices,
      badChoices: _badChoices,
      choiceHistory: _choiceHistory,
    );

    await _gameService.saveLevelAttempt(
      gameTheme: 'climate_change',
      levelNumber: _currentLevel,
      score: _score,
      mistakes: _badChoices,
      completed: completed,
      aiFeedback: aiSummary,
    );

    if (completed) {
      await _gameService.updateGameProgress(
        gameTheme: 'climate_change',
        level: _currentLevel,
        score: _score,
        completed: true,
      );
    }

    setState(() {
      _feedbackMessage = null;
      _aiFeedback = aiSummary;
      _showLevelComplete = true;
    });
  }

  void _nextLevel() {
    setState(() {
      _currentLevel++;
      _showLevelComplete = false;
    });
    _initializeLevel();
  }

  void _retryLevel() {
    setState(() => _showLevelComplete = false);
    _initializeLevel();
  }

  @override
  Widget build(BuildContext context) {
    final gameState = ClimateGameState.fromHealth(_earthHealth);

    return Scaffold(
      backgroundColor: const Color(0xFFE3F2FD),
      appBar: AppBar(
        title: Text('المستوى $_currentLevel - التغير المناخي'),
        centerTitle: true,
        backgroundColor: const Color(0xFF2196F3),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Stack(
        children: [
          Column(
            children: [
              _buildEarthStatusBar(gameState),
              _buildProgressIndicator(),
              Expanded(
                child: _buildScenarioCard(),
              ),
            ],
          ),
          if (_feedbackMessage != null || _aiFeedback != null)
            _buildFeedbackOverlay(),
          if (_showLevelComplete) _buildLevelCompleteDialog(),
        ],
      ),
    );
  }

  Widget _buildEarthStatusBar(ClimateGameState gameState) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF2196F3),
            gameState.statusColor,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatusItem(
                icon: Icons.public,
                label: 'صحة الكوكب',
                value: '${gameState.earthHealth}%',
                color: Colors.white,
              ),
              ScaleTransition(
                scale: _earthScale,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    gameState.weatherIcon,
                    size: 48,
                    color: Colors.white,
                  ),
                ),
              ),
              _buildStatusItem(
                icon: Icons.thermostat,
                label: 'الحرارة',
                value: '${gameState.temperature}°C',
                color: Colors.white,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              gameState.statusAr,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: _earthHealth / 100,
              minHeight: 20,
              backgroundColor: Colors.white.withOpacity(0.3),
              valueColor: AlwaysStoppedAnimation<Color>(
                _earthHealth >= 70
                    ? Colors.green
                    : _earthHealth >= 40
                    ? Colors.orange
                    : Colors.red,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: color.withOpacity(0.9),
            fontSize: 12,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildProgressIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      color: Colors.white,
      child: Row(
        children: [
          Text(
            'السيناريو ${_currentScenarioIndex + 1} من ${_scenarios.length}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 20),
              const SizedBox(width: 4),
              Text('$_goodChoices', style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 16),
              const Icon(Icons.cancel, color: Colors.red, size: 20),
              const SizedBox(width: 4),
              Text('$_badChoices', style: const TextStyle(fontSize: 16)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScenarioCard() {
    if (_scenarios.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final scenario = _scenarios[_currentScenarioIndex];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Card(
            elevation: 8,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Text(
                    scenario.imageEmoji,
                    style: const TextStyle(fontSize: 80),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    scenario.titleAr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1976D2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    scenario.descriptionAr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 16),
                  const Text(
                    'اختر قرارك:',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...scenario.choices.map((choice) => _buildChoiceButton(choice)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.lightbulb, color: Color(0xFF4CAF50)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    scenario.educationalTipAr,
                    style: const TextStyle(
                      fontSize: 14,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChoiceButton(ClimateChoice choice) {
    Color getChoiceColor() {
      switch (choice.impact) {
        case ImpactLevel.veryPositive:
          return const Color(0xFF4CAF50);
        case ImpactLevel.positive:
          return const Color(0xFF8BC34A);
        case ImpactLevel.neutral:
          return const Color(0xFF9E9E9E);
        case ImpactLevel.negative:
          return const Color(0xFFFF9800);
        case ImpactLevel.veryNegative:
          return const Color(0xFFF44336);
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ElevatedButton(
        onPressed: _isProcessing ? null : () => _handleChoiceSelected(choice),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF1976D2),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFF2196F3), width: 2),
          ),
          elevation: 2,
        ),
        child: Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: getChoiceColor(),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                choice.textAr,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedbackOverlay() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        color: Colors.black54,
        child: Center(
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.8, end: 1.0).animate(
              CurvedAnimation(
                parent: _feedbackController,
                curve: Curves.elasticOut,
              ),
            ),
            child: Container(
              margin: const EdgeInsets.all(32),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _goodChoices > _badChoices
                        ? Icons.thumb_up
                        : Icons.info_outline,
                    size: 60,
                    color: _goodChoices > _badChoices
                        ? const Color(0xFF4CAF50)
                        : const Color(0xFFFF9800),
                  ),
                  const SizedBox(height: 16),
                  if (_feedbackMessage != null)
                    Text(
                      _feedbackMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1976D2),
                      ),
                    ),
                  if (_aiFeedback != null) ...[
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 16),
                    Text(
                      _aiFeedback!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        height: 1.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLevelCompleteDialog() {
    final completed = _earthHealth >= 50;
    final gameState = ClimateGameState.fromHealth(_earthHealth);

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
                  completed ? Icons.emoji_events : Icons.replay,
                  size: 64,
                  color: completed ? Colors.amber : Colors.orange,
                ),
                const SizedBox(height: 16),
                Text(
                  completed ? 'أحسنت!' : 'حاول مرة أخرى',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1976D2),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: gameState.statusColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(
                        gameState.statusAr,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: gameState.statusColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'صحة الكوكب: ${gameState.earthHealth}%',
                        style: const TextStyle(fontSize: 18),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatCard(
                      icon: Icons.check_circle,
                      color: Colors.green,
                      label: 'قرارات صحيحة',
                      value: '$_goodChoices',
                    ),
                    _buildStatCard(
                      icon: Icons.cancel,
                      color: Colors.red,
                      label: 'قرارات خاطئة',
                      value: '$_badChoices',
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                if (_aiFeedback != null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3F2FD),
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
                if (completed && _currentLevel < 10)
                  ElevatedButton.icon(
                    onPressed: _nextLevel,
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('المستوى التالي'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2196F3),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 16,
                      ),
                    ),
                  )
                else if (!completed)
                  ElevatedButton.icon(
                    onPressed: _retryLevel,
                    icon: const Icon(Icons.replay),
                    label: const Text('إعادة المحاولة'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 16,
                      ),
                    ),
                  )
                else
                  ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.home),
                    label: const Text('العودة للرئيسية'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2196F3),
                      foregroundColor: Colors.white,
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

  Widget _buildStatCard({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }
}
