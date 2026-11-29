import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:resepku/data/favorite_database.dart';
import 'package:resepku/models/favorite.dart';
import 'package:resepku/models/recipe.dart';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// Data contoh resep Rendang.
const rendang = Recipe(
  id: 1,
  name: 'Rendang',
  cuisine: 'Indonesian',
  difficulty: 'Hard',
  prepTimeMinutes: 30,
  cookTimeMinutes: 180,
  servings: 6,
  caloriesPerServing: 450,
  rating: 4.9,
  image: '',
  ingredients: ['Daging sapi', 'Santan', 'Cabai'],
  instructions: ['Tumis bumbu.', 'Masak dengan santan hingga kering.'],
);

// Data contoh resep Soto Padang.
const soto = Recipe(
  id: 2,
  name: 'Soto Padang',
  cuisine: 'Indonesian',
  difficulty: 'Medium',
  prepTimeMinutes: 20,
  cookTimeMinutes: 60,
  servings: 4,
  caloriesPerServing: 300,
  rating: 4.7,
  image: '',
  ingredients: ['Daging sapi', 'Bihun'],
);

// Data favorit contoh.
final favRendang = Favorite(recipe: rendang, savedAt: DateTime(2026, 10, 1));

final favSoto = Favorite(recipe: soto, savedAt: DateTime(2026, 10, 2));

void main() {
  // Inisialisasi SQLite untuk komputer.
  sqfliteFfiInit();

  late FavoriteDatabase db;

  // Membuat database memori untuk setiap test.
  setUp(() {
    db = FavoriteDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
  });

  // Menutup database setelah setiap test.
  tearDown(() async {
    await db.close();
  });

  test('insert lalu getAll, yang terbaru di atas', () async {
    await db.insert(favRendang);
    await db.insert(favSoto);

    final all = await db.getAll();

    expect(all.map((item) => item.recipe.name), ['Soto Padang', 'Rendang']);
  });

  test('resep tersimpan utuh, termasuk bahan dan langkah', () async {
    await db.insert(favRendang);

    final saved = (await db.getAll()).single;

    expect(saved.recipe.ingredients, rendang.ingredients);
    expect(saved.recipe.instructions, hasLength(2));
    expect(saved.savedAt, DateTime(2026, 10, 1));
    expect(saved.cookedCount, 0);
  });

  test('insert id yang sama mengganti baris lama', () async {
    await db.insert(favRendang);

    await db.insert(favRendang.copyWith(note: 'versi baru'));

    final all = await db.getAll();

    expect(all, hasLength(1));
    expect(all.single.note, 'versi baru');
  });

  test('updateNote dan delete', () async {
    await db.insert(favRendang);

    await db.updateNote(1, 'Kurangi santan');

    expect((await db.getAll()).first.note, 'Kurangi santan');

    await db.delete(1);

    expect(await db.getAll(), isEmpty);
  });

  test('deleteAll menghapus seluruh favorit', () async {
    await db.insert(favRendang);
    await db.insert(favSoto);

    expect(await db.getAll(), hasLength(2));

    await db.deleteAll();

    expect(await db.getAll(), isEmpty);
  });

  test('incrementCooked menambah jumlah masak', () async {
    await db.insert(favRendang);

    expect((await db.getAll()).single.cookedCount, 0);

    await db.incrementCooked(1);

    expect((await db.getAll()).single.cookedCount, 1);

    await db.incrementCooked(1);

    expect((await db.getAll()).single.cookedCount, 2);
  });

  test('migrasi versi 1 ke versi 3 tidak menghapus data', () async {
    final dir = await Directory.systemTemp.createTemp('resepku_test');

    final path = p.join(dir.path, 'lama.db');

    FavoriteDatabase? upgraded;

    try {
      // 1. Membuat database versi 1 secara manual.
      // Database lama belum memiliki kolom note dan cooked_count.
      final old = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, version) {
            return db.execute(
              'CREATE TABLE favorites ('
              'id INTEGER PRIMARY KEY, '
              'name TEXT NOT NULL, '
              'data TEXT NOT NULL, '
              'saved_at INTEGER NOT NULL'
              ')',
            );
          },
        ),
      );

      // Memasukkan data favorit ke database versi 1.
      final row = favRendang.toMap();

      await old.insert('favorites', {
        for (final column in ['id', 'name', 'data', 'saved_at'])
          column: row[column],
      });

      await old.close();

      // 2. Membuka database lama menggunakan versi 3.
      // onUpgrade akan menambahkan note dan cooked_count.
      upgraded = FavoriteDatabase(factory: databaseFactoryFfi, path: path);

      final all = await upgraded.getAll();

      // Memastikan data lama tetap ada.
      expect(all, hasLength(1));
      expect(all.single.recipe.name, 'Rendang');

      // Memastikan kolom baru mendapatkan nilai default.
      expect(all.single.note, '');
      expect(all.single.cookedCount, 0);

      // Memastikan database hasil migrasi tetap dapat digunakan.
      await upgraded.updateNote(1, 'Pedas');

      await upgraded.incrementCooked(1);

      final updated = (await upgraded.getAll()).single;

      expect(updated.note, 'Pedas');
      expect(updated.cookedCount, 1);
    } finally {
      // Database harus ditutup sebelum file dihapus.
      await upgraded?.close();

      await dir.delete(recursive: true);
    }
  });
}
