import 'package:flutter/material.dart';

import 'database/db.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';
import 'pages/home_page.dart';
import 'pages/login_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Db.init();
  await AuthService.init();
  runApp(const KlinikApp());
}

class KlinikApp extends StatelessWidget {
  const KlinikApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Klinik Sehat',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const AuthGate(),
    );
  }
}

/// Menentukan halaman awal: Login jika belum masuk, Beranda jika sudah.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _masuk = AuthService.isLoggedIn;

  void _ubah() => setState(() => _masuk = AuthService.isLoggedIn);

  @override
  Widget build(BuildContext context) {
    return _masuk
        ? HomePage(onLogout: _ubah)
        : LoginPage(onLoggedIn: _ubah);
  }
}
