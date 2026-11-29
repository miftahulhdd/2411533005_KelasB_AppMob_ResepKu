import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:resepku/providers/settings_provider.dart';

import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('pembukaan pertama: tampilan list dan tema terang', () async {
    final settings = SettingsProvider();

    await settings.load();

    expect(settings.isGrid, isFalse);
    expect(settings.isDark, isFalse);
    expect(settings.themeMode, ThemeMode.light);
    expect(settings.favoriteSort, FavoriteSort.newest);
  });

  test('nilai grid tetap ada setelah dibuka ulang', () async {
    await SettingsProvider().setGrid(true);

    final reopened = SettingsProvider();

    await reopened.load();

    expect(reopened.isGrid, isTrue);
  });

  test('membaca data tema gelap yang sudah tersimpan', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          SettingsProvider.keyDark: true,
        });

    final settings = SettingsProvider();

    await settings.load();

    expect(settings.themeMode, ThemeMode.dark);
  });

  test('setDark memberi tahu listener', () async {
    final settings = SettingsProvider();

    var notified = 0;

    settings.addListener(() {
      notified++;
    });

    await settings.setDark(true);

    expect(settings.isDark, isTrue);
    expect(notified, 1);
  });

  test('pengurutan favorit tetap tersimpan setelah dibuka ulang', () async {
    final settings = SettingsProvider();

    await settings.load();

    await settings.setFavoriteSort(FavoriteSort.name);

    final reopened = SettingsProvider();

    await reopened.load();

    expect(reopened.favoriteSort, FavoriteSort.name);
  });

  test('pengurutan terbaru menjadi pilihan default', () async {
    final settings = SettingsProvider();

    await settings.load();

    expect(settings.favoriteSort, FavoriteSort.newest);
  });
}
