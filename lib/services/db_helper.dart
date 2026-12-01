import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBHelper {
  static final DBHelper _instance = DBHelper._internal();

  factory DBHelper() => _instance;

  DBHelper._internal();

  static Database? _database;

  // Mengakses database
  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDB('srimanganti.db');
    return _database!;
  }

  // Inisialisasi database
  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 6,

      // Membuat database ketika pertama kali digunakan
      onCreate: _createDB,

      // Migrasi database ketika versi diperbarui
      onUpgrade: (db, oldVersion, newVersion) async {
        // Jangan menghapus tabel yang sudah memiliki data.
        // Pastikan tabel yang dibutuhkan tersedia.
        await _createDB(db, newVersion);
      },
    );
  }

  // Membuat tabel database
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
  }

  // ==========================================
  // FUNGSI SESI
  // ==========================================

  // Menyimpan sesi login
  Future<void> simpanSesi(String email) async {
    final db = await database;

    await db.delete('sesi');

    await db.insert('sesi', {'email': email});
  }

  // Mengambil sesi login
  Future<String?> getSesi() async {
    final db = await database;

    final result = await db.query('sesi', limit: 1);

    if (result.isNotEmpty) {
      return result.first['email'] as String;
    }

    return null;
  }

  // Menghapus sesi login
  Future<void> hapusSesi() async {
    final db = await database;

    await db.delete('sesi');
  }

  // ==========================================
  // FUNGSI USER
  // ==========================================

  // Mengambil data pengguna berdasarkan email
  Future<Map<String, dynamic>?> getUserByEmail(String email) async {
    final db = await database;

    final result = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
    );

    if (result.isNotEmpty) {
      return result.first;
    }

    return null;
  }

  // ==========================================
  // FUNGSI CACHE PAGELARAN
  // ==========================================

  // Menyimpan cache pagelaran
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

  // Mengambil cache pagelaran
  Future<List<Map<String, dynamic>>> getCachePagelaran() async {
    final db = await database;

    return await db.query('pagelaran_cache');
  }
}
