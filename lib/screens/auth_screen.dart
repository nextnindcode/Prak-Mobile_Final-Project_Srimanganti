import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'main_navigation_screen.dart';
import '../services/db_helper.dart';
import '../services/supabase_service.dart';

class AuthScreen extends StatefulWidget {
  final bool paksaBiometrik;

  const AuthScreen({super.key, this.paksaBiometrik = false});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool isLogin = true;
  bool isPasswordVisible = false;
  bool isLoading = false;
  bool _isBiometricEnabled = false;

  // Controller Login
  final TextEditingController loginEmailController = TextEditingController();
  final TextEditingController loginPasswordController = TextEditingController();

  // Controller Register
  final TextEditingController regNamaController = TextEditingController();
  final TextEditingController regEmailController = TextEditingController();
  final TextEditingController regWaController = TextEditingController();
  final TextEditingController regPasswordController = TextEditingController();
  final TextEditingController regKonfirmasiController = TextEditingController();

  final LocalAuthentication auth = LocalAuthentication();

  @override
  void initState() {
    super.initState();
    _checkBiometricStatus();
  }

  @override
  void dispose() {
    loginEmailController.dispose();
    loginPasswordController.dispose();
    regNamaController.dispose();
    regEmailController.dispose();
    regWaController.dispose();
    regPasswordController.dispose();
    regKonfirmasiController.dispose();
    super.dispose();
  }

  // =========================================================
  // VALIDASI PASSWORD
  // =========================================================

  bool _isPasswordStrong(String password) {
    final hasMinLength = password.length >= 8;
    final hasUppercase = RegExp(r'[A-Z]').hasMatch(password);
    final hasLowercase = RegExp(r'[a-z]').hasMatch(password);
    final hasNumber = RegExp(r'[0-9]').hasMatch(password);

    return hasMinLength && hasUppercase && hasLowercase && hasNumber;
  }

  void _showMessage(String message, {Color backgroundColor = Colors.red}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: backgroundColor,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  // =========================================================
  // STATUS BIOMETRIK
  // =========================================================

  Future<void> _checkBiometricStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isEnabled = prefs.getBool('biometric_enabled') ?? false;

      if (!mounted) return;

      setState(() {
        _isBiometricEnabled = isEnabled;
      });

      if (widget.paksaBiometrik && isEnabled) {
        await _loginBiometric();
      }
    } catch (e) {
      debugPrint('Gagal memeriksa status biometrik: $e');
    }
  }

  // =========================================================
  // PROSES LOGIN
  // =========================================================

  Future<void> _prosesLogin() async {
    final email = loginEmailController.text.trim().toLowerCase();
    final password = loginPasswordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showMessage('Email dan Password tidak boleh kosong!');
      return;
    }

    if (!RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
        .hasMatch(email)) {
      _showMessage('Format email tidak valid!');
      return;
    }

    if (isLoading) return;

    setState(() {
      isLoading = true;
    });

    try {
      // Verifikasi akun melalui Supabase
      final isUserValid = await SupabaseService().cekLoginOnline(
        email,
        password,
      );

      if (!isUserValid) {
        _showMessage('Email atau Password salah!');
        return;
      }

      // Mengambil informasi profil dari Supabase
      final userProfile = await SupabaseService().getUserProfile(email);

      final namaAsli = userProfile?['nama_lengkap'] ?? 'User';
      final waAsli = userProfile?['no_whatsapp'] ?? '-';
      final kewarganegaraanAsli = userProfile?['kewarganegaraan'] ?? 'WNI';

      // Menyimpan sesi login
      await DBHelper().simpanSesi(email);

      // Menyimpan informasi profil ke SQLite.
      // Password sengaja tidak disimpan secara lokal.
      final db = await DBHelper().database;

      await db.delete('users', where: 'email = ?', whereArgs: [email]);

      await db.insert('users', {
        'email': email,
        'password': null,
        'nama_lengkap': namaAsli,
        'no_whatsapp': waAsli,
        'kewarganegaraan': kewarganegaraanAsli,
      });

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
      );
    } catch (e) {
      _showMessage(
        'Gagal Login: ${e.toString().replaceAll("Exception: ", "")}',
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // =========================================================
  // LOGIN BIOMETRIK
  // =========================================================

  Future<void> _loginBiometric() async {
    try {
      final canAuthenticateWithBiometrics = await auth.canCheckBiometrics;

      final canAuthenticate =
          canAuthenticateWithBiometrics || await auth.isDeviceSupported();

      if (!canAuthenticate) {
        _showMessage('Perangkat ini tidak mendukung fitur biometrik.');
        return;
      }

      final didAuthenticate = await auth.authenticate(
        localizedReason:
            'Pindai sidik jari atau wajah Anda untuk masuk ke Srimanganti',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );

      if (!didAuthenticate) return;

      // Mengambil sesi yang sebelumnya disimpan
      final email = await DBHelper().getSesi();

      if (email != null && email.isNotEmpty) {
        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
        );
      } else {
        _showMessage(
          'Sesi tidak ditemukan. Silakan login manual terlebih dahulu.',
          backgroundColor: Colors.orange,
        );
      }
    } catch (e) {
      _showMessage('Gagal autentikasi: $e');
    }
  }

  // =========================================================
  // PROSES REGISTRASI
  // =========================================================

  Future<void> _prosesRegister() async {
    final nama = regNamaController.text.trim();
    final email = regEmailController.text.trim().toLowerCase();
    final noWa = regWaController.text.trim();

    // Password tidak disimpan ke SQLite.
    // Trim digunakan agar konsisten dengan cekLoginOnline
    // yang saat ini juga menggunakan password.trim().
    final password = regPasswordController.text.trim();
    final konfirmasi = regKonfirmasiController.text.trim();

    // Validasi input kosong
    if (nama.isEmpty ||
        email.isEmpty ||
        noWa.isEmpty ||
        password.isEmpty ||
        konfirmasi.isEmpty) {
      _showMessage('Semua kolom wajib diisi!');
      return;
    }

    // Validasi format email
    if (!RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
        .hasMatch(email)) {
      _showMessage('Format email tidak valid!');
      return;
    }

    // Validasi kesesuaian password
    if (password != konfirmasi) {
      _showMessage('Konfirmasi password tidak cocok!');
      return;
    }

    // Validasi kekuatan password
    if (!_isPasswordStrong(password)) {
      _showMessage(
        'Password minimal 8 karakter dan harus mengandung huruf besar, huruf kecil, serta angka.',
      );
      return;
    }

    if (isLoading) return;

    setState(() {
      isLoading = true;
    });

    try {
      // Memeriksa apakah email sudah terdaftar
      final isAlreadyRegistered = await SupabaseService().isEmailRegistered(
        email,
      );

      if (isAlreadyRegistered) {
        _showMessage(
          'Email ini sudah terdaftar! Silakan gunakan email lain atau langsung Login.',
        );
        return;
      }

      // Membuat akun di Supabase
      await SupabaseService().createUser(
        email: email,
        nama: nama,
        noWa: noWa,
        kewarganegaraan: 'WNI',
        password: password,
      );

      // Menyimpan informasi profil lokal tanpa password.
      // Autentikasi tetap dilakukan melalui Supabase.
      final db = await DBHelper().database;

      await db.delete('users', where: 'email = ?', whereArgs: [email]);

      await db.insert('users', {
        'email': email,
        'password': null,
        'nama_lengkap': nama,
        'no_whatsapp': noWa,
        'kewarganegaraan': 'WNI',
      });

      if (!mounted) return;

      _showMessage(
        'Registrasi Berhasil! Silakan Login.',
        backgroundColor: Colors.green,
      );

      // Email otomatis dimasukkan ke form login
      loginEmailController.text = email;

      // Membersihkan password setelah registrasi
      regPasswordController.clear();
      regKonfirmasiController.clear();

      setState(() {
        isLogin = true;
        isPasswordVisible = false;
      });
    } catch (e) {
      _showMessage(
        'Gagal daftar: ${e.toString().replaceAll("Exception: ", "")}',
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // =========================================================
  // TAMPILAN UTAMA
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 40),

              const Text(
                'SRIMANGANTI',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.0,
                  color: Color(0xFF1A3C2F),
                  fontFamily: 'Georgia',
                ),
              ),

              const SizedBox(height: 40),

              // Tab Login dan Register
              Container(
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0E0E0),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: isLoading
                            ? null
                            : () {
                                setState(() {
                                  isLogin = true;
                                  isPasswordVisible = false;
                                });
                              },
                        child: Container(
                          margin: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: isLogin
                                ? const Color(0xFF1A3C2F)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(25),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Login',
                            style: TextStyle(
                              color: isLogin ? Colors.white : Colors.black54,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),

                    Expanded(
                      child: GestureDetector(
                        onTap: isLoading
                            ? null
                            : () {
                                setState(() {
                                  isLogin = false;
                                  isPasswordVisible = false;
                                });
                              },
                        child: Container(
                          margin: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: !isLogin
                                ? const Color(0xFF1A3C2F)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(25),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Register',
                            style: TextStyle(
                              color: !isLogin ? Colors.white : Colors.black54,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 40),

              if (isLogin) _buildLoginForm() else _buildRegisterForm(),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // FORM LOGIN
  // =========================================================

  Widget _buildLoginForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Email'),

        _buildTextField(
          controller: loginEmailController,
          hint: '',
          keyboardType: TextInputType.emailAddress,
        ),

        const SizedBox(height: 16),

        _buildLabel('Password'),

        _buildTextField(
          controller: loginPasswordController,
          hint: '',
          isPassword: true,
        ),

        const SizedBox(height: 40),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_isBiometricEnabled) ...[
              GestureDetector(
                onTap: isLoading ? null : _loginBiometric,
                child: Container(
                  height: 55,
                  width: 55,
                  decoration: const BoxDecoration(
                    color: Color(0xFF1A3C2F),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.fingerprint,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
              ),

              const SizedBox(width: 16),
            ],

            Expanded(
              child: ElevatedButton(
                onPressed: isLoading ? null : _prosesLogin,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1A3C2F),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 55),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text('Login', style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // =========================================================
  // FORM REGISTER
  // =========================================================

  Widget _buildRegisterForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Nama Lengkap'),

        _buildTextField(controller: regNamaController, hint: ''),

        const SizedBox(height: 16),

        _buildLabel('Email'),

        _buildTextField(
          controller: regEmailController,
          hint: '',
          keyboardType: TextInputType.emailAddress,
        ),

        const SizedBox(height: 16),

        _buildLabel('Nomor WhatsApp'),

        _buildTextField(
          controller: regWaController,
          hint: '',
          keyboardType: TextInputType.phone,
        ),

        const SizedBox(height: 16),

        _buildLabel('Password'),

        _buildTextField(
          controller: regPasswordController,
          hint: '',
          isPassword: true,
        ),

        const SizedBox(height: 8),

        const Padding(
          padding: EdgeInsets.only(left: 4),
          child: Text(
            'Password minimal 8 karakter, mengandung huruf besar, huruf kecil, dan angka.',
            style: TextStyle(fontSize: 11, color: Colors.black54),
          ),
        ),

        const SizedBox(height: 16),

        _buildLabel('Konfirmasi Password'),

        _buildTextField(
          controller: regKonfirmasiController,
          hint: '',
          isPassword: true,
        ),

        const SizedBox(height: 30),

        Center(
          child: ElevatedButton(
            onPressed: isLoading ? null : _prosesRegister,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1A3C2F),
              foregroundColor: Colors.white,
              minimumSize: const Size(200, 55),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
            child: isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Text('Register', style: TextStyle(fontSize: 16)),
          ),
        ),
      ],
    );
  }

  // =========================================================
  // KOMPONEN LABEL
  // =========================================================

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 4.0),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Color(0xFF1A3C2F),
        ),
      ),
    );
  }

  // =========================================================
  // KOMPONEN TEXT FIELD
  // =========================================================

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    bool isPassword = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: isPassword && !isPasswordVisible,
      keyboardType: keyboardType,
      autocorrect: !isPassword,
      enableSuggestions: !isPassword,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: const Color(0xFFF7F5F0),

        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 16,
        ),

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: Colors.black87, width: 1.0),
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: Colors.black87, width: 1.0),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: Color(0xFF1A3C2F), width: 2.0),
        ),

        suffixIcon: isPassword
            ? IconButton(
                icon: Icon(
                  isPasswordVisible ? Icons.visibility : Icons.visibility_off,
                  color: Colors.black54,
                ),
                onPressed: () {
                  setState(() {
                    isPasswordVisible = !isPasswordVisible;
                  });
                },
              )
            : null,
      ),
    );
  }
}
