import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:resepku/main.dart';
import 'package:resepku/providers/favorite_provider.dart';
import 'package:resepku/providers/settings_provider.dart';
import 'package:resepku/services/auth_service.dart';
import 'package:resepku/services/recipe_service.dart';
import 'package:resepku/widgets/recipe_tile.dart';

import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'fakes.dart';
import 'fixtures.dart';

/// Mengatur ukuran layar seperti handphone.
void usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 850);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// HTTP client tiruan.
/// Semua permintaan API akan mendapatkan data dari fixtures.dart.
http.Client okClient() {
  return MockClient((request) async {
    return http.Response(
      recipesJson,
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });
}

// Penyimpanan favorit di memori (fakes.dart), sehingga test tidak membutuhkan
// SQLite. SettingsProvider membaca SharedPreferences tiruan dari setUp.
Widget buildApp(
  http.Client client, {
  MemoryFavoriteStore? store,
  SettingsProvider? settings,
  AuthService? auth,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(
        create: (context) => settings ?? SettingsProvider(),
      ),
      ChangeNotifierProvider(
        create: (context) =>
            FavoriteProvider(store ?? MemoryFavoriteStore())..load(),
      ),
      // Bawaan: user sudah login, sehingga AuthGate langsung ke HomePage
      Provider<AuthService>(
        create: (context) =>
            auth ?? FakeAuthService(signedInAs: 'mahasiswa@unand.ac.id'),
      ),
      Provider<RecipeService>(
        create: (context) => RecipeService(client: client),
        dispose: (context, service) => service.close(),
      ),
    ],
    child: const ResepKuApp(),
  );
}

void main() {
  setUp(() {
    // SharedPreferences tiruan.
    // Setiap test dimulai dengan penyimpanan kosong.
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets(
    'Pilihan grid dibaca dari SharedPreferences saat aplikasi dibuka',
    (tester) async {
      usePhoneSize(tester);

      // Simulasi pengaturan grid yang sudah tersimpan.
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({
            SettingsProvider.keyGrid: true,
          });

      final settings = SettingsProvider();

      // Membaca pengaturan sebelum aplikasi dibuka.
      await settings.load();

      await tester.pumpWidget(buildApp(okClient(), settings: settings));

      await tester.pumpAndSettle();

      // Memastikan tampilan menggunakan mode grid.
      expect(
        find.byWidgetPredicate(
          (widget) => widget.runtimeType.toString() == 'RecipeGridCard',
        ),
        findsWidgets,
      );

      // Memastikan tampilan list tidak digunakan.
      expect(
        find.byWidgetPredicate(
          (widget) => widget.runtimeType.toString() == 'RecipeTile',
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Favorit dan catatan yang tersimpan tampil saat aplikasi dibuka',
    (tester) async {
      usePhoneSize(tester);

      // Menyiapkan satu data favorit beserta catatannya.
      final store = MemoryFavoriteStore([sampleFavorite(note: 'Tambah keju')]);

      await tester.pumpWidget(buildApp(okClient(), store: store));

      await tester.pumpAndSettle();

      // Badge favorit menunjukkan satu data.
      expect(find.text('1'), findsOneWidget);

      // Membuka halaman favorit.
      await tester.tap(find.byTooltip('Favorit saya'));

      await tester.pumpAndSettle();

      // Memastikan nama resep tampil.
      expect(find.text('Classic Margherita Pizza'), findsOneWidget);

      // Memastikan catatan favorit juga tampil.
      expect(find.textContaining('Tambah keju'), findsOneWidget);
    },
  );

  testWidgets('Belum login: LoginPage tampil, login berhasil membuka HomePage',
      (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(buildApp(okClient(), auth: FakeAuthService()));
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke ResepKu'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'mahasiswa@unand.ac.id',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'rahasia123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke ResepKu'), findsNothing);
    // fixtures.dart berisi 1 resep
    expect(find.byType(RecipeTile), findsOneWidget);
  });

  testWidgets('Password salah menampilkan pesan error', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(buildApp(okClient(), auth: FakeAuthService()));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'mahasiswa@unand.ac.id',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'salah',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Email atau password salah.'), findsOneWidget);
    expect(find.byType(RecipeTile), findsNothing);
  });
}