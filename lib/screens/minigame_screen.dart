import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../controllers/game_score_controller.dart';
import '../controllers/achievement_controller.dart';

class MinigameScreen extends StatefulWidget {
  const MinigameScreen({super.key});

  @override
  State<MinigameScreen> createState() => _MinigameScreenState();
}

class _MinigameScreenState extends State<MinigameScreen>
    with TickerProviderStateMixin {
  // Controller untuk skor dan achievement.
  late final GameScoreController _scoreController;
  late final AchievementController _achievementController;

  // Konfigurasi level permainan.
  final List<Map<String, dynamic>> levels = [
    {'level': 1, 'cards': 6, 'time': 30},
    {'level': 2, 'cards': 12, 'time': 45},
    {'level': 3, 'cards': 16, 'time': 60},
  ];

  // Gambar budaya yang digunakan pada kartu.
  final List<String> allImages = [
    'assets/wayang1.jpg',
    'assets/wayang2.jpg',
    'assets/wayang3.jpg',
    'assets/gamelan1.jpg',
    'assets/gamelan2.jpg',
    'assets/gamelan3.jpg',
    'assets/batik1.jpg',
    'assets/batik2.jpg',
    'assets/batik3.jpg',
  ];

  int currentLevelIndex = 0;
  List<String> currentCards = [];
  List<bool> cardFlipped = [];
  List<bool> cardMatched = [];

  int? firstCardIndex;
  int matchedPairs = 0;
  int timeLeft = 0;

  Timer? timer;
  Timer? countdownTimer;

  bool isGameOver = false;
  bool isLevelComplete = false;
  bool lockBoard = false;
  bool isCountdown = true;
  bool isSavingScore = false;

  int countdownValue = 3;
  int latestScore = 0;

  late AnimationController _shuffleController;
  late Animation<double> _shuffleScale;

  StreamSubscription<AccelerometerEvent>? _gyroSubscription;
  double _tiltX = 0.0;

  static const Color hijau = Color(0xFF0B3D2E);
  static const Color emas = Color(0xFFD4AF37);

  int get currentLevel => currentLevelIndex + 1;

  int get totalPairs => levels[currentLevelIndex]['cards'] ~/ 2;

  bool get isCurrentLevelWon => matchedPairs == totalPairs;

  @override
  void initState() {
    super.initState();

    _scoreController = Get.isRegistered<GameScoreController>()
        ? Get.find<GameScoreController>()
        : Get.put(GameScoreController());

    _achievementController = Get.isRegistered<AchievementController>()
        ? Get.find<AchievementController>()
        : Get.put(AchievementController());

    _shuffleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _shuffleScale = Tween<double>(begin: 1.0, end: 0.1).animate(
      CurvedAnimation(parent: _shuffleController, curve: Curves.easeInOut),
    );

    _gyroSubscription = accelerometerEventStream().listen(
      (AccelerometerEvent event) {
        if (!mounted) return;

        setState(() {
          _tiltX = event.x;
        });
      },
      onError: (error) {
        debugPrint('Sensor accelerometer error: $error');
      },
    );

    startCountdown(0);
  }

  // ============================================================
  // COUNTDOWN
  // ============================================================

  void startCountdown(int levelIndex) {
    if (levelIndex < 0 || levelIndex >= levels.length) return;

    timer?.cancel();
    countdownTimer?.cancel();

    setState(() {
      currentLevelIndex = levelIndex;
      isCountdown = true;
      countdownValue = 3;

      isGameOver = false;
      isLevelComplete = false;
      isSavingScore = false;

      firstCardIndex = null;
      matchedPairs = 0;
      lockBoard = false;

      cardFlipped = [];
      cardMatched = [];
      currentCards = [];

      timeLeft = levels[levelIndex]['time'];
      latestScore = 0;
    });

    countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }

      if (countdownValue > 1) {
        setState(() {
          countdownValue--;
        });
      } else {
        t.cancel();

        setState(() {
          countdownValue = 0;
        });

        Future.delayed(const Duration(milliseconds: 800), () {
          if (!mounted) return;

          setState(() {
            isCountdown = false;
          });

          startLevel(levelIndex);
        });
      }
    });
  }

  // ============================================================
  // MULAI LEVEL
  // ============================================================

  Future<void> startLevel(int levelIndex) async {
    if (levelIndex < 0 || levelIndex >= levels.length) return;

    final int numCards = levels[levelIndex]['cards'];
    final int duration = levels[levelIndex]['time'];

    final int pairs = numCards ~/ 2;

    final List<String> selectedImages = allImages.take(pairs).toList();

    final List<String> tempCards = [...selectedImages, ...selectedImages];

    tempCards.shuffle(Random());

    if (!mounted) return;

    setState(() {
      currentLevelIndex = levelIndex;
      timeLeft = duration;

      firstCardIndex = null;
      matchedPairs = 0;

      isGameOver = false;
      isLevelComplete = false;
      lockBoard = true;

      currentCards = tempCards;
      cardFlipped = List.generate(numCards, (_) => true);
      cardMatched = List.generate(numCards, (_) => false);
    });

    // Menampilkan seluruh kartu sebentar.
    await Future.delayed(const Duration(milliseconds: 1200));

    if (!mounted) return;

    await _shuffleController.forward();

    if (!mounted) return;

    setState(() {
      cardFlipped = List.generate(numCards, (_) => false);
      currentCards.shuffle(Random());
    });

    await _shuffleController.reverse();

    if (!mounted) return;

    setState(() {
      lockBoard = false;
    });

    startTimer();
  }

  // ============================================================
  // TIMER
  // ============================================================

  void startTimer() {
    timer?.cancel();

    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }

      if (timeLeft > 1) {
        setState(() {
          timeLeft--;
        });
      } else {
        t.cancel();

        setState(() {
          timeLeft = 0;
          isGameOver = true;
          lockBoard = true;
        });
      }
    });
  }

  // ============================================================
  // LOGIKA KARTU
  // ============================================================

  void onCardTap(int index) {
    if (lockBoard ||
        isCountdown ||
        isGameOver ||
        isLevelComplete ||
        isSavingScore ||
        index < 0 ||
        index >= currentCards.length ||
        cardFlipped[index] ||
        cardMatched[index]) {
      return;
    }

    setState(() {
      cardFlipped[index] = true;
    });

    if (firstCardIndex == null) {
      firstCardIndex = index;
      return;
    }

    final int firstIndex = firstCardIndex!;

    lockBoard = true;

    if (currentCards[firstIndex] == currentCards[index]) {
      // Kartu cocok.
      Future.delayed(const Duration(milliseconds: 600), () {
        if (!mounted) return;

        setState(() {
          cardMatched[firstIndex] = true;
          cardMatched[index] = true;

          firstCardIndex = null;
          matchedPairs++;

          lockBoard = false;
        });

        checkWinCondition();
      });
    } else {
      // Kartu tidak cocok.
      Future.delayed(const Duration(milliseconds: 800), () {
        if (!mounted) return;

        setState(() {
          cardFlipped[firstIndex] = false;
          cardFlipped[index] = false;

          firstCardIndex = null;
          lockBoard = false;
        });
      });
    }
  }

  // ============================================================
  // MENYELESAIKAN LEVEL DAN MENYIMPAN SKOR
  // ============================================================

  Future<void> checkWinCondition() async {
    if (matchedPairs != totalPairs || isSavingScore) return;

    timer?.cancel();

    setState(() {
      isSavingScore = true;
      lockBoard = true;
    });

    // Rumus skor: sisa waktu x 100.
    final int? savedScore = await _scoreController.saveLevelScore(
      level: currentLevel,
      remainingSeconds: timeLeft,
    );

    if (!mounted) return;

    if (savedScore == null) {
      setState(() {
        isSavingScore = false;
        isGameOver = true;
        lockBoard = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Level selesai, tetapi skor belum berhasil disimpan.'),
          backgroundColor: Colors.red,
        ),
      );

      return;
    }

    latestScore = savedScore;

    // Simpan progres level tertinggi.
    final prefs = await SharedPreferences.getInstance();

    final int previousProgress = prefs.getInt('level_games') ?? 1;

    if (currentLevel > previousProgress) {
      await prefs.setInt('level_games', currentLevel);
    }

    // Periksa achievement setelah skor tersimpan.
    await _achievementController.checkAchievements();

    if (!mounted) return;

    setState(() {
      isSavingScore = false;
      lockBoard = true;

      if (currentLevelIndex < levels.length - 1) {
        isLevelComplete = true;
      } else {
        isGameOver = true;
      }
    });
  }

  // ============================================================
  // TAMPILAN KARTU
  // ============================================================

  Widget _buildAnimatedCard(int index, bool isFlipped) {
    return GestureDetector(
      onTap: () => onCardTap(index),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(
          begin: isFlipped ? 0.0 : 1.0,
          end: isFlipped ? 1.0 : 0.0,
        ),
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
        builder: (context, value, child) {
          final bool isFront = value > 0.5;
          final double rotationAngle = value * pi;

          final transform = Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..rotateY(rotationAngle);

          return Transform(
            transform: transform,
            alignment: Alignment.center,
            child: Container(
              decoration: BoxDecoration(
                color: isFront ? Colors.white : const Color(0xFF5D4037),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isFront
                      ? (cardMatched[index]
                            ? Colors.green
                            : const Color(0xFFE6D5B8))
                      : emas,
                  width: 2,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 6,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: isFront
                    ? Padding(
                        padding: const EdgeInsets.all(8),
                        child: Image.asset(
                          currentCards[index],
                          fit: BoxFit.contain,
                        ),
                      )
                    : Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()..rotateY(pi),
                        child: Image.asset(
                          'assets/logo.png',
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                          errorBuilder: (context, error, stackTrace) {
                            return const Icon(
                              Icons.lock_outline,
                              color: emas,
                              size: 30,
                            );
                          },
                        ),
                      ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // INFORMASI SKOR
  // ============================================================

  Widget _buildScoreInfo() {
    final int bestScore = _scoreController.getBestScoreForLevel(currentLevel);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'LEVEL BERHASIL DISELESAIKAN!',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: hijau,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Skor: $latestScore',
                    style: const TextStyle(
                      color: hijau,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Skor terbaik: $bestScore',
                    style: const TextStyle(
                      color: Color(0xFFB8860B),
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              Text(
                '⏱ $timeLeft detik tersisa',
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // OVERLAY HASIL PERMAINAN
  // ============================================================

  Widget _buildGameOverOverlay() {
    final bool won = isCurrentLevelWon;

    final int bestScore = _scoreController.getBestScoreForLevel(currentLevel);

    return Positioned.fill(
      child: Container(
        color: hijau,
        padding: const EdgeInsets.all(24),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(won ? '🏆' : '⏰', style: const TextStyle(fontSize: 90)),
                const SizedBox(height: 16),
                Text(
                  won ? 'Luar Biasa!' : 'Waktu Habis!',
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: emas,
                    fontFamily: 'Serif',
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  won
                      ? 'Kamu telah menyelesaikan seluruh tantangan '
                            'Memory Card Budaya Srimanganti. '
                            'Kamu adalah Penjaga Budaya Sejati!'
                      : 'Kamu belum berhasil menyelesaikan level ini. '
                            'Jangan menyerah, ayo coba lagi!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 15,
                    height: 1.5,
                  ),
                ),
                if (won) ...[
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'SKOR PERMAINAN',
                          style: TextStyle(
                            color: hijau,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '$latestScore',
                          style: const TextStyle(
                            color: hijau,
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Skor terbaik: $bestScore',
                          style: const TextStyle(
                            color: Color(0xFFB8860B),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: isSavingScore
                        ? null
                        : () {
                            if (won) {
                              startCountdown(0);
                            } else {
                              startCountdown(currentLevelIndex);
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: emas,
                      foregroundColor: hijau,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: Text(
                      won ? 'Main Lagi' : 'Ulangi Level Ini',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: const Text('Kembali'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final int numCards = currentCards.isNotEmpty
        ? currentCards.length
        : levels[currentLevelIndex]['cards'];

    final int crossAxisCount = currentLevelIndex == 2 ? 4 : 3;

    return Scaffold(
      body: Stack(
        children: [
          // BACKGROUND.
          Positioned.fill(
            child: Image.asset(
              'assets/bg_minigame.png',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(color: hijau);
              },
            ),
          ),

          Container(color: Colors.black.withValues(alpha: 0.15)),

          // KONTEN UTAMA.
          SafeArea(
            child: Column(
              children: [
                // HEADER.
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  child: Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.arrow_back, color: hijau),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                      const Spacer(),
                      const Text(
                        'Minigame',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontFamily: 'Serif',
                          shadows: [
                            Shadow(color: Colors.black54, blurRadius: 10),
                          ],
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),

                // INFO BAR.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '🏅 LEVEL $currentLevel',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF5D4037),
                          ),
                        ),
                        Text(
                          '⏱️ ${timeLeft}s',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFC0392B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // AREA KARTU.
                Expanded(
                  child: Center(
                    child: Transform.translate(
                      offset: const Offset(0, -10),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 340),
                        child: AnimatedBuilder(
                          animation: _shuffleController,
                          builder: (context, child) {
                            return Transform.scale(
                              scale: _shuffleScale.value,
                              child: Transform.rotate(
                                angle: _tiltX * 0.05,
                                child: GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                  ),
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: crossAxisCount,
                                        crossAxisSpacing: 12,
                                        mainAxisSpacing: 12,
                                        childAspectRatio: 1,
                                      ),
                                  itemCount: numCards,
                                  itemBuilder: (context, index) {
                                    if (currentCards.isEmpty) {
                                      return const SizedBox();
                                    }

                                    final bool isFlipped =
                                        cardFlipped[index] ||
                                        cardMatched[index];

                                    return _buildAnimatedCard(index, isFlipped);
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),

                // AREA INFORMASI DAN TOMBOL LEVEL.
                if (isLevelComplete)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildScoreInfo(),
                        const SizedBox(height: 8),
                        Text(
                          'Hebat! Semua pasangan kartu berhasil ditemukan. '
                          'Lanjutkan tantangan ke Level ${currentLevel + 1}.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            shadows: [
                              Shadow(color: Colors.black54, blurRadius: 5),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: ElevatedButton(
                            onPressed: isSavingScore
                                ? null
                                : () {
                                    startCountdown(currentLevelIndex + 1);
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: emas,
                              foregroundColor: hijau,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: Text(
                              'Lanjut ke Level ${currentLevel + 1} →',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  const SizedBox(height: 12),
              ],
            ),
          ),

          // OVERLAY COUNTDOWN.
          if (isCountdown)
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                child: Container(
                  color: Colors.black.withValues(alpha: 0.6),
                  child: Center(
                    child: Text(
                      countdownValue > 0 ? '$countdownValue' : 'GO!',
                      style: const TextStyle(
                        fontSize: 100,
                        fontWeight: FontWeight.bold,
                        color: emas,
                        fontFamily: 'Serif',
                        shadows: [
                          Shadow(color: Colors.black54, blurRadius: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // OVERLAY HASIL.
          if (isGameOver) _buildGameOverOverlay(),

          // INDIKATOR PENYIMPANAN SKOR.
          if (isSavingScore)
            Positioned.fill(
              child: Container(
                color: Colors.black38,
                child: const Center(
                  child: Card(
                    child: Padding(
                      padding: EdgeInsets.all(22),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 14),
                          Text('Menyimpan skor...'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    timer?.cancel();
    countdownTimer?.cancel();

    _shuffleController.dispose();
    _gyroSubscription?.cancel();

    super.dispose();
  }
}
