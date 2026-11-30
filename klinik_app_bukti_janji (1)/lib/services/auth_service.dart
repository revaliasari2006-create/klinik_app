import 'dart:convert';
import 'package:crypto/crypto.dart';

import '../database/db.dart';

/// Daftar akun, login, logout, dan peran (admin / pasien).
/// Akun disimpan di tabel 'users'. Password disimpan dalam bentuk hash SHA-256.
class AuthService {
  static const _tabel = 'users';
  static const _sesi = 'session_email';

  // Akun admin demo (dibuat otomatis jika belum ada)
  static const adminEmail = 'admin@klinik.com';
  static const adminPassword = 'admin123';

  static String _hash(String password) =>
      sha256.convert(utf8.encode(password)).toString();

  /// Dipanggil sekali saat aplikasi dibuka.
  static Future<void> init() async {
    final ada = Db.all(_tabel).any((u) => u['email'] == adminEmail);
    if (!ada) {
      await Db.insert(_tabel, {
        'nama': 'Administrator',
        'email': adminEmail,
        'password': _hash(adminPassword),
        'role': 'admin',
      });
    }
    await _pastikanPasien();
  }

  static bool get isLoggedIn => currentUser != null;

  /// Data akun yang sedang masuk (null jika belum login).
  static Map<String, dynamic>? get currentUser {
    final email = Db.prefs.getString(_sesi);
    if (email == null) return null;
    for (final u in Db.all(_tabel)) {
      if (u['email'] == email) return u;
    }
    return null;
  }

  /// Akun lama (tanpa kolom role) dianggap admin.
  static bool get isAdmin => (currentUser?['role'] ?? 'admin') == 'admin';

  /// id data pasien milik akun yang sedang masuk (null jika admin).
  static int? get pasienId {
    final u = currentUser;
    if (u == null || isAdmin) return null;
    for (final p in Db.all('pasien')) {
      if (p['user_id'] == u['id']) return p['id'] as int;
    }
    return null;
  }

  /// Setiap akun pasien punya satu baris di tabel pasien.
  static Future<void> _pastikanPasien() async {
    final u = currentUser;
    if (u == null || isAdmin) return;
    final ada = Db.all('pasien').any((p) => p['user_id'] == u['id']);
    if (!ada) {
      await Db.insert('pasien', {
        'nama': u['nama'],
        'umur': '',
        'alamat': '',
        'telepon': '',
        'user_id': u['id'],
      });
    }
  }

  /// Daftar selalu membuat akun berperan pasien.
  /// Mengembalikan pesan error, atau null jika berhasil.
  static Future<String?> register({
    required String nama,
    required String email,
    required String password,
  }) async {
    final e = email.trim().toLowerCase();
    if (Db.all(_tabel).any((u) => u['email'] == e)) {
      return 'Email sudah terdaftar. Silakan masuk.';
    }
    await Db.insert(_tabel, {
      'nama': nama.trim(),
      'email': e,
      'password': _hash(password),
      'role': 'pasien',
    });
    await Db.prefs.setString(_sesi, e);
    await _pastikanPasien();
    return null;
  }

  /// Mengembalikan pesan error, atau null jika berhasil.
  static Future<String?> login(String email, String password) async {
    final e = email.trim().toLowerCase();
    for (final u in Db.all(_tabel)) {
      if (u['email'] == e) {
        if (u['password'] == _hash(password)) {
          await Db.prefs.setString(_sesi, e);
          await _pastikanPasien();
          return null;
        }
        return 'Password salah.';
      }
    }
    return 'Email belum terdaftar. Silakan daftar dulu.';
  }

  static Future<void> logout() async => Db.prefs.remove(_sesi);
}
