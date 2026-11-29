import 'package:path/path.dart' as p;
import 'package:resepku/models/favorite.dart';
import 'package:sqflite/sqflite.dart';

/// Kontrak penyimpanan favorit.
abstract interface class FavoriteStore {
  Future<List<Favorite>> getAll();

  Future<void> insert(Favorite favorite);

  Future<void> updateNote(int id, String note);

  Future<void> delete(int id);

  Future<void> deleteAll();

  Future<void> incrementCooked(int id);
}

/// Implementasi FavoriteStore menggunakan SQLite.
class FavoriteDatabase implements FavoriteStore {
  FavoriteDatabase({DatabaseFactory? factory, this.path})
    : _factory = factory ?? databaseFactorySqflitePlugin;

  static const _table = 'favorites';

  /// Versi 1: id, name, data, saved_at.
  /// Versi 2: menambahkan note.
  /// Versi 3: menambahkan cooked_count.
  static const _version = 3;

  final DatabaseFactory _factory;
  final String? path;

  Database? _db;

  /// Membuka database ketika pertama kali dibutuhkan.
  Future<Database> get _database async => _db ??= await _open();

  Future<Database> _open() async {
    final dbPath =
        path ?? p.join(await _factory.getDatabasesPath(), 'resepku.db');

    return _factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: _version,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  /// Membuat tabel ketika database pertama kali dibuat.
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $_table (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        data TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        saved_at INTEGER NOT NULL,
        cooked_count INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  /// Migrasi struktur database dari versi lama ke versi baru.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        "ALTER TABLE $_table "
        "ADD COLUMN note TEXT NOT NULL DEFAULT ''",
      );
    }

    if (oldVersion < 3) {
      await db.execute(
        'ALTER TABLE $_table '
        'ADD COLUMN cooked_count INTEGER NOT NULL DEFAULT 0',
      );
    }
  }

  /// READ: mengambil semua favorit.
  /// Resep terbaru disimpan akan berada di urutan pertama.
  @override
  Future<List<Favorite>> getAll() async {
    final db = await _database;

    final rows = await db.query(_table, orderBy: 'saved_at DESC');

    return rows.map(Favorite.fromMap).toList();
  }

  /// CREATE: menyimpan resep favorit.
  @override
  Future<void> insert(Favorite favorite) async {
    final db = await _database;

    await db.insert(
      _table,
      favorite.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// UPDATE: mengubah catatan favorit.
  @override
  Future<void> updateNote(int id, String note) async {
    final db = await _database;

    await db.update(_table, {'note': note}, where: 'id = ?', whereArgs: [id]);
  }

  /// DELETE: menghapus satu favorit berdasarkan ID.
  @override
  Future<void> delete(int id) async {
    final db = await _database;

    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  /// DELETE ALL: menghapus seluruh data favorit.
  @override
  Future<void> deleteAll() async {
    final db = await _database;

    await db.delete(_table);
  }

  /// Menambahkan jumlah resep yang sudah dimasak sebanyak satu.
  @override
  Future<void> incrementCooked(int id) async {
    final db = await _database;

    await db.rawUpdate(
      'UPDATE $_table '
      'SET cooked_count = cooked_count + 1 '
      'WHERE id = ?',
      [id],
    );
  }

  /// Menutup koneksi database.
  Future<void> close() async {
    final db = _db;
    _db = null;

    await db?.close();
  }
}
