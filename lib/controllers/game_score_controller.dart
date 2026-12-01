import 'package:get/get.dart';

import '../models/game_score_model.dart';
import '../services/db_helper.dart';

class GameScoreController extends GetxController {
  final DBHelper _db = DBHelper();

  final RxList<GameScoreModel> scores = <GameScoreModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final RxString userEmail = ''.obs;

  int get totalCompletedLevels => scores.where((item) => item.completed).length;

  int get totalBestScore =>
      scores.fold(0, (total, item) => total + item.bestScore);

  @override
  void onInit() {
    super.onInit();
    loadScores();
  }

  Future<String?> _getLoggedInEmail() async {
    if (userEmail.value.isNotEmpty) return userEmail.value;

    final email = await _db.getSesi();

    if (email == null || email.isEmpty) {
      errorMessage.value = 'Sesi pengguna tidak ditemukan.';
      return null;
    }

    userEmail.value = email;
    return email;
  }

  Future<void> loadScores() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final email = await _getLoggedInEmail();
      if (email == null) return;

      final result = await _db.getGameScores(email);

      scores.assignAll(
        result.map((item) => GameScoreModel.fromMap(item)).toList(),
      );

      scores.sort((a, b) => a.level.compareTo(b.level));
    } catch (e) {
      errorMessage.value = 'Gagal memuat skor: $e';
    } finally {
      isLoading.value = false;
    }
  }

  Future<int?> saveLevelScore({
    required int level,
    required int remainingSeconds,
  }) async {
    try {
      errorMessage.value = '';

      final email = await _getLoggedInEmail();
      if (email == null) return null;

      final score = remainingSeconds.clamp(0, 999999) * 100;

      await _db.saveGameScore(userEmail: email, level: level, score: score);

      await loadScores();
      return score;
    } catch (e) {
      errorMessage.value = 'Gagal menyimpan skor: $e';
      return null;
    }
  }

  int getBestScoreForLevel(int level) {
    for (final item in scores) {
      if (item.level == level) return item.bestScore;
    }
    return 0;
  }

  int getLatestScoreForLevel(int level) {
    for (final item in scores) {
      if (item.level == level) return item.latestScore;
    }
    return 0;
  }

  bool isLevelCompleted(int level) {
    return scores.any((item) => item.level == level && item.completed);
  }

  Future<void> refreshScores() => loadScores();
}
