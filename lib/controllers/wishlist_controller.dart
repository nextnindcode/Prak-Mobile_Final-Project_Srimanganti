import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../services/db_helper.dart';

class WishlistController extends GetxController {
  final DBHelper _dbHelper = DBHelper();

  // ==========================================
  // STATE REAKTIF
  // ==========================================

  final RxList<Map<String, dynamic>> wishlist = <Map<String, dynamic>>[].obs;

  final RxBool isLoading = false.obs;
  final RxBool isProcessing = false.obs;

  final RxnString errorMessage = RxnString();
  final RxnString userEmail = RxnString();

  // ==========================================
  // INISIALISASI CONTROLLER
  // ==========================================

  @override
  void onInit() {
    super.onInit();
    loadWishlist();
  }

  // ==========================================
  // 1. MENGAMBIL EMAIL PENGGUNA
  // ==========================================

  Future<void> loadUserEmail() async {
    try {
      final email = await _dbHelper.getSesi();

      if (email == null || email.trim().isEmpty) {
        userEmail.value = null;
        wishlist.clear();

        throw Exception(
          'Sesi pengguna tidak ditemukan. Silakan login kembali.',
        );
      }

      userEmail.value = email.trim().toLowerCase();
    } catch (e) {
      debugPrint('ERROR LOAD USER EMAIL: $e');
      rethrow;
    }
  }

  // ==========================================
  // 2. MEMUAT DAFTAR WISHLIST
  // ==========================================

  Future<void> loadWishlist() async {
    if (isLoading.value) return;

    isLoading.value = true;
    errorMessage.value = null;

    try {
      await loadUserEmail();

      final email = userEmail.value!;

      final data = await _dbHelper.getWishlist(email);

      wishlist.assignAll(data);
    } catch (e) {
      debugPrint('ERROR LOAD WISHLIST: $e');

      wishlist.clear();

      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading.value = false;
    }
  }

  // ==========================================
  // 3. MEMERIKSA STATUS WISHLIST
  // ==========================================

  bool isWishlisted(String judulPagelaran) {
    final judul = judulPagelaran.trim();

    return wishlist.any((item) => item['judul_pagelaran']?.toString() == judul);
  }

  // ==========================================
  // 4. TAMBAH / HAPUS WISHLIST
  // ==========================================

  Future<void> toggleWishlist({
    required String judulPagelaran,
    required String hariPagelaran,
    required String imageAsset,
    String? deskripsi,
  }) async {
    if (isProcessing.value) return;

    isProcessing.value = true;

    try {
      if (userEmail.value == null) {
        await loadUserEmail();
      }

      final email = userEmail.value!;

      // Periksa langsung ke SQLite.
      final sudahAda = await _dbHelper.isInWishlist(
        userEmail: email,
        judulPagelaran: judulPagelaran,
      );

      if (sudahAda) {
        await _dbHelper.removeWishlistByTitle(
          userEmail: email,
          judulPagelaran: judulPagelaran,
        );

        wishlist.removeWhere(
          (item) =>
              item['judul_pagelaran']?.toString() == judulPagelaran.trim(),
        );

        debugPrint('Wishlist berhasil dihapus.');
      } else {
        await _dbHelper.addWishlist(
          userEmail: email,
          judulPagelaran: judulPagelaran,
          hariPagelaran: hariPagelaran,
          imageAsset: imageAsset,
          deskripsi: deskripsi,
        );

        // Ambil ulang data setelah berhasil disimpan.
        final data = await _dbHelper.getWishlist(email);
        wishlist.assignAll(data);

        debugPrint('Wishlist berhasil ditambahkan.');
      }

      errorMessage.value = null;
    } catch (e) {
      debugPrint('ERROR TOGGLE WISHLIST: $e');

      errorMessage.value = e.toString().replaceFirst('Exception: ', '');

      rethrow;
    } finally {
      isProcessing.value = false;
    }
  }

  // ==========================================
  // 5. MENGHAPUS WISHLIST BERDASARKAN ID
  // ==========================================

  Future<void> removeWishlist(int wishlistId) async {
    if (isProcessing.value) return;

    isProcessing.value = true;

    try {
      if (userEmail.value == null) {
        await loadUserEmail();
      }

      final email = userEmail.value!;

      final jumlahTerhapus = await _dbHelper.removeWishlist(
        wishlistId: wishlistId,
        userEmail: email,
      );

      if (jumlahTerhapus > 0) {
        wishlist.removeWhere((item) => item['id'] == wishlistId);

        errorMessage.value = null;

        debugPrint('Wishlist berhasil dihapus.');
      } else {
        throw Exception('Data Wishlist tidak ditemukan.');
      }
    } catch (e) {
      debugPrint('ERROR REMOVE WISHLIST: $e');

      errorMessage.value = e.toString().replaceFirst('Exception: ', '');

      rethrow;
    } finally {
      isProcessing.value = false;
    }
  }

  // ==========================================
  // 6. REFRESH WISHLIST
  // ==========================================

  Future<void> refreshWishlist() async {
    await loadWishlist();
  }

  // ==========================================
  // 7. MEMBERSIHKAN DATA SAAT LOGOUT
  // ==========================================

  void clearWishlist() {
    wishlist.clear();
    userEmail.value = null;
    errorMessage.value = null;
  }

  @override
  void onClose() {
    wishlist.clear();
    super.onClose();
  }
}
