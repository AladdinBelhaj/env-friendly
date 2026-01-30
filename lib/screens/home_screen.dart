import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/game_service.dart';
import '../models/game.dart';
import 'login_screen.dart';
import 'waste_game_screen.dart';
import 'puzzle_game_screen.dart';
import 'recycling_game_screen.dart';
import 'cleanup_game_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _authService = AuthService();
  final _gameService = GameService();
  Map<String, dynamic>? _userProfile;
  bool _isLoading = true;

  final List<Game> _games = [
    Game(
      id: '1',
      title: 'لعبة إدارة النفايات',
      description: 'تعلم كيفية فرز النفايات بشكل صحيح وإعادة تدويرها',
      icon: Icons.recycling,
      color: const Color(0xFF4CAF50),
      theme: GameTheme.wasteManagement,
    ),
    Game(
      id: '2',
      title: 'لعبة الألغاز الذكية',
      description: 'حل ألغاز بيئية مثيرة واختبر ذكاؤك',
      icon: Icons.psychology,
      color: const Color(0xFF673AB7),
      theme: GameTheme.brainPuzzles,
    ),
    Game(
      id: '3',
      title: 'سباق إعادة التدوير', // Recycling Rush
      description: 'أسرع! صنف النفايات قبل فوات الأوان',
      icon: Icons.timer,
      color: const Color(0xFFFF9800),
      theme: GameTheme.sustainableCities, // Keeping enum for now to avoid breaking other files
    ),
    Game(
      id: '4',
      title: 'لعبة التنظيف التفاعلية',
      description: 'انقر على النفايات لتنظيف الصور',
      icon: Icons.cleaning_services,
      color: const Color(0xFF00BCD4),
      theme: GameTheme.interactiveCleanup,
    ),
  ];


  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    try {
      final profile = await _authService.getUserProfile();
      setState(() {
        _userProfile = profile;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _handleLogout() async {
    try {
      await _authService.signOut();
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ في تسجيل الخروج: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _launchGame(Game game) async {
    if (game.theme == GameTheme.wasteManagement) {
      final progress = await _gameService.getGameProgress('waste_management');
      final currentLevel = progress?['current_level'] ?? 1;

      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => WasteGameScreen(initialLevel: currentLevel),
          ),
        );
      }
    } else if (game.theme == GameTheme.brainPuzzles) {
      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const PuzzleGameScreen(),
          ),
        );
      }
    } else if (game.theme == GameTheme.sustainableCities) {
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const RecyclingGameScreen(),
        ),
      );
    } else if (game.theme == GameTheme.interactiveCleanup) {
      final progress = await _gameService.getGameProgress('interactive_cleanup');
      final currentLevel = progress?['current_level'] ?? 1;

      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => CleanupGameScreen(initialLevel: currentLevel),
          ),
        );
      }
    } else {
      _showGameComingSoon(game.title);
    }
  }

  void _showGameComingSoon(String gameTitle) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'قريباً',
          textAlign: TextAlign.center,
        ),
        content: Text(
          'لعبة "$gameTitle" ستكون متاحة قريباً!',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFF2E7D32),
                    const Color(0xFF66BB6A),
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
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.logout, color: Colors.white),
                          onPressed: _handleLogout,
                          tooltip: 'تسجيل الخروج',
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Image.asset(
                                'assets/images/mascotte.png',
                                height: 80,
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'ألعاب البيئة',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_isLoading)
                      const CircularProgressIndicator(color: Colors.white)
                    else if (_userProfile != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'مرحباً، ${_userProfile!['full_name']}',
                          style: const TextStyle(
                            fontSize: 18,
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'اختر لعبتك',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E7D32),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'تعلم وامرح من أجل بيئة أفضل',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 32),
                    ..._games.map((game) => _GameCard(
                      game: game,
                      onTap: () => _launchGame(game),
                    )),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  final Game game;
  final VoidCallback onTap;

  const _GameCard({
    required this.game,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                game.color,
                game.color.withOpacity(0.7),
              ],
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  game.icon,
                  size: 40,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      game.title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      game.description,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                color: Colors.white,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
