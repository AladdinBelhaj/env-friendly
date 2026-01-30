import 'package:flutter/material.dart';
import 'dart:async';
import '../models/waste_item.dart';
import '../services/game_service.dart';

class WasteGameScreen extends StatefulWidget {
  final int initialLevel;

  const WasteGameScreen({
    super.key,
    this.initialLevel = 1,
  });

  @override
  State<WasteGameScreen> createState() => _WasteGameScreenState();
}

class _WasteGameScreenState extends State<WasteGameScreen>
    with TickerProviderStateMixin {
  final GameService _gameService = GameService();

  late int _currentLevel;
  late List<WasteItem> _items;
  late List<WasteBin> _bins;

  int _score = 0;
  int _mistakes = 0;
  int _itemsPlaced = 0;
  List<String> _mistakeDetails = [];
  String? _feedbackMessage;
  bool _isProcessing = false;
  bool _showLevelComplete = false;

  late AnimationController _feedbackController;
  late AnimationController _celebrationController;

  @override
  void initState() {
    super.initState();
    _currentLevel = widget.initialLevel;
    _initializeLevel();

    _feedbackController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _celebrationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
  }

  @override
  void dispose() {
    _feedbackController.dispose();
    _celebrationController.dispose();
    super.dispose();
  }

  void _initializeLevel() {
    setState(() {
      _items = WasteItem.getItemsForLevel(_currentLevel);
      _bins = WasteBin.all;
      _score = 0;
      _mistakes = 0;
      _itemsPlaced = 0;
      _mistakeDetails = [];
      _feedbackMessage = null;
      _showLevelComplete = false;
    });
  }

  Future<void> _handleItemPlaced(WasteItem item, WasteBinType binType) async {
    if (_isProcessing) return;

    setState(() => _isProcessing = true);

    final isCorrect = item.correctBin == binType;
    final correctBin = WasteBin.fromType(item.correctBin);
    final selectedBin = WasteBin.fromType(binType);

    if (isCorrect) {
      setState(() {
        _score += 10;
        _itemsPlaced++;
        _items.remove(item);
        _feedbackMessage = 'أحسنت! ✓';
      });

      _celebrationController.forward(from: 0);

      if (_items.isEmpty) {
        await _completeLevel();
      } else {
        await Future.delayed(const Duration(milliseconds: 800));
        setState(() => _feedbackMessage = null);
      }
    } else {
      setState(() {
        _mistakes++;
        _mistakeDetails.add('${item.nameAr} → ${selectedBin.nameAr}');
      });

      final feedback = await _gameService.generateMistakeFeedback(
        itemName: item.nameAr,
        correctBin: correctBin.nameAr,
        wrongBin: selectedBin.nameAr,
      );

      setState(() => _feedbackMessage = feedback);
      _feedbackController.forward(from: 0);

      await Future.delayed(const Duration(milliseconds: 2500));
      setState(() => _feedbackMessage = null);
    }

    setState(() => _isProcessing = false);
  }

  Future<void> _completeLevel() async {
    final completed = _mistakes <= 2;

    final aiFeedback = await _gameService.generateAIFeedback(
      gameTheme: 'waste_management',
      levelNumber: _currentLevel,
      mistakes: _mistakes,
      mistakeDetails: _mistakeDetails,
      completed: completed,
    );

    await _gameService.saveLevelAttempt(
      gameTheme: 'waste_management',
      levelNumber: _currentLevel,
      score: _score,
      mistakes: _mistakes,
      completed: completed,
      aiFeedback: aiFeedback,
    );

    if (completed) {
      await _gameService.updateGameProgress(
        gameTheme: 'waste_management',
        level: _currentLevel,
        score: _score,
        completed: true,
      );
    }

    setState(() {
      _feedbackMessage = aiFeedback;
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
    return Scaffold(
      backgroundColor: const Color(0xFFE8F5E9),
      appBar: AppBar(
        title: Text('المستوى $_currentLevel'),
        centerTitle: true,
        backgroundColor: const Color(0xFF4CAF50),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                const Icon(Icons.star, color: Colors.amber, size: 20),
                const SizedBox(width: 4),
                Text(
                  '$_score',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              _buildProgressBar(),
              _buildItemsArea(),
              const SizedBox(height: 16),
              _buildBinsArea(),
            ],
          ),
          if (_feedbackMessage != null) _buildFeedbackOverlay(),
          if (_showLevelComplete) _buildLevelCompleteDialog(),
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.green, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'صحيح: $_itemsPlaced',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.cancel, color: Colors.red, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'أخطاء: $_mistakes',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemsArea() {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              'اسحب العناصر إلى السلة الصحيحة',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2E7D32),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _items.isEmpty
                  ? const Center(
                child: CircularProgressIndicator(),
              )
                  : GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1,
                ),
                itemCount: _items.length,
                itemBuilder: (context, index) {
                  return _DraggableWasteItem(
                    item: _items[index],
                    onPlaced: _handleItemPlaced,
                    enabled: !_isProcessing,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBinsArea() {
    return Container(
      height: 140,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _bins.length,
        itemBuilder: (context, index) {
          return _BinTarget(
            bin: _bins[index],
            enabled: !_isProcessing,
          );
        },
      ),
    );
  }

  Widget _buildFeedbackOverlay() {
    return Positioned(
      top: 100,
      left: 0,
      right: 0,
      child: Center(
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.8, end: 1.0).animate(
            CurvedAnimation(
              parent: _feedbackController,
              curve: Curves.elasticOut,
            ),
          ),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 32),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: BoxDecoration(
              color: _mistakes > _itemsPlaced
                  ? Colors.red.shade400
                  : Colors.green.shade400,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Text(
              _feedbackMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLevelCompleteDialog() {
    final completed = _mistakes <= 2;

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
                  color: Color(0xFF2E7D32),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'النتيجة: $_score نقطة',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'الأخطاء: $_mistakes',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _feedbackMessage ?? '',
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
                    backgroundColor: const Color(0xFF4CAF50),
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
                    backgroundColor: const Color(0xFF4CAF50),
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
    );
  }
}

class _DraggableWasteItem extends StatelessWidget {
  final WasteItem item;
  final Function(WasteItem, WasteBinType) onPlaced;
  final bool enabled;

  const _DraggableWasteItem({
    required this.item,
    required this.onPlaced,
    required this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    return Draggable<WasteItem>(
      data: item,
      feedback: Material(
        color: Colors.transparent,
        child: _buildItemCard(isDragging: true),
      ),
      childWhenDragging: Opacity(
        opacity: 0.3,
        child: _buildItemCard(),
      ),
      child: _buildItemCard(),
    );
  }

  Widget _buildItemCard({bool isDragging = false}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDragging ? 0.3 : 0.1),
            blurRadius: isDragging ? 12 : 4,
            offset: Offset(0, isDragging ? 4 : 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            item.emoji,
            style: const TextStyle(fontSize: 40),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              item.nameAr,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _BinTarget extends StatefulWidget {
  final WasteBin bin;
  final bool enabled;

  const _BinTarget({
    required this.bin,
    required this.enabled,
  });

  @override
  State<_BinTarget> createState() => _BinTargetState();
}

class _BinTargetState extends State<_BinTarget> {
  bool _isHovering = false;

  @override
  Widget build(BuildContext context) {
    return DragTarget<WasteItem>(
      onWillAcceptWithDetails: (details) => widget.enabled,
      onAcceptWithDetails: (details) {
        final gameState = context.findAncestorStateOfType<_WasteGameScreenState>();
        gameState?._handleItemPlaced(details.data, widget.bin.type);
        setState(() => _isHovering = false);
      },
      onMove: (_) {
        if (!_isHovering) {
          setState(() => _isHovering = true);
        }
      },
      onLeave: (_) {
        setState(() => _isHovering = false);
      },
      builder: (context, candidateData, rejectedData) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 100,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: widget.bin.color,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _isHovering ? Colors.white : Colors.transparent,
              width: 3,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: _isHovering ? 8 : 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                widget.bin.icon,
                size: 40,
                color: Colors.white,
              ),
              const SizedBox(height: 8),
              Text(
                widget.bin.nameAr,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
