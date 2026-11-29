import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:resepku/data/favorite_database.dart';
import 'package:resepku/models/favorite.dart';
import 'package:resepku/models/recipe.dart';

/// Mengelola daftar resep favorit aplikasi.
class FavoriteProvider extends ChangeNotifier {
  FavoriteProvider(this._store);

  final FavoriteStore _store;

  List<Favorite> _items = [];

  /// Daftar favorit hanya dapat dibaca dari luar.
  UnmodifiableListView<Favorite> get items {
    return UnmodifiableListView(_items);
  }

  int get count => _items.length;

  bool isFavorite(Recipe recipe) {
    return _items.any((favorite) {
      return favorite.recipe.id == recipe.id;
    });
  }

  /// Memuat data favorit dari database.
  Future<void> load() async {
    _items = await _store.getAll();
    notifyListeners();
  }

  /// Menambahkan atau menghapus satu resep dari favorit.
  Future<void> toggle(Recipe recipe) async {
    if (isFavorite(recipe)) {
      _items.removeWhere((favorite) => favorite.recipe.id == recipe.id);

      notifyListeners();

      await _store.delete(recipe.id);
    } else {
      final favorite = Favorite(recipe: recipe, savedAt: DateTime.now());

      _items.insert(0, favorite);

      notifyListeners();

      await _store.insert(favorite);
    }
  }

  /// Mengubah catatan pada satu resep favorit.
  Future<void> updateNote(int id, String note) async {
    final index = _items.indexWhere((favorite) => favorite.recipe.id == id);

    if (index < 0) return;

    _items[index] = _items[index].copyWith(note: note);

    notifyListeners();

    await _store.updateNote(id, note);
  }

  /// Menghapus seluruh resep favorit.
  Future<void> clear() async {
    _items.clear();

    notifyListeners();

    await _store.deleteAll();
  }

  /// Menambahkan jumlah resep yang sudah dimasak.
  Future<void> incrementCooked(int id) async {
    final index = _items.indexWhere((favorite) => favorite.recipe.id == id);

    if (index < 0) return;

    final current = _items[index];

    _items[index] = current.copyWith(cookedCount: current.cookedCount + 1);

    notifyListeners();

    await _store.incrementCooked(id);
  }
}
