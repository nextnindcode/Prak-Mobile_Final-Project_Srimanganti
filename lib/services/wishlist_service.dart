import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class WishlistService {
  final SupabaseClient _client = Supabase.instance.client;

  // Membersihkan email agar formatnya konsisten.
  String _normalizeEmail(String email) {
    final cleanEmail = email.trim().toLowerCase();

    if (cleanEmail.isEmpty) {
      throw Exception('Email pengguna tidak boleh kosong.');
    }

    return cleanEmail;
  }

  // 1. MENGAMBIL SEMUA WISHLIST PENGGUNA
  Future<List<Map<String, dynamic>>> getWishlist(String userEmail) async {
    try {
      final email = _normalizeEmail(userEmail);

      final response = await _client
          .from('wishlist')
          .select()
          .eq('user_email', email)
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } on PostgrestException catch (e) {
      debugPrint('ERROR GET WISHLIST: ${e.message}');
      throw Exception('Gagal mengambil wishlist: ${e.message}');
    } catch (e) {
      debugPrint('ERROR GET WISHLIST: $e');
      throw Exception('Terjadi kesalahan saat mengambil wishlist: $e');
    }
  }

  // 2. MEMERIKSA APAKAH PAGELARAN SUDAH ADA DI WISHLIST
  Future<bool> isInWishlist({
    required String userEmail,
    required String judulPagelaran,
  }) async {
    try {
      final email = _normalizeEmail(userEmail);
      final judul = judulPagelaran.trim();

      if (judul.isEmpty) {
        throw Exception('Judul pagelaran tidak boleh kosong.');
      }

      final response = await _client
          .from('wishlist')
          .select('id')
          .eq('user_email', email)
          .eq('judul_pagelaran', judul)
          .maybeSingle();

      return response != null;
    } on PostgrestException catch (e) {
      debugPrint('ERROR CHECK WISHLIST: ${e.message}');
      throw Exception('Gagal memeriksa wishlist: ${e.message}');
    } catch (e) {
      debugPrint('ERROR CHECK WISHLIST: $e');
      rethrow;
    }
  }

  // 3. MENAMBAHKAN PAGELARAN KE WISHLIST
  Future<void> addWishlist({
    required String userEmail,
    required String judulPagelaran,
    required String hariPagelaran,
    required String imageAsset,
    String? deskripsi,
  }) async {
    try {
      final email = _normalizeEmail(userEmail);
      final judul = judulPagelaran.trim();
      final hari = hariPagelaran.trim();
      final gambar = imageAsset.trim();

      if (judul.isEmpty) {
        throw Exception('Judul pagelaran tidak boleh kosong.');
      }

      if (hari.isEmpty) {
        throw Exception('Hari pagelaran tidak boleh kosong.');
      }

      if (gambar.isEmpty) {
        throw Exception('Gambar pagelaran tidak boleh kosong.');
      }

      // Cegah data yang sama dimasukkan dua kali.
      final sudahAda = await isInWishlist(
        userEmail: email,
        judulPagelaran: judul,
      );

      if (sudahAda) {
        throw Exception('Pagelaran sudah ada di wishlist.');
      }

      await _client.from('wishlist').insert({
        'user_email': email,
        'judul_pagelaran': judul,
        'hari_pagelaran': hari,
        'image_asset': gambar,
        'deskripsi': deskripsi?.trim(),
      });

      debugPrint('Wishlist berhasil ditambahkan: $judul');
    } on PostgrestException catch (e) {
      debugPrint('ERROR ADD WISHLIST: ${e.message}');
      throw Exception('Gagal menambahkan wishlist: ${e.message}');
    } catch (e) {
      debugPrint('ERROR ADD WISHLIST: $e');
      rethrow;
    }
  }

  // 4. MENGHAPUS PAGELARAN DARI WISHLIST
  Future<void> removeWishlist({
    required int wishlistId,
    required String userEmail,
  }) async {
    try {
      final email = _normalizeEmail(userEmail);

      await _client
          .from('wishlist')
          .delete()
          .eq('id', wishlistId)
          .eq('user_email', email);

      debugPrint('Wishlist berhasil dihapus. ID: $wishlistId');
    } on PostgrestException catch (e) {
      debugPrint('ERROR REMOVE WISHLIST: ${e.message}');
      throw Exception('Gagal menghapus wishlist: ${e.message}');
    } catch (e) {
      debugPrint('ERROR REMOVE WISHLIST: $e');
      rethrow;
    }
  }

  // 5. MENGHAPUS WISHLIST BERDASARKAN JUDUL
  Future<void> removeWishlistByTitle({
    required String userEmail,
    required String judulPagelaran,
  }) async {
    try {
      final email = _normalizeEmail(userEmail);
      final judul = judulPagelaran.trim();

      await _client
          .from('wishlist')
          .delete()
          .eq('user_email', email)
          .eq('judul_pagelaran', judul);

      debugPrint('Wishlist berhasil dihapus: $judul');
    } on PostgrestException catch (e) {
      debugPrint('ERROR REMOVE WISHLIST: ${e.message}');
      throw Exception('Gagal menghapus wishlist: ${e.message}');
    } catch (e) {
      debugPrint('ERROR REMOVE WISHLIST: $e');
      rethrow;
    }
  }
}
