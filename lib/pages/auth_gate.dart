import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:resepku/pages/home_page.dart';
import 'package:resepku/pages/login_page.dart';
import 'package:resepku/providers/favorite_provider.dart';
import 'package:resepku/services/auth_service.dart';

/// Menentukan halaman pertama berdasarkan status login.
/// Tidak ada Navigator.push: saat status berubah, StreamBuilder
/// melakukan build ulang dan menampilkan halaman yang sesuai.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  static const Object _unset = Object();

  // Stream dibuat SEKALI di initState, sama seperti Future pada P11
  late final Stream<String?> _authStream;

  // Latihan 3: email terakhir, untuk mendeteksi pergantian akun
  Object? _lastEmail = _unset;

  @override
  void initState() {
    super.initState();
    _authStream = context.read<AuthService>().authStateChanges();
  }

  /// Memuat ulang favorit milik akun yang baru (setelah frame selesai).
  void _reloadFavoritesIfAccountChanged(String? email) {
    if (email == _lastEmail) return;
    _lastEmail = email;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<FavoriteProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<String?>(
      stream: _authStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final email = snapshot.data;
        _reloadFavoritesIfAccountChanged(email);
        return email == null ? const LoginPage() : const HomePage();
      },
    );
  }
}
