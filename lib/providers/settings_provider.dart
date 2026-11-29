import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pilihan metode pengurutan daftar favorit.
enum FavoriteSort { newest, name }

/// Pengaturan aplikasi yang disimpan di HP.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider({SharedPreferencesAsync? prefs})
    : _prefs = prefs ?? SharedPreferencesAsync();

  static const keyGrid = 'is_grid';
  static const keyDark = 'is_dark';
  static const keyFavoriteSort = 'favorite_sort';

  final SharedPreferencesAsync _prefs;

  bool _isGrid = false;
  bool _isDark = false;

  FavoriteSort _favoriteSort = FavoriteSort.newest;

  bool get isGrid => _isGrid;
  bool get isDark => _isDark;

  FavoriteSort get favoriteSort => _favoriteSort;

  ThemeMode get themeMode {
    return _isDark ? ThemeMode.dark : ThemeMode.light;
  }

  /// Membaca pengaturan yang sudah tersimpan.
  Future<void> load() async {
    _isGrid = await _prefs.getBool(keyGrid) ?? false;
    _isDark = await _prefs.getBool(keyDark) ?? false;

    final savedSort = await _prefs.getString(keyFavoriteSort);

    _favoriteSort =
        FavoriteSort.values.asNameMap()[savedSort] ?? FavoriteSort.newest;

    notifyListeners();
  }

  /// Mengubah tampilan menjadi grid atau list.
  Future<void> setGrid(bool value) async {
    _isGrid = value;

    notifyListeners();

    await _prefs.setBool(keyGrid, value);
  }

  /// Mengubah tema terang atau gelap.
  Future<void> setDark(bool value) async {
    _isDark = value;

    notifyListeners();

    await _prefs.setBool(keyDark, value);
  }

  /// Mengubah metode pengurutan favorit.
  Future<void> setFavoriteSort(FavoriteSort value) async {
    _favoriteSort = value;

    notifyListeners();

    await _prefs.setString(keyFavoriteSort, value.name);
  }
}
