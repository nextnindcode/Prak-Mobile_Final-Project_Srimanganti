import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBHelper {
  static final DBHelper _instance = DBHelper._internal();

  factory DBHelper() => _instance;

  DBHelper._internal();

  static Database? _database;

  // ==========================================
  // INISIALISASI DATABASE
  // ==========================================

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDB('srimanganti.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 7,
      onCreate: _createDB,
      onUpgrade: (db, oldVersion, newVersion) async {
        // Tidak menghapus tabel lama agar data pengguna tetap aman.
        await _createDB(db, newVersion);
      },
    );
  }

  // ==========================================
  // PEMBUATAN TABEL
  // ==========================================

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sesi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        email TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS pagelaran_cache (
        id TEXT PRIMARY KEY,
        judul TEXT,
        hari TEXT,
        gambar_url TEXT,
        harga_wni INTEGER,
        harga_wna INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        email TEXT UNIQUE,
        password TEXT,
        nama_lengkap TEXT,
        no_whatsapp TEXT,
        kewarganegaraan TEXT
      )
    ''');

    // TABEL WISHLIST
    await db.execute('''
      CREATE TABLE IF NOT EXISTS wishlist (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_email TEXT NOT NULL,
        judul_pagelaran TEXT NOT NULL,
        hari_pagelaran TEXT NOT NULL,
        image_asset TEXT NOT NULL,
        deskripsi TEXT,
        created_at TEXT NOT NULL,
        UNIQUE(user_email, judul_pagelaran)
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_wishlist_user_email
      ON wishlist(user_email)
    ''');
  }

  // ==========================================
  // FUNGSI SESI
  // ==========================================

  Future<void> simpanSesi(String email) async {
    final db = await database;

    await db.delete('sesi');

    await db.insert('sesi', {'email': email.trim().toLowerCase()});
  }

  Future<String?> getSesi() async {
    final db = await database;

    final result = await db.query('sesi', limit: 1);

    if (result.isNotEmpty) {
      return result.first['email'] as String;
    }

    return null;
  }

  Future<void> hapusSesi() async {
    final db = await database;
    await db.delete('sesi');
  }

  // ==========================================
  // FUNGSI USER
  // ==========================================

  Future<Map<String, dynamic>?> getUserByEmail(String email) async {
    final db = await database;

    final result = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
    );

    if (result.isNotEmpty) {
      return result.first;
    }

    return null;
  }

  // ==========================================
  // FUNGSI CACHE PAGELARAN
  // ==========================================

  Future<void> simpanCachePagelaran(List<Map<String, dynamic>> data) async {
    final db = await database;
    final batch = db.batch();

    batch.delete('pagelaran_cache');

    for (var item in data) {
      batch.insert('pagelaran_cache', {
        'id': item['id'],
        'judul': item['judul'],
        'hari': item['hari'],
        'gambar_url': item['gambar_url'],
        'harga_wni': item['harga_wni'],
        'harga_wna': item['harga_wna'],
      });
    }

    await batch.commit(noResult: true);
  }

  Future<List<Map<String, dynamic>>> getCachePagelaran() async {
    final db = await database;
    return await db.query('pagelaran_cache');
  }

  // ==========================================
  // FUNGSI WISHLIST
  // ==========================================

  // Mengambil semua Wishlist berdasarkan email pengguna.
  Future<List<Map<String, dynamic>>> getWishlist(String userEmail) async {
    final db = await database;
    final email = userEmail.trim().toLowerCase();

    if (email.isEmpty) {
      throw Exception('Email pengguna tidak boleh kosong.');
    }

    return await db.query(
      'wishlist',
      where: 'user_email = ?',
      whereArgs: [email],
      orderBy: 'created_at DESC',
    );
  }

  // Memeriksa apakah pagelaran sudah disimpan.
  Future<bool> isInWishlist({
    required String userEmail,
    required String judulPagelaran,
  }) async {
    final db = await database;

    final email = userEmail.trim().toLowerCase();
    final judul = judulPagelaran.trim();

    if (email.isEmpty || judul.isEmpty) {
      return false;
    }

    final result = await db.query(
      'wishlist',
      columns: ['id'],
      where: 'user_email = ? AND judul_pagelaran = ?',
      whereArgs: [email, judul],
      limit: 1,
    );

    return result.isNotEmpty;
  }

  // Menambahkan pagelaran ke Wishlist.
  Future<void> addWishlist({
    required String userEmail,
    required String judulPagelaran,
    required String hariPagelaran,
    required String imageAsset,
    String? deskripsi,
  }) async {
    final db = await database;

    final email = userEmail.trim().toLowerCase();
    final judul = judulPagelaran.trim();
    final hari = hariPagelaran.trim();
    final gambar = imageAsset.trim();

    if (email.isEmpty) {
      throw Exception('Sesi pengguna tidak ditemukan.');
    }

    if (judul.isEmpty || hari.isEmpty || gambar.isEmpty) {
      throw Exception('Informasi pagelaran belum lengkap.');
    }

    final sudahAda = await isInWishlist(
      userEmail: email,
      judulPagelaran: judul,
    );

    if (sudahAda) {
      throw Exception('Pagelaran sudah ada di Wishlist.');
    }

    await db.insert('wishlist', {
      'user_email': email,
      'judul_pagelaran': judul,
      'hari_pagelaran': hari,
      'image_asset': gambar,
      'deskripsi': deskripsi?.trim(),
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // Menghapus Wishlist berdasarkan ID dan email.
  Future<int> removeWishlist({
    required int wishlistId,
    required String userEmail,
  }) async {
    final db = await database;
    final email = userEmail.trim().toLowerCase();

    return await db.delete(
      'wishlist',
      where: 'id = ? AND user_email = ?',
      whereArgs: [wishlistId, email],
    );
  }

  // Menghapus Wishlist berdasarkan judul dan email.
  Future<int> removeWishlistByTitle({
    required String userEmail,
    required String judulPagelaran,
  }) async {
    final db = await database;

    final email = userEmail.trim().toLowerCase();
    final judul = judulPagelaran.trim();

    return await db.delete(
      'wishlist',
      where: 'user_email = ? AND judul_pagelaran = ?',
      whereArgs: [email, judul],
    );
  }
}
