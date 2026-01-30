import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import '../models/recycling_item.dart';
import '../services/game_service.dart';

class RecyclingGameScreen extends StatefulWidget {
  const RecyclingGameScreen({super.key});

  @override
  State<RecyclingGameScreen> createState() => _RecyclingGameScreenState();
}

class _RecyclingGameScreenState extends State<RecyclingGameScreen> with TickerProviderStateMixin {
  final GameService _gameService = GameService();
  
  List<RecyclingItem> _items = [];
  Timer? _spawnTimer;
  late AnimationController _gameLoopController;
  
  int _score = 0;
  int _combo = 0;
  int _lives = 5;
  bool _isGameOver = false;
  bool _isPlaying = false;
  double _spawnRate = 2000; // ms
  int _itemIdCounter = 0;

  @override
  void initState() {
    super.initState();
    _gameLoopController = AnimationController(
        vsync: this, 
        duration: const Duration(seconds: 1)
    )..repeat();
    _gameLoopController.addListener(_updateGame);
    
    _startGame();
  }

  @override
  void dispose() {
    _spawnTimer?.cancel();
    _gameLoopController.dispose();
    super.dispose();
  }

  void _startGame() {
    setState(() {
      _items.clear();
      _score = 0;
      _combo = 0;
      _lives = 5;
      _isGameOver = false;
      _isPlaying = true;
      _spawnRate = 2000;
      _itemIdCounter = 0;
    });
    _startSpawning();
  }

  void _startSpawning() {
    _spawnTimer?.cancel();
    // Use non-periodic timer for recursive variable-rate loop
    _spawnTimer = Timer(Duration(milliseconds: _spawnRate.toInt()), () {
      if (_isPlaying && !_isGameOver) {
        setState(() {
          _items.add(RecyclingItem.random('item_$_itemIdCounter'));
          _itemIdCounter++;
          
          // Increase difficulty slightly
          if (_spawnRate > 500) _spawnRate -= 10;
        });
        _startSpawning(); // Recursive call for next spawn
      }
    });
  }

  void _updateGame() {
    if (!_isPlaying || _isGameOver) return;
    
    setState(() {
      final List<RecyclingItem> toRemove = [];
      for (var item in _items) {
        item.y += item.speed;
        if (item.y > 1.2) {
          // Missed item
           toRemove.add(item);
           _handleMiss();
        }
      }
      _items.removeWhere((item) => toRemove.contains(item));
    });
  }

  void _handleMiss() {
    setState(() {
      _lives--;
      _combo = 0;
      if (_lives <= 0) {
        _endGame();
      }
    });
  }

  void _handleCleanRecycle(RecyclingItem item, RecyclingType binType) {
    setState(() {
      if (item.type == binType) {
        _score += 10 + (_combo * 2);
        _combo++;
      } else {
        _lives--;
        _combo = 0;
        if (_lives <= 0) _endGame();
      }
      _items.remove(item);
    });
  }

  Future<void> _endGame() async {
    setState(() {
      _isGameOver = true;
      _isPlaying = false;
    });
    _spawnTimer?.cancel();
    
    // Save score (Simple implementation for now)
    await _gameService.saveLevelAttempt(
       gameTheme: 'waste_management',
       levelNumber: 99, // Specific ID for arcade mode?
       score: _score,
       mistakes: 5 - _lives,
       completed: true,
       aiFeedback: 'Great job! You sorted $_score items.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blueGrey.shade50,
      appBar: AppBar(
        title: const Text('سباق إعادة التدوير'),
        backgroundColor: Colors.green,
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                'النقاط: $_score', 
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          )
        ],
      ),
      body: Stack(
        children: [
          // Background
          Positioned.fill(
            child: Image.asset(
              'assets/images/city/road.png', // Reusing placeholder or just gradient
              fit: BoxFit.cover,
              errorBuilder: (c,o,s) => Container(color: Colors.blueGrey.shade50),
            ),
          ),
          
          // Falling Items
          ..._items.map((item) {
             return Positioned(
               left: MediaQuery.of(context).size.width * item.x,
               top: MediaQuery.of(context).size.height * item.y,
               child: Draggable<RecyclingItem>(
                 data: item,
                 feedback: Material(
                   color: Colors.transparent,
                   child: Icon(item.icon, size: 60, color: item.color.withOpacity(0.8)),
                 ),
                 childWhenDragging: Container(),
                 child: Icon(item.icon, size: 50, color: item.color),
               ),
             );
          }).toList(),
          
          // Bins at Bottom
          Positioned(
            bottom: 20,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildBin(RecyclingType.plastic, 'بلاستيك', Colors.blue, Icons.local_drink),
                _buildBin(RecyclingType.paper, 'ورق', Colors.orange, Icons.description),
                _buildBin(RecyclingType.glass, 'زجاج', Colors.green, Icons.wine_bar),
                _buildBin(RecyclingType.organic, 'عضوي', Colors.brown, Icons.apple),
              ],
            ),
          ),
          
          // HUD
          Positioned(
            top: 10,
            left: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: List.generate(_lives, (i) => const Icon(Icons.favorite, color: Colors.red))),
                if (_combo > 1) 
                  Text('كومبو x$_combo!', style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 20)),
              ],
            ),
          ),

          // Game Over Overlay
          if (_isGameOver)
            Container(
              color: Colors.black54,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('انتهت اللعبة!', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      Image.asset('assets/images/mascotte.png', height: 100),
                      const SizedBox(height: 10),
                      Text('النقاط النهائية: $_score', style: const TextStyle(fontSize: 20)),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: _startGame,
                        child: const Text('العب مرة أخرى'),
                      )
                    ],
                  ),
                ),
              ),
            ),
             // Mascot in-game
            if (!_isGameOver)
             Positioned(
                bottom: 140, // Above the bins
                right: 10,
                child: IgnorePointer( // So it doesn't interfere with game clicks
                  child: Image.asset(
                    'assets/images/mascotte.png',
                    height: 80,
                    color: Colors.white.withOpacity(0.9),
                    colorBlendMode: BlendMode.modulate, // Slight transparency or just standard
                  ),
                ),
             ),
        ],
      ),
    );
  }

  Widget _buildBin(RecyclingType type, String label, Color color, IconData icon) {
    return DragTarget<RecyclingItem>(
      onWillAccept: (data) => true,
      onAccept: (item) {
        _handleCleanRecycle(item, type);
      },
      builder: (context, candidateData, rejectedData) {
        final isHovered = candidateData.isNotEmpty;
        return Container(
          width: 80,
          height: 100,
          decoration: BoxDecoration(
            color: isHovered ? color.withOpacity(0.8) : color.withOpacity(0.6),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
               BoxShadow(color: color.withOpacity(0.4), blurRadius: 10, spreadRadius: 1)
            ]
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 40),
              const SizedBox(height: 5),
              Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
        );
      },
    );
  }
}
