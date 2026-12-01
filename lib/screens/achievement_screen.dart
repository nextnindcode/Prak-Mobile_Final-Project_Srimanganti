import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/achievement_controller.dart';
import '../models/achievement_model.dart';

class AchievementScreen extends StatelessWidget {
  AchievementScreen({super.key});

  final AchievementController controller = Get.put(AchievementController());

  static const Color hijau = Color(0xFF0B3D2E);
  static const Color emas = Color(0xFFD4AF37);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F5F0),
      appBar: AppBar(
        title: const Text(
          'Achievement',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: hijau,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.achievements.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.errorMessage.value.isNotEmpty &&
            controller.achievements.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                controller.errorMessage.value,
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: controller.refreshAchievements,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: hijau,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.emoji_events, color: emas, size: 38),
                    const SizedBox(height: 12),
                    const Text(
                      'Pencapaian Budayamu',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${controller.unlockedCount} dari '
                      '${controller.totalAchievements} lencana terbuka',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: controller.totalAchievements == 0
                          ? 0
                          : controller.unlockedCount /
                                controller.totalAchievements,
                      backgroundColor: Colors.white24,
                      color: emas,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Daftar Lencana',
                style: TextStyle(
                  color: hijau,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ...controller.achievements.map(_buildAchievementCard),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildAchievementCard(AchievementModel achievement) {
    final unlocked = achievement.isUnlocked;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: unlocked ? emas : Colors.grey.shade300),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: unlocked ? const Color(0xFFFFF3CD) : Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              unlocked ? Icons.workspace_premium : Icons.lock_outline,
              color: unlocked ? emas : Colors.grey,
              size: 30,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  achievement.name,
                  style: const TextStyle(
                    color: hijau,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  achievement.description,
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
                if (unlocked && achievement.earnedAt != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      'Terbuka: ${achievement.earnedAt!.split('T').first}',
                      style: const TextStyle(
                        color: hijau,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            unlocked ? Icons.check_circle : Icons.lock,
            color: unlocked ? Colors.green : Colors.grey,
          ),
        ],
      ),
    );
  }
}
