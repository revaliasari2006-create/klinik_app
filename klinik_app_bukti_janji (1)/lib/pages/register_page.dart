import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_hero.dart';

class RegisterPage extends StatefulWidget {
  final VoidCallback onRegistered;
  const RegisterPage({super.key, required this.onRegistered});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _ulangi = TextEditingController();
  bool _sembunyi = true;
  bool _proses = false;
  String? _error;

  @override
  void dispose() {
    _nama.dispose();
    _email.dispose();
    _password.dispose();
    _ulangi.dispose();
    super.dispose();
  }

  Future<void> _daftar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _proses = true;
      _error = null;
    });
    final err = await AuthService.register(
      nama: _nama.text,
      email: _email.text,
      password: _password.text,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _proses = false;
        _error = err;
      });
    } else {
      Navigator.pop(context); // tutup halaman daftar
      widget.onRegistered(); // langsung masuk ke beranda
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            const AuthHero(
              title: 'Buat akun',
              subtitle: 'Daftar sebagai pasien untuk membuat janji temu.',
              showBack: true,
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _nama,
                          textCapitalization: TextCapitalization.words,
                          decoration: AppTheme.deco('Nama lengkap',
                              icon: Icons.person_outline),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Nama wajib diisi'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          decoration: AppTheme.deco('Email',
                              icon: Icons.email_outlined),
                          validator: (v) {
                            final e = v?.trim() ?? '';
                            if (e.isEmpty) return 'Email wajib diisi';
                            if (!e.contains('@') || !e.contains('.')) {
                              return 'Format email tidak valid';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _password,
                          obscureText: _sembunyi,
                          decoration: AppTheme.deco(
                            'Password (minimal 6 karakter)',
                            icon: Icons.lock_outline,
                            suffix: IconButton(
                              icon: Icon(_sembunyi
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined),
                              onPressed: () =>
                                  setState(() => _sembunyi = !_sembunyi),
                            ),
                          ),
                          validator: (v) => (v == null || v.length < 6)
                              ? 'Password minimal 6 karakter'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _ulangi,
                          obscureText: _sembunyi,
                          decoration: AppTheme.deco('Ulangi password',
                              icon: Icons.lock_reset_outlined),
                          validator: (v) =>
                              v != _password.text ? 'Password tidak sama' : null,
                          onFieldSubmitted: (_) => _daftar(),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.danger.withAlpha(24),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline,
                                    size: 18, color: AppColors.danger),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _error!,
                                    style: const TextStyle(
                                        color: AppColors.danger,
                                        fontSize: 13.5),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 22),
                        FilledButton(
                          onPressed: _proses ? null : _daftar,
                          child: Text(_proses ? 'Memproses...' : 'Daftar'),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('Sudah punya akun?',
                                style: TextStyle(color: AppColors.muted)),
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Masuk',
                                  style:
                                      TextStyle(fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
