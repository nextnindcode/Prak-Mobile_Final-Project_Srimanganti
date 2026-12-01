import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'dart:convert';
import 'dart:io';

import 'hash_helper.dart';

class SupabaseService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<bool> isEmailRegistered(String email) async {
    try {
      final cleanEmail = email.trim().toLowerCase();

      final response = await _client
          .from('users')
          .select('email')
          .eq('email', cleanEmail)
          .maybeSingle();

      return response != null;
    } catch (e) {
      throw Exception('Gagal memeriksa email: $e');
    }
  }

  Future<void> createUser({
    required String email,
    required String nama,
    required String noWa,
    required String kewarganegaraan,
    required String password,
  }) async {
    try {
      final cleanEmail = email.trim().toLowerCase();
      final cleanPassword = password.trim();

      final hashedPassword = HashHelper.hashPassword(cleanPassword);

      await _client.from('users').insert({
        'email': cleanEmail,
        'nama_lengkap': nama,
        'no_whatsapp': noWa,
        'kewarganegaraan': kewarganegaraan,
        'password': hashedPassword,
      });
    } catch (e) {
      throw Exception('Gagal menyimpan user: $e');
    }
  }

  Future<bool> cekLoginOnline(String email, String password) async {
    try {
      final cleanEmail = email.trim().toLowerCase();
      final cleanPassword = password.trim();

      final response = await _client
          .from('users')
          .select('password')
          .eq('email', cleanEmail)
          .maybeSingle();

      if (response == null) return false;

      final storedHash = response['password']?.toString() ?? '';

      if (storedHash.isEmpty) return false;

      final isValid = HashHelper.verifyPassword(cleanPassword, storedHash);

      if (!isValid) return false;

      // Migrasi otomatis hash SHA-256 lama ke PBKDF2.
      if (HashHelper.isLegacyHash(storedHash)) {
        try {
          final newHash = HashHelper.hashPassword(cleanPassword);

          await _client
              .from('users')
              .update({'password': newHash})
              .eq('email', cleanEmail);

          debugPrint('Hash password akun berhasil dimigrasikan ke PBKDF2.');
        } catch (e) {
          debugPrint('Migrasi hash password gagal: $e');
        }
      }

      return true;
    } catch (e) {
      throw Exception('Gagal cek login online: $e');
    }
  }

  Future<Map<String, dynamic>?> getUserProfile(String email) async {
    try {
      final response = await _client
          .from('users')
          .select('email, nama_lengkap, no_whatsapp, kewarganegaraan')
          .eq('email', email.trim().toLowerCase())
          .maybeSingle();

      return response;
    } catch (e) {
      throw Exception('Gagal mengambil profil: $e');
    }
  }

  Future<void> updateProfile({
    required String email,
    required String nama,
    required String noWa,
  }) async {
    try {
      await _client
          .from('users')
          .update({'nama_lengkap': nama, 'no_whatsapp': noWa})
          .eq('email', email);
    } catch (e) {
      throw Exception('Gagal update profil online: $e');
    }
  }

  Future<void> updatePassword({
    required String email,
    required String newPassword,
  }) async {
    try {
      final cleanEmail = email.trim().toLowerCase();
      final cleanPassword = newPassword.trim();

      final hashedPassword = HashHelper.hashPassword(cleanPassword);

      await _client
          .from('users')
          .update({'password': hashedPassword})
          .eq('email', cleanEmail);
    } catch (e) {
      throw Exception('Gagal update password online: $e');
    }
  }

  Future<String?> uploadFotoProfil(String email, String filePath) async {
    try {
      final file = File(filePath);
      final fileName = '${email.replaceAll('@', '_')}.jpg';

      await _client.storage
          .from('avatars')
          .upload(
            fileName,
            file,
            fileOptions: const FileOptions(cacheControl: '3600', upsert: true),
          );

      return _client.storage.from('avatars').getPublicUrl(fileName);
    } catch (e) {
      debugPrint('Gagal upload foto profil: $e');
      return null;
    }
  }

  Future<String?> getFotoProfilUrl(String email) async {
    try {
      final fileName = '${email.replaceAll('@', '_')}.jpg';

      final files = await _client.storage.from('avatars').list();

      if (files.any((file) => file.name == fileName)) {
        return _client.storage.from('avatars').getPublicUrl(fileName);
      }

      return null;
    } catch (e) {
      debugPrint('Gagal mengambil foto profil: $e');
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> getPagelaran() async {
    try {
      final response = await _client.from('pagelaran').select();

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      throw Exception('Gagal memuat pagelaran: $e');
    }
  }

  Future<void> createTiket({
    required String userEmail,
    required String judulPagelaran,
    required String kodeBooking,
    required int jumlahTiket,
    required int totalHarga,
    required String tanggalKunjungan,
    required String imageAsset,
  }) async {
    try {
      final kodeDanGambar = '$kodeBooking|${imageAsset.split('/').last}';

      await _client.from('tiket').insert({
        'user_email': userEmail,
        'judul_pagelaran': judulPagelaran,
        'kode_booking': kodeDanGambar,
        'jumlah_tiket': jumlahTiket,
        'total_harga': totalHarga,
        'status': 'Aktif',
        'tanggal_kunjungan': tanggalKunjungan,
      });
    } catch (e) {
      throw Exception('Gagal menyimpan tiket: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getHistoryTiket(String email) async {
    try {
      final response = await _client
          .from('tiket')
          .select()
          .eq('user_email', email)
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      throw Exception('Gagal memuat riwayat tiket: $e');
    }
  }

  Future<void> updateStatusTiket(String idTiket, String statusBaru) async {
    try {
      await _client
          .from('tiket')
          .update({'status': statusBaru})
          .eq('id', idTiket);
    } catch (e) {
      throw Exception('Gagal update status tiket: $e');
    }
  }

  // FUNGSI UNTUK DEMO DOSEN:
  // Mengubah semua tiket aktif menjadi selesai.
  Future<void> simulasiTiketSelesai(String email) async {
    try {
      await _client
          .from('tiket')
          .update({'status': 'Selesai'})
          .eq('user_email', email)
          .eq('status', 'Aktif');
    } catch (e) {
      throw Exception('Gagal simulasi tiket: $e');
    }
  }

  Future<void> cekDanUpdateTiketSelesai(String email) async {
    try {
      final dataTiket = await getHistoryTiket(email);

      final now = DateTime.now();
      final hariIni = DateTime(now.year, now.month, now.day);

      for (var tiket in dataTiket) {
        final status = tiket['status']?.toString().toLowerCase() ?? 'aktif';

        final tanggalStr = tiket['tanggal_kunjungan']?.toString();

        if (status == 'aktif' && tanggalStr != null) {
          final tanggalKunjungan = DateTime.parse(tanggalStr);

          if (tanggalKunjungan.isBefore(hariIni)) {
            await _client
                .from('tiket')
                .update({'status': 'Selesai'})
                .eq('id', tiket['id']);

            debugPrint("Tiket ${tiket['id']} otomatis diupdate jadi Selesai.");
          }
        }
      }
    } catch (e) {
      debugPrint('Gagal update status tiket otomatis: $e');
    }
  }

  Future<void> createUlasan({
    required String userEmail,
    required String judulPagelaran,
    required int rating,
    required String teksUlasan,
    required List<String> tags,
  }) async {
    try {
      await _client.from('ulasan').insert({
        'user_email': userEmail,
        'judul_pagelaran': judulPagelaran,
        'rating': rating,
        'teks_ulasan': teksUlasan,
        'tags': tags.join(', '),
      });
    } catch (e) {
      throw Exception('Gagal menyimpan ulasan: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getUlasan(String judulPagelaran) async {
    try {
      final response = await _client
          .from('ulasan')
          .select()
          .eq('judul_pagelaran', judulPagelaran)
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      throw Exception('Gagal memuat ulasan: $e');
    }
  }

  Future<String> generateRingkasanAI(String judulPagelaran) async {
    try {
      // Ambil API key dari file .env.
      final apiKey = dotenv.env['GROQ_API_KEY'];

      if (apiKey == null || apiKey.trim().isEmpty) {
        throw Exception(
          'API Key Groq tidak ditemukan. Periksa konfigurasi .env.',
        );
      }

      // Ambil seluruh ulasan dari Supabase.
      final ulasanData = await getUlasan(judulPagelaran);

      if (ulasanData.isEmpty) {
        return 'Belum ada ulasan untuk pagelaran ini.';
      }

      // Susun ulasan beserta rating dan tag.
      final semuaUlasan = ulasanData
          .map((u) {
            final rating = u['rating'] ?? 0;
            final teks = u['teks_ulasan']?.toString().trim() ?? '';
            final tags = u['tags']?.toString().trim() ?? '';

            return '''
Rating: $rating/5
Ulasan: ${teks.isEmpty ? 'Tidak ada komentar tertulis' : teks}
Tag: ${tags.isEmpty ? 'Tidak ada tag' : tags}
''';
          })
          .join('\n');

      final prompt =
          '''
Buat ringkasan ulasan penonton untuk pagelaran "$judulPagelaran".

Berikut data ulasan dari penonton:
$semuaUlasan

Ketentuan:
1. Gunakan bahasa Indonesia yang ramah dan mudah dipahami.
2. Maksimal 3 kalimat.
3. Rangkum kesan umum dan pengalaman penonton.
4. Perhatikan rating, komentar, serta tag yang diberikan.
5. Sebutkan kelebihan yang sering muncul dalam ulasan.
6. Jangan mengarang informasi di luar data ulasan.
7. Jangan menampilkan data pribadi pengguna.
''';

      final response = await http
          .post(
            Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $apiKey',
            },
            body: jsonEncode({
              'model': 'openai/gpt-oss-120b',
              'messages': [
                {
                  'role': 'system',
                  'content': 'Kamu adalah asisten virtual Srimanganti yang bertugas merangkum ulasan penonton pagelaran Keraton Yogyakarta.',
                },
                {'role': 'user', 'content': prompt},
              ],
              'max_completion_tokens': 300,
              'temperature': 0.5,
            }),
          )
          .timeout(const Duration(seconds: 45));

      final data = jsonDecode(response.body);

      if (response.statusCode != 200) {
        final errorMessage = data['error']?['message'] ?? response.body;

        throw Exception('Groq API (${response.statusCode}): $errorMessage');
      }

      if (data['choices'] == null || (data['choices'] as List).isEmpty) {
        throw Exception('AI tidak memberikan hasil ringkasan.');
      }

      final hasil = data['choices'][0]['message']['content']?.toString().trim();

      if (hasil == null || hasil.isEmpty) {
        throw Exception('Hasil ringkasan AI kosong.');
      }

      return hasil;
    } catch (e) {
      debugPrint('ERROR RINGKASAN AI: $e');

      return 'Gagal membuat ringkasan ulasan. Silakan coba kembali.\n\n$e';
    }
  }
}
