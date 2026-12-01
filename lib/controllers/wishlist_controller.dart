import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../services/wishlist_service.dart';
import '../services/db_helper.dart';

class WishlistController extends GetxController {
  final WishlistService _wishlistService = WishlistService();

  // DATA REAKTIF
  final RxList<Map<String, dynamic>> wishlist = <Map<String, dynamic>>[].obs;

  final RxBool isLoading = false.obs;
  final RxBool isProcessing = false.obs;

  final RxnString errorMessage = RxnString();
  final RxnString userEmail = RxnString();

  // Dipanggil otomatis ketika controller dibuat.
  @override
  void onInit() {
    super.onInit();
    loadWishlist();
  }

  // 1. MENGAMBIL EMAIL PENGGUNA DARI SQLITE
  Future<void> loadUserEmail() async {
    try {
      final email = await DBHelper().getSesi();

      if (email == null || email.trim().isEmpty) {
        userEmail.value = null;
        throw Exception('Sesi pengguna tidak ditemukan. Silakan login.');
      }

      userEmail.value = email.trim().toLowerCase();
    } catch (e) {
      debugPrint('ERROR LOAD USER EMAIL: $e');
      rethrow;
    }
  }

  // 2. MEMUAT DAFTAR WISHLIST
  Future<void> loadWishlist() async {
    if (isLoading.value) return;

    isLoading.value = true;
    errorMessage.value = null;

    try {
      await loadUserEmail();

      final email = userEmail.value!;

      final data = await _wishlistService.getWishlist(email);

      wishlist.assignAll(data);
    } catch (e) {
      debugPrint('ERROR LOAD WISHLIST CONTROLLER: $e');

      wishlist.clear();
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading.value = false;
    }
  }

  // 3. MEMERIKSA APAKAH PAGELARAN ADA DI WISHLIST
  bool isWishlisted(String judulPagelaran) {
    return wishlist.any(
      (item) => item['judul_pagelaran']?.toString() == judulPagelaran.trim(),
    );
  }

  // 4. MENAMBAHKAN ATAU MENGHAPUS WISHLIST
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

      final sudahAda = isWishlisted(judulPagelaran);

      if (sudahAda) {
        await _wishlistService.removeWishlistByTitle(
          userEmail: email,
          judulPagelaran: judulPagelaran,
        );

        wishlist.removeWhere(
          (item) =>
              item['judul_pagelaran']?.toString() == judulPagelaran.trim(),
        );

        debugPrint('Pagelaran dihapus dari wishlist.');
      } else {
        await _wishlistService.addWishlist(
          userEmail: email,
          judulPagelaran: judulPagelaran,
          hariPagelaran: hariPagelaran,
          imageAsset: imageAsset,
          deskripsi: deskripsi,
        );

        // Muat ulang agar data sesuai dengan database.
        await loadWishlist();

        debugPrint('Pagelaran ditambahkan ke wishlist.');
      }
    } catch (e) {
      debugPrint('ERROR TOGGLE WISHLIST: $e');

      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
      rethrow;
    } finally {
      isProcessing.value = false;
    }
  }

  // 5. MENGHAPUS WISHLIST BERDASARKAN ID
  Future<void> removeWishlist(int wishlistId) async {
    if (isProcessing.value) return;

    isProcessing.value = true;

    try {
      if (userEmail.value == null) {
        await loadUserEmail();
      }

      await _wishlistService.removeWishlist(
        wishlistId: wishlistId,
        userEmail: userEmail.value!,
      );

      wishlist.removeWhere(
        (item) => item['id'].toString() == wishlistId.toString(),
      );

      debugPrint('Wishlist berhasil dihapus.');
    } catch (e) {
      debugPrint('ERROR REMOVE WISHLIST CONTROLLER: $e');

      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
      rethrow;
    } finally {
      isProcessing.value = false;
    }
  }

  // 6. MEMUAT ULANG DATA WISHLIST
  Future<void> refreshWishlist() async {
    await loadWishlist();
  }

  // 7. MEMBERSIHKAN DATA SAAT PENGGUNA LOGOUT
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
