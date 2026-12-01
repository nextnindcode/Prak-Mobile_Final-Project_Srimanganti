import 'package:get/get.dart';

import '../models/achievement_model.dart';
import '../services/db_helper.dart';
import '../services/supabase_service.dart';

class AchievementController extends GetxController {
  final DBHelper _db = DBHelper();
  final SupabaseService _supabase = SupabaseService();

  final RxList<AchievementModel> achievements = <AchievementModel>[].obs;

  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final RxString userEmail = ''.obs;

  int get unlockedCount => achievements.where((item) => item.isUnlocked).length;

  int get totalAchievements => achievements.length;

  @override
  void onInit() {
    super.onInit();
    initializeAchievements();
  }

  Future<String?> _getEmail() async {
    if (userEmail.value.isNotEmpty) return userEmail.value;

    final email = await _db.getSesi();

    if (email == null || email.isEmpty) {
      errorMessage.value = 'Sesi pengguna tidak ditemukan.';
      return null;
    }

    userEmail.value = email;
    return email;
  }

  Future<void> initializeAchievements() async {
    await checkAchievements();
  }

  Future<void> checkAchievements() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final email = await _getEmail();
      if (email == null) return;

      // Pastikan tiket yang tanggal kunjungannya telah lewat
      // diperbarui menjadi Selesai sebelum menghitung pencapaian.
      await _supabase.cekDanUpdateTiketSelesai(email);

      final tickets = await _supabase.getHistoryTiket(email);
      final completedTickets = tickets
          .where(
            (ticket) =>
                (ticket['status'] ?? '').toString().toLowerCase() == 'selesai',
          )
          .toList();

      final completedVisits = completedTickets.length;

      final db = await _db.database;

      final stampResult = await db.rawQuery(
        'SELECT COUNT(*) AS total FROM user_stamps WHERE user_email = ?',
        [email],
      );
      final totalStamps = (stampResult.first['total'] as num?)?.toInt() ?? 0;

      final gameScores = await _db.getGameScores(email);
      final completedLevels = gameScores
          .where((score) => (score['completed'] as num?)?.toInt() == 1)
          .map((score) => (score['level'] as num).toInt())
          .toSet();

      // Buka achievement kunjungan.
      if (completedVisits >= 1) {
        await _db.unlockAchievement(
          userEmail: email,
          achievementCode: 'first_visit',
        );
      }

      if (completedVisits >= 3) {
        await _db.unlockAchievement(
          userEmail: email,
          achievementCode: 'visit_explorer',
        );
      }

      if (completedVisits >= 5) {
        await _db.unlockAchievement(
          userEmail: email,
          achievementCode: 'culture_collector',
        );
      }

      if (completedVisits >= 10) {
        await _db.unlockAchievement(
          userEmail: email,
          achievementCode: 'keraton_lover',
        );
      }

      // Buka achievement permainan.
      if (completedLevels.contains(1)) {
        await _db.unlockAchievement(
          userEmail: email,
          achievementCode: 'game_level_1',
        );
      }

      if (completedLevels.contains(2)) {
        await _db.unlockAchievement(
          userEmail: email,
          achievementCode: 'game_level_2',
        );
      }

      if (completedLevels.containsAll({1, 2, 3})) {
        await _db.unlockAchievement(
          userEmail: email,
          achievementCode: 'game_level_3',
        );
      }

      // Buka achievement koleksi stempel.
      if (totalStamps >= 3) {
        await _db.unlockAchievement(
          userEmail: email,
          achievementCode: 'stamp_collector',
        );
      }

      await loadAchievements(email);
    } catch (e) {
      errorMessage.value = 'Gagal memeriksa achievement: $e';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadAchievements([String? email]) async {
    try {
      final targetEmail = email ?? await _getEmail();
      if (targetEmail == null) return;

      final catalog = await _db.getAchievementCatalog();
      final unlocked = await _db.getUserAchievements(targetEmail);

      final unlockedById = <int, Map<String, dynamic>>{};

      for (final item in unlocked) {
        final id = (item['achievement_id'] as num).toInt();
        unlockedById[id] = item;
      }

      achievements.assignAll(
        catalog.map((item) {
          final id = (item['id'] as num).toInt();
          final earned = unlockedById[id];

          return AchievementModel.fromMap({
            ...item,
            'earned_at': earned?['earned_at'],
          });
        }).toList(),
      );
    } catch (e) {
      errorMessage.value = 'Gagal memuat daftar achievement: $e';
    }
  }

  Future<void> refreshAchievements() async {
    await checkAchievements();
  }

  bool isUnlocked(String achievementCode) {
    return achievements.any(
      (item) => item.achievementCode == achievementCode && item.isUnlocked,
    );
  }
}
