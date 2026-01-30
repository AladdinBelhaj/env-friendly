import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import '../models/cleanup_task.dart';
import '../services/game_service.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class CleanupGameScreen extends StatefulWidget {
  final int initialLevel;

  const CleanupGameScreen({
    super.key,
    this.initialLevel = 1,
  });

  @override
  State<CleanupGameScreen> createState() => _CleanupGameScreenState();
}

class _CleanupGameScreenState extends State<CleanupGameScreen>
    with TickerProviderStateMixin {
  final GameService _gameService = GameService();
  final ImagePicker _imagePicker = ImagePicker();

  late int _currentLevel;
  late CleanupLevel _level;
  
  // Image and State
  File? _uploadedImage;
  double? _imageWidth;
  double? _imageHeight;
  
  late CleanupGameState _gameState;
  List<CleanupObject> _objects = [];

  bool _showLevelComplete = false;
  bool _isProcessing = false;
  String? _aiFeedback;



  @override
  void initState() {
    super.initState();
    _currentLevel = widget.initialLevel;

    _initializeLevel();
  }

  @override
  void dispose() {
    super.dispose();
  }

  void _initializeLevel() {
    final levels = CleanupLevel.getAllLevels();
    if (_currentLevel <= 0 || _currentLevel > levels.length) {
      _currentLevel = 1;
    }
    _level = levels[_currentLevel - 1];
    _gameState = CleanupGameState.initial(_level.targetObjects);
    _gameState = _gameState.copyWith(timeRemaining: _level.timeLimit);
    _objects = [];
    _uploadedImage = null;
    _showLevelComplete = false;
    _isProcessing = false;
    _aiFeedback = null;
    print('Level initialized: $_currentLevel');
    print('Target objects: ${_level.targetObjects}');
  }

  Future<void> _pickImage() async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
      );

      if (pickedFile != null) {
        final file = File(pickedFile.path);
        // Get image dimensions
        final bytes = await file.readAsBytes();
        final codec = await ui.instantiateImageCodec(bytes);
        final frame = await codec.getNextFrame();
        
        setState(() {
          _uploadedImage = file;
          _imageWidth = frame.image.width.toDouble();
          _imageHeight = frame.image.height.toDouble();
        });

        _generateWasteObjects();
      }
    } catch (e) {
      _showSnackBar('خطأ في تحميل الصورة: $e');
    }
  }

  Future<void> _generateWasteObjects() async {
    if (_uploadedImage == null) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      print('Sending image to segmentation server...');

      final uri = Uri.parse('http://127.0.0.1:8000/segment');
      final request = http.MultipartRequest('POST', uri);
      request.files.add(await http.MultipartFile.fromPath(
        'file',
        _uploadedImage!.path,
      ));

      final client = http.Client();
      final streamedResponse = await client
          .send(request)
          .timeout(const Duration(seconds: 60), onTimeout: () {
        print('Request timeout - server is taking too long');
        throw Exception('Server processing timeout');
      });

      final response = await http.Response.fromStream(streamedResponse);
      final respStr = response.body;

      print('Response status: ${response.statusCode}');

      if (response.statusCode != 200) {
        throw Exception('Server returned ${response.statusCode}');
      }

      final Map<String, dynamic> data = jsonDecode(respStr);
      final List<dynamic> boxes = data['boxes'] ?? [];

      print('Successfully received ${boxes.length} boxes from server');

      final List<CleanupObject> objects = [];

      for (int i = 0; i < boxes.length; i++) {
        final box = boxes[i];
        final typeString = box['type']?.toString() ?? 'plastic';
        final wasteType = CleanupObject.stringToWasteType(typeString);

        objects.add(CleanupObject(
          id: 'waste_$i',
          type: wasteType,
          nameAr: CleanupObject.getWasteNameAr(wasteType),
          emoji: CleanupObject.getWasteEmoji(wasteType),
          position: Offset(
            (box['x'] + box['width'] / 2).toDouble(),
            (box['y'] + box['height'] / 2).toDouble(),
          ),
          size: Size(box['width'].toDouble(), box['height'].toDouble()),
          isRemoved: false,
        ));

        print('Added object: ${objects.last.id} at ${objects.last.position}');
      }

      setState(() {
        _objects = objects;
        _gameState = _gameState.copyWith(totalObjects: objects.length);
        _isProcessing = false; // <--- stop loading overlay here
      });

      if (objects.isNotEmpty) {
        _showSnackBar('تم تحليل الصورة بنجاح! ابدأ التنظيف');
        // Timer removed
      } else {
        _showSnackBar('لم يتم العثور على نفايات في الصورة. حاول بصورة أخرى.');
      }
    } catch (e) {
      print('Error in _generateWasteObjects: $e');
      _showSnackBar('خطأ في الاتصال بالخادم. تأكد من تشغيل الخادم المحلي.');
      setState(() {
        _isProcessing = false;
      });
    }
  }


  // Timer removed


  Future<void> _onObjectTapped(CleanupObject object) async {
    if (_gameState.isLevelComplete || _isProcessing) {
      return;
    }

    if (object.isRemoved) return;

    setState(() {
      _isProcessing = true; // Show loading
    });

    try {
      // 1. Calculate box relative to image
      // object.position is center, size is width/height
      final x = object.position.dx - (object.size.width / 2);
      final y = object.position.dy - (object.size.height / 2);
      final w = object.size.width;
      final h = object.size.height;
      
      final boxJson = jsonEncode([x, y, w, h]);

      // 2. Call Backend
      final uri = Uri.parse('http://127.0.0.1:8000/remove-waste');
      final request = http.MultipartRequest('POST', uri);
      request.files.add(await http.MultipartFile.fromPath(
        'file',
        _uploadedImage!.path,
      ));
      request.fields['box'] = boxJson;

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        // 3. Save new image
        final bytes = response.bodyBytes;
        await _uploadedImage!.writeAsBytes(bytes);
        
        // Force image reload
        await FileImage(_uploadedImage!).evict();
        
        setState(() {
            // Update image reference 
             _uploadedImage = File(_uploadedImage!.path);
        });
      } else {
        print('Backend error: ${response.body}');
      }

    } catch (e) {
      print('Error removing object: $e');
      _showSnackBar('فشل إزالة العنصر: $e');
    } finally {
        setState(() => _isProcessing = false);
    }

    // Proceed with game logic (scoring) regardless of visual success? 
    // Or only if success? Let's do it if success or if we want to be lenient.
    // For now, let's assume we proceed to update score even if visual fails, or only on success.
    // Let's do it on success/always for now to keep game playable.
    
    // Original Game Logic
    setState(() {
      _objects = _objects.map((obj) {
        if (obj.id == object.id) {
          return obj.copyWith(isRemoved: true);
        }
        return obj;
      }).toList();

      final removed = _objects.where((obj) => obj.isRemoved).length;
      final cleanupPercent = ((removed / _level.targetObjects) * 100).clamp(0, 100).toDouble();

      _gameState = _gameState.copyWith(
        objectsRemoved: removed,
        score: _gameState.score + 100,
        cleanupPercentage: cleanupPercent,
        isLevelComplete: removed >= _level.targetObjects,
      );
    });



    if (_gameState.isLevelComplete) {
      _endGame();
    }
  }

  Future<void> _endGame() async {
    if (_showLevelComplete) return;

    setState(() => _isProcessing = true);

    final completed = _gameState.objectsRemoved >= _level.targetObjects;

    final summary = await _gameService.generateCleanupSummary(
      levelNumber: _currentLevel,
      objectsRemoved: _gameState.objectsRemoved,
      targetObjects: _level.targetObjects,
      score: _gameState.score,
      timeUp: false,
    );

    await _gameService.saveLevelAttempt(
      gameTheme: 'interactive_cleanup',
      levelNumber: _currentLevel,
      score: _gameState.score,
      mistakes: _level.targetObjects - _gameState.objectsRemoved,
      completed: completed,
      aiFeedback: summary,
    );

    if (completed) {
      await _gameService.updateGameProgress(
        gameTheme: 'interactive_cleanup',
        level: _currentLevel,
        score: _gameState.score,
        completed: true,
      );
    }

    setState(() {
      _aiFeedback = summary;
      _showLevelComplete = true;
      _isProcessing = false;
    });
  }

  void _nextLevel() {
    setState(() {
      _currentLevel++;
      if (_currentLevel > CleanupLevel.getAllLevels().length) {
        _currentLevel = CleanupLevel.getAllLevels().length;
      }
    });
    _initializeLevel();
  }

  void _retryLevel() {
    _initializeLevel();
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, textAlign: TextAlign.center),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: Text('المستوى $_currentLevel - لعبة التنظيف'),
        centerTitle: true,
        backgroundColor: const Color(0xFF00BCD4),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (_uploadedImage != null)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _retryLevel,
              tooltip: 'إعادة المحاولة',
            ),
        ],
      ),
      body: _uploadedImage == null
          ? _buildImageUploadScreen()
          : _buildGameScreen(),
    );
  }

  Widget _buildImageUploadScreen() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'المستوى $_currentLevel',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF00BCD4),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _level.descriptionAr,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, height: 1.5),
            ),
            const SizedBox(height: 32),
            Icon(
              Icons.clean_hands,
              size: 100,
              color: Colors.green[400],
            ),
            const SizedBox(height: 32),
            const Text(
              'حمّل صورة لمكان يحتوي على نفايات\nوانقر على النفايات لتنظيفها!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _pickImage,
              icon: const Icon(Icons.photo_library),
              label: const Text('اختر صورة من المعرض'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00BCD4),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_isProcessing) _buildLoadingIndicator(),
          ],
        ),
      ),
    );
  }
  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF00BCD4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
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
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'تم التنظيف: ${_gameState.objectsRemoved}/${_level.targetObjects}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: _gameState.cleanupPercentage / 100,
                        minHeight: 12,
                        backgroundColor: Colors.white.withOpacity(0.3),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Colors.greenAccent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGameScreen() {
    return Stack(
      children: [
        Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (_uploadedImage == null || _imageWidth == null || _imageHeight == null) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  // Calculate how the image is rendered (BoxFit.contain)
                  final double screenRatio = constraints.maxWidth / constraints.maxHeight;
                  final double imageRatio = _imageWidth! / _imageHeight!;
                  
                  double renderWidth, renderHeight;
                  double offsetX = 0, offsetY = 0;

                  if (screenRatio > imageRatio) {
                    // Screen is wider than image: constrained by height
                    renderHeight = constraints.maxHeight;
                    renderWidth = renderHeight * imageRatio;
                    offsetX = (constraints.maxWidth - renderWidth) / 2;
                  } else {
                    // Screen is taller than image: constrained by width
                    renderWidth = constraints.maxWidth;
                    renderHeight = renderWidth / imageRatio;
                    offsetY = (constraints.maxHeight - renderHeight) / 2;
                  }
                  
                  final double scaleX = renderWidth / _imageWidth!;
                  final double scaleY = renderHeight / _imageHeight!;

                  return Stack(
                    children: [
                      Center(
                        child: Container(
                          width: renderWidth,
                          height: renderHeight,
                          decoration: BoxDecoration(
                            image: DecorationImage(
                              image: FileImage(_uploadedImage!),
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                      // Objects
                      for (final obj in _objects)
                        if (!obj.isRemoved)
                          Positioned(
                            left: offsetX + (obj.position.dx * scaleX) - ((obj.size.width * scaleX) / 2),
                            top: offsetY + (obj.position.dy * scaleY) - ((obj.size.height * scaleY) / 2),
                            child: GestureDetector(
                              onTap: () => _onObjectTapped(obj),
                              child: Container(
                                width: obj.size.width * scaleX,
                                height: obj.size.height * scaleY,
                                decoration: BoxDecoration(
                                  color: obj.wasteColor,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: obj.borderColor,
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.3),
                                      blurRadius: 4,
                                      offset: const Offset(2, 2),
                                    ),
                                  ],
                                ),
                                child: FittedBox(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        obj.emoji,
                                        style: const TextStyle(fontSize: 20),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
        if (_showLevelComplete) _buildLevelCompleteDialog(),
        if (_isProcessing) _buildLoadingOverlay(),
      ],
    );
  }

  Widget _buildLevelCompleteDialog() {
    final completed = _gameState.objectsRemoved >= _level.targetObjects;

    return Container(
      color: Colors.black54,
      child: Center(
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
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  completed ? Icons.celebration : Icons.timer_off,
                  size: 64,
                  color: completed ? Colors.green : Colors.orange,
                ),
                const SizedBox(height: 16),
                Text(
                  completed ? '🎉 تم التنظيف بنجاح! 🎉' : 'لم تكتمل المهمة',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF00BCD4),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatItem(
                        icon: Icons.star,
                        label: 'النقاط',
                        value: '${_gameState.score}',
                        color: Colors.amber,
                      ),
                      _buildStatItem(
                        icon: Icons.delete,
                        label: 'تم تنظيفه',
                        value: '${_gameState.objectsRemoved}/${_level.targetObjects}',
                        color: Colors.green,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (_aiFeedback != null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F5F5),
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
                if (completed && _currentLevel < CleanupLevel.getAllLevels().length)
                  ElevatedButton.icon(
                    onPressed: _nextLevel,
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('المستوى التالي'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00BCD4),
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
                      backgroundColor: const Color(0xFF00BCD4),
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

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildLoadingOverlay() {
    return Container(
      color: Colors.black54,
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00BCD4)),
            ),
            SizedBox(height: 16),
            Text(
              'جاري معالجة الصورة...',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'قد يستغرق هذا بضع ثوانٍ',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return const Column(
      children: [
        SizedBox(height: 16),
        CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00BCD4)),
        ),
        SizedBox(height: 8),
        Text(
          'جاري التحضير...',
          style: TextStyle(
            color: Color(0xFF00BCD4),
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}
