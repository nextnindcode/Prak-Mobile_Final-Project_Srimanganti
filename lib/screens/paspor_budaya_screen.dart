import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/stamp_controller.dart';
import '../models/stamp_model.dart';

class PasporBudayaScreen extends StatelessWidget {
  PasporBudayaScreen({super.key});

  final StampController controller = Get.put(StampController());

  static const Color hijau = Color(0xFF0B3D2E);
  static const Color emas = Color(0xFFD4AF37);
  static const Color latar = Color(0xFFF7F5F0);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: latar,
      appBar: AppBar(
        title: const Text(
          'Paspor Budaya',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: hijau,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.stamps.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.errorMessage.value.isNotEmpty &&
            controller.stamps.isEmpty) {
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

        final collected = controller.stamps
            .where((stamp) => stamp.isCollected)
            .length;

        return RefreshIndicator(
          onRefresh: controller.refreshPassport,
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
                    const Icon(Icons.auto_awesome, color: emas, size: 34),
                    const SizedBox(height: 12),
                    const Text(
                      'Jelajahi Warisan Budaya',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Kumpulkan stempel digital dari pagelaran '
                      'budaya yang telah kamu kunjungi.',
                      style: TextStyle(color: Colors.white70, height: 1.4),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Text(
                          '$collected stempel terkumpul',
                          style: const TextStyle(
                            color: emas,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        const Icon(Icons.workspace_premium, color: emas),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Koleksi Stempel',
                style: TextStyle(
                  color: hijau,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              if (controller.stamps.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(28),
                  child: Text(
                    'Belum ada stempel. Selesaikan kunjungan '
                    'pagelaran untuk mulai mengumpulkan stempel.',
                    textAlign: TextAlign.center,
                  ),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: controller.stamps.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.88,
                  ),
                  itemBuilder: (context, index) {
                    return _buildStampCard(controller.stamps[index]);
                  },
                ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildStampCard(StampModel stamp) {
    final bool collected = stamp.isCollected;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: collected ? emas : Colors.grey.shade300,
          width: collected ? 1.5 : 1,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: collected ? const Color(0xFFFFF3CD) : Colors.grey.shade100,
              border: Border.all(
                color: collected ? emas : Colors.grey.shade400,
                width: 2,
              ),
            ),
            child: Icon(
              collected ? Icons.verified : Icons.lock_outline,
              color: collected ? hijau : Colors.grey,
              size: 38,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            stamp.stampName,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: hijau, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            collected ? 'Sudah dikumpulkan' : 'Belum diperoleh',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: collected ? hijau : Colors.grey,
              fontSize: 12,
            ),
          ),
          if (collected && stamp.earnedAt != null)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(
                stamp.earnedAt!.split('T').first,
                style: const TextStyle(color: Colors.grey, fontSize: 10),
              ),
            ),
        ],
      ),
    );
  }
}
