import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

class HashHelper {
  static const int _iterations = 120000;
  static const int _keyLength = 32;
  static const String _algorithm = 'pbkdf2_sha256';

  /// Membuat hash password baru menggunakan PBKDF2-HMAC-SHA256.
  static String hashPassword(String password) {
    final salt = _generateSalt();
    final derivedKey = _pbkdf2(
      password: password,
      salt: salt,
      iterations: _iterations,
      keyLength: _keyLength,
    );

    return [
      _algorithm,
      _iterations.toString(),
      base64Encode(salt),
      base64Encode(derivedKey),
    ].join(r'$');
  }

  /// Memverifikasi password untuk hash PBKDF2 maupun SHA-256 lama.
  static bool verifyPassword(String password, String storedHash) {
    try {
      if (storedHash.startsWith(
        '$_algorithm'
        r'$',
      )) {
        final parts = storedHash.split(r'$');

        if (parts.length != 4) return false;

        final iterations = int.parse(parts[1]);
        if (iterations <= 0 || iterations > 1000000) return false;

        final salt = base64Decode(parts[2]);
        final expectedHash = base64Decode(parts[3]);

        final actualHash = _pbkdf2(
          password: password,
          salt: salt,
          iterations: iterations,
          keyLength: expectedHash.length,
        );

        return _constantTimeEquals(actualHash, expectedHash);
      }

      // Kompatibilitas dengan akun lama yang masih memakai SHA-256.
      final legacyHash = sha256.convert(utf8.encode(password)).toString();

      return _constantTimeEquals(
        utf8.encode(legacyHash),
        utf8.encode(storedHash),
      );
    } catch (_) {
      return false;
    }
  }

  /// Mengecek apakah hash masih menggunakan SHA-256 versi lama.
  static bool isLegacyHash(String storedHash) {
    return !storedHash.startsWith(
      '$_algorithm'
      r'$',
    );
  }

  static List<int> _generateSalt() {
    final random = Random.secure();

    return List<int>.generate(16, (_) => random.nextInt(256));
  }

  static List<int> _pbkdf2({
    required String password,
    required List<int> salt,
    required int iterations,
    required int keyLength,
  }) {
    final hmac = Hmac(sha256, utf8.encode(password));
    final blockCount = (keyLength / 32).ceil();
    final derivedKey = <int>[];

    for (var block = 1; block <= blockCount; block++) {
      final blockIndex = [
        (block >> 24) & 0xff,
        (block >> 16) & 0xff,
        (block >> 8) & 0xff,
        block & 0xff,
      ];

      var u = hmac.convert([...salt, ...blockIndex]).bytes;
      var result = List<int>.from(u);

      for (var i = 1; i < iterations; i++) {
        u = hmac.convert(u).bytes;

        for (var j = 0; j < result.length; j++) {
          result[j] ^= u[j];
        }
      }

      derivedKey.addAll(result);
    }

    return derivedKey.sublist(0, keyLength);
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;

    var difference = 0;

    for (var i = 0; i < a.length; i++) {
      difference |= a[i] ^ b[i];
    }

    return difference == 0;
  }
}
