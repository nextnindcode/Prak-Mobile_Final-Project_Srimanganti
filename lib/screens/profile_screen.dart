import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';

import '../services/db_helper.dart';
import '../services/supabase_service.dart';
import 'auth_screen.dart';
import 'about_developer_screen.dart';

import 'package:get/get.dart';

import '../controllers/wishlist_controller.dart';
import 'paspor_budaya_screen.dart';
import 'achievement_screen.dart';
import '../controllers/stamp_controller.dart';
import '../controllers/game_score_controller.dart';
import '../controllers/achievement_controller.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool isBlurred = false;
  String activeModal = '';
  bool _isProcessing = false;

  String namaLengkap = 'Memuat...';
  String emailUser = 'Memuat...';
  String waUser = 'Memuat...';
  String? fotoProfilUrl;

  bool _isBiometricEnabled = false;

  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController waController = TextEditingController();
  final TextEditingController oldPassController = TextEditingController();
  final TextEditingController newPassController = TextEditingController();

  final ImagePicker _picker = ImagePicker();

  int _pentasDitonton = 0;
  int _tiketSiapDigunakan = 0;
  int _levelGames = 1;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    waController.dispose();
    oldPassController.dispose();
    newPassController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  void _closeLoadingDialog() {
    if (!mounted) return;

    Navigator.of(context, rootNavigator: true).pop();
  }

  Future<void> _showLoadingDialog() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
  }

  void _closeModal() {
    if (!mounted) return;

    setState(() {
      isBlurred = false;
      activeModal = '';
    });
  }

  Future<void> _loadUserData() async {
    try {
      final email = await DBHelper().getSesi();

      if (email == null || email.isEmpty) {
        if (!mounted) return;
        setState(() {
          namaLengkap = 'User';
          emailUser = '-';
          waUser = '-';
        });
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      final isBioEnabled = prefs.getBool('biometric_enabled') ?? false;

      try {
        final supabaseUser = await SupabaseService().getUserProfile(email);

        if (supabaseUser != null) {
          final nama = supabaseUser['nama_lengkap']?.toString() ?? 'User';
          final emailData = supabaseUser['email']?.toString() ?? email;
          final wa = supabaseUser['no_whatsapp']?.toString() ?? '-';

          if (!mounted) return;

          setState(() {
            namaLengkap = nama;
            emailUser = emailData;
            waUser = wa;
            _isBiometricEnabled = isBioEnabled;

            nameController.text = nama;
            emailController.text = emailData;
            waController.text = wa;
          });

          // Simpan data profil saja di SQLite.
          // Password tidak disimpan secara lokal.
          final db = await DBHelper().database;

          await db.update(
            'users',
            {'nama_lengkap': nama, 'no_whatsapp': wa, 'password': null},
            where: 'email = ?',
            whereArgs: [email],
          );
        } else {
          await _loadFromLocal(email, isBioEnabled);
        }
      } catch (e) {
        debugPrint('Gagal mengambil profil online: $e');
        await _loadFromLocal(email, isBioEnabled);
      }

      try {
        final url = await SupabaseService().getFotoProfilUrl(email);

        if (!mounted) return;

        setState(() {
          fotoProfilUrl = url;
        });
      } catch (e) {
        debugPrint('Gagal mengambil foto profil: $e');
      }
    } catch (e) {
      debugPrint('Gagal memuat data pengguna: $e');
    }

    await _loadStatistik();
  }

  Future<void> _loadFromLocal(String email, bool isBioEnabled) async {
    try {
      final user = await DBHelper().getUserByEmail(email);

      if (user != null && mounted) {
        setState(() {
          namaLengkap = user['nama_lengkap']?.toString() ?? 'User';
          emailUser = user['email']?.toString() ?? email;
          waUser = user['no_whatsapp']?.toString() ?? '-';

          _isBiometricEnabled = isBioEnabled;

          nameController.text = namaLengkap;
          emailController.text = emailUser;
          waController.text = waUser;
        });
      }
    } catch (e) {
      debugPrint('Gagal memuat profil lokal: $e');
    }
  }

  Future<void> _toggleBiometric(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setBool('biometric_enabled', value);

      if (!mounted) return;

      setState(() {
        _isBiometricEnabled = value;
      });

      _showMessage(
        value ? 'Fitur Biometrik diaktifkan!' : 'Fitur Biometrik dimatikan.',
      );
    } catch (e) {
      _showMessage('Gagal mengubah pengaturan biometrik: $e', isError: true);
    }
  }

  Future<void> _loadStatistik() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final level = prefs.getInt('level_games') ?? 1;

      int tiketAktif = 0;
      int tiketSelesai = 0;

      final email = await DBHelper().getSesi();

      if (email != null && email.isNotEmpty) {
        final data = await SupabaseService().getHistoryTiket(email);

        for (var item in data) {
          if (item['status'] == 'Aktif') {
            tiketAktif++;
          } else if (item['status'] == 'Selesai') {
            tiketSelesai++;
          }
        }
      }

      if (!mounted) return;

      setState(() {
        _levelGames = level;
        _tiketSiapDigunakan = tiketAktif;
        _pentasDitonton = tiketSelesai;
      });
    } catch (e) {
      debugPrint('Gagal memuat statistik: $e');
    }
  }

  Future<void> _gantiFoto() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 50,
      );

      if (image == null) return;

      final email = await DBHelper().getSesi();

      if (email == null || email.isEmpty) {
        _showMessage(
          'Sesi pengguna tidak ditemukan. Silakan login ulang.',
          isError: true,
        );
        return;
      }

      if (!mounted) return;

      setState(() {
        isBlurred = true;
      });

      final newUrl = await SupabaseService().uploadFotoProfil(
        email,
        image.path,
      );

      if (!mounted) return;

      setState(() {
        isBlurred = false;
      });

      if (newUrl != null) {
        setState(() {
          fotoProfilUrl = newUrl;
        });

        _showMessage('Foto profil berhasil diubah!');
      } else {
        _showMessage('Gagal mengunggah foto profil.', isError: true);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isBlurred = false;
      });

      _showMessage('Gagal mengambil foto: $e', isError: true);
    }
  }

  Future<void> _simpanIdentitas() async {
    if (_isProcessing) return;

    final nama = nameController.text.trim();
    final wa = waController.text.trim();

    if (nama.isEmpty || wa.isEmpty) {
      _showMessage('Nama dan nomor WhatsApp harus diisi.', isError: true);
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    await _showLoadingDialog();

    try {
      // Perbarui data online terlebih dahulu.
      await SupabaseService().updateProfile(
        email: emailUser,
        nama: nama,
        noWa: wa,
      );

      // Simpan data identitas ke SQLite.
      final db = await DBHelper().database;

      await db.update(
        'users',
        {'nama_lengkap': nama, 'no_whatsapp': wa, 'password': null},
        where: 'email = ?',
        whereArgs: [emailUser],
      );

      if (!mounted) return;

      _closeLoadingDialog();

      setState(() {
        namaLengkap = nama;
        waUser = wa;
        isBlurred = false;
        activeModal = '';
      });

      _showMessage('Data diri berhasil diperbarui!');
    } catch (e) {
      if (!mounted) return;

      _closeLoadingDialog();

      _showMessage('Gagal memperbarui data: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  bool _isPasswordStrong(String password) {
    final hasMinLength = password.length >= 8;
    final hasUppercase = RegExp(r'[A-Z]').hasMatch(password);
    final hasLowercase = RegExp(r'[a-z]').hasMatch(password);
    final hasNumber = RegExp(r'[0-9]').hasMatch(password);

    return hasMinLength && hasUppercase && hasLowercase && hasNumber;
  }

  Future<void> _simpanPassword() async {
    if (_isProcessing) return;

    final oldPassword = oldPassController.text;
    final newPassword = newPassController.text;

    if (oldPassword.isEmpty || newPassword.isEmpty) {
      _showMessage('Semua kolom password harus diisi.', isError: true);
      return;
    }

    if (!_isPasswordStrong(newPassword)) {
      _showMessage(
        'Password baru minimal 8 karakter, mengandung huruf besar, huruf kecil, dan angka.',
        isError: true,
      );
      return;
    }

    if (oldPassword == newPassword) {
      _showMessage(
        'Password baru harus berbeda dari password lama.',
        isError: true,
      );
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    await _showLoadingDialog();

    try {
      // Verifikasi password lama ke Supabase.
      // Tidak menggunakan password dari SQLite.
      final isValid = await SupabaseService().cekLoginOnline(
        emailUser,
        oldPassword,
      );

      if (!isValid) {
        throw Exception('Password lama tidak sesuai.');
      }

      // Perbarui password melalui service Supabase.
      await SupabaseService().updatePassword(
        email: emailUser,
        newPassword: newPassword,
      );

      // Pastikan SQLite tidak menyimpan password.
      final db = await DBHelper().database;

      await db.update(
        'users',
        {'password': null},
        where: 'email = ?',
        whereArgs: [emailUser],
      );

      oldPassController.clear();
      newPassController.clear();

      if (!mounted) return;

      _closeLoadingDialog();

      setState(() {
        isBlurred = false;
        activeModal = '';
      });

      _showMessage('Kata sandi berhasil diubah!');
    } catch (e) {
      if (!mounted) return;

      _closeLoadingDialog();

      final errorMessage = e.toString().replaceAll('Exception: ', '');

      _showMessage('Gagal mengubah password: $errorMessage', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _logout() async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      // Bersihkan data Wishlist dari memori.
      if (Get.isRegistered<WishlistController>()) {
        final controller = Get.find<WishlistController>();
        controller.clearWishlist();

        await Get.delete<WishlistController>(force: true);
      }
      if (Get.isRegistered<StampController>()) {
        await Get.delete<StampController>(force: true);
      }

      if (Get.isRegistered<GameScoreController>()) {
        await Get.delete<GameScoreController>(force: true);
      }

      if (Get.isRegistered<AchievementController>()) {
        await Get.delete<AchievementController>(force: true);
      }
      // Hapus sesi login lokal.
      await DBHelper().hapusSesi();

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const AuthScreen()),
        (route) => false,
      );
    } catch (e) {
      _showMessage('Gagal keluar dari akun: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _resetDataLokal() async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      if (Get.isRegistered<WishlistController>()) {
        final controller = Get.find<WishlistController>();
        controller.clearWishlist();

        await Get.delete<WishlistController>(force: true);
      }
      await DBHelper().hapusSesi();

      final db = await DBHelper().database;
      await db.delete('users');

      if (!mounted) return;

      _showMessage('Cache lokal berhasil dihapus. Silakan login ulang.');

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const AuthScreen()),
        (route) => false,
      );
    } catch (e) {
      _showMessage('Gagal menghapus data lokal: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                // HEADER
                Container(
                  width: double.infinity,
                  color: const Color(0xFF1A3C34),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Image.asset(
                        'assets/logo.png',
                        width: 50,
                        height: 50,
                        errorBuilder: (c, e, s) => const Icon(
                          Icons.image,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'KERATON NGAYOGYAKARTA',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Color(0xFFE6D5B8),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                                height: 1.2,
                              ),
                            ),
                            Text(
                              'Profil Saya',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _loadUserData,
                    color: const Color(0xFF0B3D2E),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
                      children: [
                        // KARTU PROFIL
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: const Color(0xFFF0EAD6)),
                          ),
                          child: Column(
                            children: [
                              Stack(
                                children: [
                                  ClipOval(
                                    child: fotoProfilUrl != null
                                        ? Image.network(
                                            fotoProfilUrl!,
                                            width: 90,
                                            height: 90,
                                            fit: BoxFit.cover,
                                            errorBuilder: (c, e, s) =>
                                                const Icon(
                                                  Icons.person,
                                                  size: 90,
                                                ),
                                          )
                                        : Image.asset(
                                            'assets/profil.jpg',
                                            width: 90,
                                            height: 90,
                                            fit: BoxFit.cover,
                                            errorBuilder: (c, e, s) =>
                                                const Icon(
                                                  Icons.person,
                                                  size: 90,
                                                ),
                                          ),
                                  ),
                                  Positioned(
                                    bottom: 0,
                                    right: 0,
                                    child: GestureDetector(
                                      onTap: _gantiFoto,
                                      child: Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF1A3C34),
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: Colors.white,
                                            width: 2,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.camera_alt,
                                          color: Colors.white,
                                          size: 14,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 12),

                              Text(
                                namaLengkap,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0B3D2E),
                                ),
                              ),

                              const SizedBox(height: 8),

                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE6D5B8),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  emailUser,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF153D1F),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 16),
                              const Divider(),
                              const SizedBox(height: 8),

                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  _buildStat(
                                    '$_pentasDitonton',
                                    'Pentas\nDitonton',
                                  ),
                                  _buildStat(
                                    '$_tiketSiapDigunakan',
                                    'Tiket\nSiap digunakan',
                                  ),
                                  _buildStat(
                                    '$_levelGames',
                                    'Level\nGames',
                                    color: const Color(0xFFD35400),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        const Text(
                          'PENGALAMAN BUDAYA',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),

                        const SizedBox(height: 12),

                        Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE6D5B8)),
                          ),
                          child: Column(
                            children: [
                              ListTile(
                                leading: const CircleAvatar(
                                  backgroundColor: Color(0xFFE6D5B8),
                                  child: Icon(
                                    Icons.auto_awesome,
                                    color: Color(0xFF0B3D2E),
                                  ),
                                ),
                                title: const Text(
                                  'Paspor Budaya',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                                subtitle: const Text(
                                  'Koleksi stempel dari pagelaran yang telah dikunjungi',
                                  style: TextStyle(fontSize: 11),
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => PasporBudayaScreen(),
                                    ),
                                  );
                                },
                              ),
                              const Divider(height: 1),
                              ListTile(
                                leading: const CircleAvatar(
                                  backgroundColor: Color(0xFFFFF3CD),
                                  child: Icon(
                                    Icons.workspace_premium,
                                    color: Color(0xFFB8860B),
                                  ),
                                ),
                                title: const Text(
                                  'Achievement',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                                subtitle: const Text(
                                  'Lihat lencana dan pencapaian akunmu',
                                  style: TextStyle(fontSize: 11),
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => AchievementScreen(),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        const Text(
                          'PENGATURAN AKUN',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),

                        const SizedBox(height: 12),

                        Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3E9D2),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE6D5B8)),
                          ),
                          child: Column(
                            children: [
                              ListTile(
                                leading: const Icon(
                                  Icons.edit,
                                  color: Color(0xFF0B3D2E),
                                ),
                                title: const Text(
                                  'Ubah Data Identitas Diri',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: const Text(
                                  'Nama Pribadi, Alamat, Email',
                                  style: TextStyle(fontSize: 11),
                                ),
                                onTap: () {
                                  setState(() {
                                    isBlurred = true;
                                    activeModal = 'identity';
                                  });
                                },
                              ),

                              const Divider(height: 1),

                              ListTile(
                                leading: const Icon(
                                  Icons.fingerprint,
                                  color: Color(0xFF0B3D2E),
                                ),
                                title: const Text(
                                  'Verifikasi Biometrik',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: const Text(
                                  'Aktifkan/Matikan login sidik jari',
                                  style: TextStyle(fontSize: 11),
                                ),
                                trailing: Switch(
                                  value: _isBiometricEnabled,
                                  onChanged: _toggleBiometric,
                                  activeThumbColor: const Color(0xFF0B3D2E),
                                ),
                              ),

                              const Divider(height: 1),

                              ListTile(
                                leading: const Icon(
                                  Icons.lock,
                                  color: Color(0xFF0B3D2E),
                                ),
                                title: const Text(
                                  'Kata Sandi',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                onTap: () {
                                  oldPassController.clear();
                                  newPassController.clear();

                                  setState(() {
                                    isBlurred = true;
                                    activeModal = 'password';
                                  });
                                },
                              ),

                              const Divider(height: 1),

                              ListTile(
                                leading: const Icon(
                                  Icons.info_outline,
                                  color: Color(0xFF0B3D2E),
                                ),
                                title: const Text(
                                  'Tentang Developer',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: const Text(
                                  'Informasi tim & refleksi proyek',
                                  style: TextStyle(fontSize: 11),
                                ),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const AboutDeveloperScreen(),
                                    ),
                                  );
                                },
                              ),

                              const Divider(height: 1),

                              ListTile(
                                leading: const Icon(
                                  Icons.delete_forever,
                                  color: Colors.red,
                                ),
                                title: const Text(
                                  'Reset Data Lokal (Cache)',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.red,
                                  ),
                                ),
                                subtitle: const Text(
                                  'Hapus data lama di HP, ambil ulang dari Supabase',
                                  style: TextStyle(fontSize: 11),
                                ),
                                onTap: _resetDataLokal,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        ElevatedButton.icon(
                          onPressed: () {
                            setState(() {
                              isBlurred = true;
                              activeModal = 'logout';
                            });
                          },
                          icon: const Icon(Icons.logout),
                          label: const Text('Keluar Akun (Logout)'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFADBD8),
                            foregroundColor: const Color(0xFFC0392B),
                            minimumSize: const Size(double.infinity, 50),
                          ),
                        ),

                        const SizedBox(height: 24),

                        const Center(
                          child: Text(
                            'Srimanganti Mobile v. 1.0\n© 2026 Hak Cipta Dilindungi',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 10, color: Colors.grey),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // MODAL / OVERLAY
          if (isBlurred)
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
              child: Container(
                color: Colors.black.withValues(alpha: 0.3),
                child: Center(
                  child: Container(
                    width: 320,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9F6EE),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: _buildModalContent(),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStat(
    String number,
    String label, {
    Color color = const Color(0xFF0B3D2E),
  }) {
    return Column(
      children: [
        Text(
          number,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 10, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    bool isObscure = false,
    bool readOnly = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          const SizedBox(height: 4),
          TextField(
            controller: controller,
            obscureText: isObscure,
            readOnly: readOnly,
            decoration: InputDecoration(
              filled: true,
              fillColor: readOnly ? Colors.grey[200] : Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xFFE6D5B8)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xFFE6D5B8)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xFF0B3D2E)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModalContent() {
    if (activeModal == 'identity') {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(
            child: Text(
              'Ubah Data Identitas',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),

          const SizedBox(height: 16),

          _buildTextField('Nama Lengkap', nameController),

          _buildTextField('Alamat Email', emailController, readOnly: true),

          _buildTextField('Nomor WhatsApp', waController),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: _isProcessing ? null : _closeModal,
                  child: const Text(
                    'Batal',
                    style: TextStyle(color: Colors.black),
                  ),
                ),
              ),

              Expanded(
                child: ElevatedButton(
                  onPressed: _isProcessing ? null : _simpanIdentitas,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0B3D2E),
                  ),
                  child: const Text('Simpan'),
                ),
              ),
            ],
          ),
        ],
      );
    }

    if (activeModal == 'password') {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(
            child: Text(
              'Ubah Kata Sandi',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),

          const SizedBox(height: 16),

          _buildTextField(
            'Kata Sandi Lama',
            oldPassController,
            isObscure: true,
          ),

          _buildTextField(
            'Kata Sandi Baru',
            newPassController,
            isObscure: true,
          ),

          const SizedBox(height: 8),

          const Text(
            'Password minimal 8 karakter dan harus mengandung huruf besar, huruf kecil, serta angka.',
            style: TextStyle(fontSize: 10, color: Colors.grey),
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: _isProcessing ? null : _closeModal,
                  child: const Text(
                    'Batal',
                    style: TextStyle(color: Colors.black),
                  ),
                ),
              ),

              Expanded(
                child: ElevatedButton(
                  onPressed: _isProcessing ? null : _simpanPassword,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0B3D2E),
                  ),
                  child: const Text('Simpan'),
                ),
              ),
            ],
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Keluar Akun?',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 12),

        const Text(
          'Apakah Anda yakin ingin keluar dari aplikasi Srimanganti?',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),

        const SizedBox(height: 20),

        Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed: _isProcessing ? null : _closeModal,
                child: const Text(
                  'Batal',
                  style: TextStyle(color: Colors.black),
                ),
              ),
            ),

            Expanded(
              child: ElevatedButton(
                onPressed: _isProcessing ? null : _logout,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFC0392B),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Ya, Keluar'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
