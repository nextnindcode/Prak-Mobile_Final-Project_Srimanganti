import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBHelper {
  static final DBHelper _instance = DBHelper._internal();

  factory DBHelper() => _instance;

  DBHelper._internal();

  static Database? _database;

  // =========================================================
  // INISIALISASI DATABASE
  // =========================================================

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDB('srimanganti.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return openDatabase(
      path,
      version: 8,
      onCreate: (db, version) async {
        await _createDB(db);
        await _seedAchievementCatalog(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // Migrasi bersifat non-destruktif.
        // Tabel dan data versi sebelumnya tetap dipertahankan.
        if (oldVersion < 8) {
          await _createNewFeatureTables(db);
          await _seedAchievementCatalog(db);
        }
      },
    );
  }

  // =========================================================
  // PEMBUATAN DATABASE
  // =========================================================

  Future<void> _createDB(Database db) async {
    await _createLegacyTables(db);
    await _createNewFeatureTables(db);
  }

  // Tabel dari database versi sebelumnya.
  Future<void> _createLegacyTables(Database db) async {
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

  // Tabel tambahan database versi 8.
  Future<void> _createNewFeatureTables(Database db) async {
    // Katalog stempel budaya.
    await db.execute('''
      CREATE TABLE IF NOT EXISTS stamp_catalog (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        stamp_code TEXT NOT NULL UNIQUE,
        stamp_name TEXT NOT NULL,
        description TEXT,
        image_asset TEXT NOT NULL DEFAULT ''
      )
    ''');

    // Koleksi stempel milik pengguna.
    await db.execute('''
      CREATE TABLE IF NOT EXISTS user_stamps (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_email TEXT NOT NULL,
        ticket_id TEXT NOT NULL,
        stamp_id INTEGER NOT NULL,
        earned_at TEXT NOT NULL,
        FOREIGN KEY (stamp_id)
          REFERENCES stamp_catalog(id),
        UNIQUE(user_email, ticket_id),
        UNIQUE(user_email, stamp_id)
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_user_stamps_email
      ON user_stamps(user_email)
    ''');

    // Katalog achievement.
    await db.execute('''
      CREATE TABLE IF NOT EXISTS achievement_catalog (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        achievement_code TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        description TEXT NOT NULL,
        category TEXT NOT NULL,
        target_value INTEGER NOT NULL DEFAULT 1,
        image_asset TEXT NOT NULL DEFAULT ''
      )
    ''');

    // Achievement yang sudah diperoleh pengguna.
    await db.execute('''
      CREATE TABLE IF NOT EXISTS user_achievements (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_email TEXT NOT NULL,
        achievement_id INTEGER NOT NULL,
        earned_at TEXT NOT NULL,
        FOREIGN KEY (achievement_id)
          REFERENCES achievement_catalog(id),
        UNIQUE(user_email, achievement_id)
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_user_achievements_email
      ON user_achievements(user_email)
    ''');

    // Skor minigame per pengguna dan level.
    await db.execute('''
      CREATE TABLE IF NOT EXISTS game_scores (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_email TEXT NOT NULL,
        level INTEGER NOT NULL,
        latest_score INTEGER NOT NULL DEFAULT 0,
        best_score INTEGER NOT NULL DEFAULT 0,
        completed INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL,
        UNIQUE(user_email, level)
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_game_scores_email
      ON game_scores(user_email)
    ''');
  }

  // =========================================================
  // SEED DATA ACHIEVEMENT
  // =========================================================

  Future<void> _seedAchievementCatalog(DatabaseExecutor db) async {
    final achievements = [
      {
        'achievement_code': 'first_visit',
        'name': 'Langkah Pertama',
        'description': 'Selesaikan satu kunjungan pagelaran.',
        'category': 'visit',
        'target_value': 1,
        'image_asset': '',
      },
      {
        'achievement_code': 'visit_explorer',
        'name': 'Penjelajah Budaya',
        'description': 'Selesaikan tiga kunjungan pagelaran.',
        'category': 'visit',
        'target_value': 3,
        'image_asset': '',
      },
      {
        'achievement_code': 'culture_collector',
        'name': 'Kolektor Budaya',
        'description': 'Selesaikan lima kunjungan pagelaran.',
        'category': 'visit',
        'target_value': 5,
        'image_asset': '',
      },
      {
        'achievement_code': 'keraton_lover',
        'name': 'Pecinta Keraton',
        'description': 'Selesaikan sepuluh kunjungan pagelaran.',
        'category': 'visit',
        'target_value': 10,
        'image_asset': '',
      },
      {
        'achievement_code': 'game_level_1',
        'name': 'Game Beginner',
        'description': 'Selesaikan minigame level 1.',
        'category': 'game',
        'target_value': 1,
        'image_asset': '',
      },
      {
        'achievement_code': 'game_level_2',
        'name': 'Game Explorer',
        'description': 'Selesaikan minigame level 2.',
        'category': 'game',
        'target_value': 2,
        'image_asset': '',
      },
      {
        'achievement_code': 'game_level_3',
        'name': 'Game Master',
        'description': 'Selesaikan seluruh level minigame.',
        'category': 'game',
        'target_value': 3,
        'image_asset': '',
      },
      {
        'achievement_code': 'stamp_collector',
        'name': 'Kolektor Stempel',
        'description': 'Kumpulkan tiga stempel budaya yang berbeda.',
        'category': 'stamp',
        'target_value': 3,
        'image_asset': '',
      },
    ];

    for (final achievement in achievements) {
      await db.insert(
        'achievement_catalog',
        achievement,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  // =========================================================
  // FUNGSI SESI
  // =========================================================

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

  // =========================================================
  // FUNGSI USER
  // =========================================================

  Future<Map<String, dynamic>?> getUserByEmail(String email) async {
    final db = await database;

    final result = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
    );

    return result.isNotEmpty ? result.first : null;
  }

  // =========================================================
  // CACHE PAGELARAN
  // =========================================================

  Future<void> simpanCachePagelaran(List<Map<String, dynamic>> data) async {
    final db = await database;
    final batch = db.batch();

    batch.delete('pagelaran_cache');

    for (final item in data) {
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
    return db.query('pagelaran_cache');
  }

  // =========================================================
  // WISHLIST
  // =========================================================

  Future<List<Map<String, dynamic>>> getWishlist(String userEmail) async {
    final db = await database;
    final email = userEmail.trim().toLowerCase();

    if (email.isEmpty) {
      throw Exception('Email pengguna tidak boleh kosong.');
    }

    return db.query(
      'wishlist',
      where: 'user_email = ?',
      whereArgs: [email],
      orderBy: 'created_at DESC',
    );
  }

  Future<bool> isInWishlist({
    required String userEmail,
    required String judulPagelaran,
  }) async {
    final db = await database;
    final email = userEmail.trim().toLowerCase();
    final judul = judulPagelaran.trim();

    if (email.isEmpty || judul.isEmpty) return false;

    final result = await db.query(
      'wishlist',
      columns: ['id'],
      where: 'user_email = ? AND judul_pagelaran = ?',
      whereArgs: [email, judul],
      limit: 1,
    );

    return result.isNotEmpty;
  }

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

    await db.insert('wishlist', {
      'user_email': email,
      'judul_pagelaran': judul,
      'hari_pagelaran': hari,
      'image_asset': gambar,
      'deskripsi': deskripsi?.trim(),
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<int> removeWishlist({
    required int wishlistId,
    required String userEmail,
  }) async {
    final db = await database;
    final email = userEmail.trim().toLowerCase();

    return db.delete(
      'wishlist',
      where: 'id = ? AND user_email = ?',
      whereArgs: [wishlistId, email],
    );
  }

  Future<int> removeWishlistByTitle({
    required String userEmail,
    required String judulPagelaran,
  }) async {
    final db = await database;

    return db.delete(
      'wishlist',
      where: 'user_email = ? AND judul_pagelaran = ?',
      whereArgs: [userEmail.trim().toLowerCase(), judulPagelaran.trim()],
    );
  }

  // =========================================================
  // PASPOR BUDAYA - STAMP CATALOG
  // =========================================================

  Future<int> getOrCreateStamp({
    required String stampCode,
    required String stampName,
    String? description,
    String imageAsset = '',
  }) async {
    final db = await database;

    final code = stampCode.trim();

    if (code.isEmpty || stampName.trim().isEmpty) {
      throw Exception('Identitas stempel tidak lengkap.');
    }

    await db.insert('stamp_catalog', {
      'stamp_code': code,
      'stamp_name': stampName.trim(),
      'description': description?.trim(),
      'image_asset': imageAsset,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);

    final result = await db.query(
      'stamp_catalog',
      columns: ['id'],
      where: 'stamp_code = ?',
      whereArgs: [code],
      limit: 1,
    );

    if (result.isEmpty) {
      throw Exception('Gagal mengambil data katalog stempel.');
    }

    return result.first['id'] as int;
  }

  Future<List<Map<String, dynamic>>> getStampCatalog() async {
    final db = await database;

    return db.query('stamp_catalog', orderBy: 'stamp_name COLLATE NOCASE ASC');
  }

  Future<List<Map<String, dynamic>>> getUserStamps(String userEmail) async {
    final db = await database;
    final email = userEmail.trim().toLowerCase();

    if (email.isEmpty) return [];

    return db.rawQuery(
      '''
      SELECT
        user_stamps.id,
        user_stamps.user_email,
        user_stamps.ticket_id,
        user_stamps.stamp_id,
        user_stamps.earned_at,
        stamp_catalog.stamp_code,
        stamp_catalog.stamp_name,
        stamp_catalog.description,
        stamp_catalog.image_asset
      FROM user_stamps
      INNER JOIN stamp_catalog
        ON user_stamps.stamp_id = stamp_catalog.id
      WHERE user_stamps.user_email = ?
      ORDER BY user_stamps.earned_at DESC
    ''',
      [email],
    );
  }

  Future<int> awardStamp({
    required String userEmail,
    required String ticketId,
    required int stampId,
  }) async {
    final db = await database;
    final email = userEmail.trim().toLowerCase();
    final ticket = ticketId.trim();

    if (email.isEmpty || ticket.isEmpty) {
      throw Exception('Data pengguna atau tiket tidak valid.');
    }

    return db.insert('user_stamps', {
      'user_email': email,
      'ticket_id': ticket,
      'stamp_id': stampId,
      'earned_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  // =========================================================
  // ACHIEVEMENT
  // =========================================================

  Future<List<Map<String, dynamic>>> getAchievementCatalog() async {
    final db = await database;

    return db.query('achievement_catalog', orderBy: 'id ASC');
  }

  Future<List<Map<String, dynamic>>> getUserAchievements(
    String userEmail,
  ) async {
    final db = await database;
    final email = userEmail.trim().toLowerCase();

    if (email.isEmpty) return [];

    return db.rawQuery(
      '''
      SELECT
        user_achievements.id,
        user_achievements.user_email,
        user_achievements.achievement_id,
        user_achievements.earned_at,
        achievement_catalog.achievement_code,
        achievement_catalog.name,
        achievement_catalog.description,
        achievement_catalog.category,
        achievement_catalog.target_value,
        achievement_catalog.image_asset
      FROM user_achievements
      INNER JOIN achievement_catalog
        ON user_achievements.achievement_id =
           achievement_catalog.id
      WHERE user_achievements.user_email = ?
      ORDER BY user_achievements.earned_at DESC
    ''',
      [email],
    );
  }

  Future<int> unlockAchievement({
    required String userEmail,
    required String achievementCode,
  }) async {
    final db = await database;
    final email = userEmail.trim().toLowerCase();

    if (email.isEmpty || achievementCode.trim().isEmpty) {
      throw Exception('Data achievement tidak valid.');
    }

    final catalog = await db.query(
      'achievement_catalog',
      columns: ['id'],
      where: 'achievement_code = ?',
      whereArgs: [achievementCode.trim()],
      limit: 1,
    );

    if (catalog.isEmpty) {
      throw Exception('Achievement tidak ditemukan.');
    }

    return db.insert('user_achievements', {
      'user_email': email,
      'achievement_id': catalog.first['id'],
      'earned_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  // =========================================================
  // MINIGAME - SKOR TERAKHIR DAN TERTINGGI
  // =========================================================

  Future<void> saveGameScore({
    required String userEmail,
    required int level,
    required int score,
  }) async {
    final db = await database;
    final email = userEmail.trim().toLowerCase();

    if (email.isEmpty) {
      throw Exception('Sesi pengguna tidak ditemukan.');
    }

    if (level < 1 || level > 3 || score < 0) {
      throw Exception('Level atau skor tidak valid.');
    }

    final now = DateTime.now().toIso8601String();

    await db.insert('game_scores', {
      'user_email': email,
      'level': level,
      'latest_score': score,
      'best_score': score,
      'completed': 1,
      'updated_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);

    await db.rawUpdate(
      '''
      UPDATE game_scores
      SET
        latest_score = ?,
        best_score = CASE
          WHEN ? > best_score THEN ?
          ELSE best_score
        END,
        completed = 1,
        updated_at = ?
      WHERE user_email = ? AND level = ?
    ''',
      [score, score, score, now, email, level],
    );
  }

  Future<List<Map<String, dynamic>>> getGameScores(String userEmail) async {
    final db = await database;
    final email = userEmail.trim().toLowerCase();

    if (email.isEmpty) return [];

    return db.query(
      'game_scores',
      where: 'user_email = ?',
      whereArgs: [email],
      orderBy: 'level ASC',
    );
  }

  Future<Map<String, dynamic>?> getGameScore({
    required String userEmail,
    required int level,
  }) async {
    final db = await database;
    final email = userEmail.trim().toLowerCase();

    final result = await db.query(
      'game_scores',
      where: 'user_email = ? AND level = ?',
      whereArgs: [email, level],
      limit: 1,
    );

    return result.isNotEmpty ? result.first : null;
  }
}
