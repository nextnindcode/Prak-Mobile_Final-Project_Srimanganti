import 'package:get/get.dart';

import '../models/stamp_model.dart';
import '../services/db_helper.dart';
import '../services/supabase_service.dart';

class StampController extends GetxController {
  final DBHelper _dbHelper = DBHelper();
  final SupabaseService _supabaseService = SupabaseService();

  final RxList<StampModel> stamps = <StampModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;

  final RxInt totalStamp = 0.obs;

  String? userEmail;

  @override
  void onInit() {
    super.onInit();
    initializePassport();
  }

  // ==========================================
  // INISIALISASI PASPOR BUDAYA
  // ==========================================

  Future<void> initializePassport() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      userEmail = await _dbHelper.getSesi();

      if (userEmail == null || userEmail!.isEmpty) {
        errorMessage.value = 'Sesi pengguna tidak ditemukan.';
        return;
      }

      await syncCompletedTickets();
      await loadStamps();
    } catch (e) {
      errorMessage.value = 'Gagal memuat Paspor Budaya: $e';
    } finally {
      isLoading.value = false;
    }
  }

  // ==========================================
  // SINKRONISASI TIKET SELESAI
  // ==========================================

  Future<void> syncCompletedTickets() async {
    final email = userEmail;

    if (email == null || email.isEmpty) return;

    await _supabaseService.cekDanUpdateTiketSelesai(email);

    final tickets = await _supabaseService.getHistoryTiket(email);

    final completedTickets = tickets.where((ticket) {
      final status = ticket['status']?.toString().trim().toLowerCase();
      return status == 'selesai';
    }).toList();

    final database = await _dbHelper.database;

    for (final ticket in completedTickets) {
      final ticketId = ticket['id']?.toString() ?? '';
      final title = ticket['judul_pagelaran']?.toString().trim() ?? '';

      if (ticketId.isEmpty || title.isEmpty) continue;

      final stampCode = _generateStampCode(title);

      await database.transaction((txn) async {
        // Cek apakah stamp untuk pagelaran ini sudah tersedia.
        final existingStamp = await txn.query(
          'stamp_catalog',
          where: 'stamp_code = ?',
          whereArgs: [stampCode],
          limit: 1,
        );

        int stampId;

        if (existingStamp.isNotEmpty) {
          stampId = existingStamp.first['id'] as int;
        } else {
          stampId = await txn.insert('stamp_catalog', {
            'stamp_code': stampCode,
            'stamp_name': title,
            'description': 'Kenangan kunjungan pagelaran $title.',
            'image_asset': '',
          });
        }

        // Cek apakah tiket ini sudah pernah memberikan stamp.
        final existingTicketStamp = await txn.query(
          'user_stamps',
          where: 'user_email = ? AND ticket_id = ?',
          whereArgs: [email, ticketId],
          limit: 1,
        );

        if (existingTicketStamp.isNotEmpty) return;

        // Satu pengguna hanya mengumpulkan satu stamp
        // untuk setiap pagelaran yang sama.
        final existingUserStamp = await txn.query(
          'user_stamps',
          where: 'user_email = ? AND stamp_id = ?',
          whereArgs: [email, stampId],
          limit: 1,
        );

        if (existingUserStamp.isNotEmpty) return;

        await txn.insert('user_stamps', {
          'user_email': email,
          'ticket_id': ticketId,
          'stamp_id': stampId,
          'earned_at': DateTime.now().toIso8601String(),
        });
      });
    }
  }

  // ==========================================
  // MEMBUAT KODE STAMP
  // ==========================================

  String _generateStampCode(String title) {
    final normalized = title
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');

    return normalized.isEmpty ? 'pagelaran_budaya' : normalized;
  }

  // ==========================================
  // MEMUAT KOLEKSI STAMP
  // ==========================================

  Future<void> loadStamps() async {
    final email = userEmail;

    if (email == null || email.isEmpty) return;

    final database = await _dbHelper.database;

    final result = await database.rawQuery(
      '''
      SELECT
        sc.id AS id,
        sc.stamp_code AS stamp_code,
        sc.stamp_name AS stamp_name,
        sc.description AS description,
        sc.image_asset AS image_asset,
        us.ticket_id AS ticket_id,
        us.earned_at AS earned_at
      FROM stamp_catalog sc
      INNER JOIN user_stamps us
        ON sc.id = us.stamp_id
      WHERE us.user_email = ?
      ORDER BY us.earned_at DESC
      ''',
      [email],
    );

    stamps.assignAll(result.map((item) => StampModel.fromMap(item)).toList());

    totalStamp.value = stamps.length;
  }

  // ==========================================
  // REFRESH PASPOR BUDAYA
  // ==========================================

  Future<void> refreshPassport() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      await syncCompletedTickets();
      await loadStamps();
    } catch (e) {
      errorMessage.value = 'Gagal memperbarui Paspor Budaya: $e';
    } finally {
      isLoading.value = false;
    }
  }

  // ==========================================
  // CEK KEPEMILIKAN STAMP
  // ==========================================

  bool hasCollectedStamp(String stampCode) {
    return stamps.any((stamp) => stamp.stampCode == stampCode);
  }
}
