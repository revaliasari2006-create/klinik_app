import 'package:flutter/material.dart';

import '../database/db.dart';
import '../services/auth_service.dart';
import '../tables/janji_table.dart';
import '../tables/pasien_table.dart';
import '../theme/app_theme.dart';
import '../widgets/bukti_janji.dart';
import 'crud_page.dart';

/// Halaman-halaman khusus untuk akun berperan PASIEN.

/// Janji temu milik pasien yang sedang masuk (tambah, ubah, hapus).
class JanjiSayaPage extends StatelessWidget {
  final VoidCallback? onChanged;
  final Map<String, dynamic>? autoOpen;
  const JanjiSayaPage({super.key, this.onChanged, this.autoOpen});

  @override
  Widget build(BuildContext context) {
    final saya = AuthService.pasienId;
    return CrudPage(
      spec: janjiSpec,
      onChanged: onChanged,
      autoOpen: autoOpen,
      filter: (r) => r['pasien_id'] == saya,
      hiddenFields: const {'pasien_id'},
      preset: {'pasien_id': saya},
      headBuilder: (r) => 'Janji dengan ${Db.nama('dokter', r['dokter_id'])}',
      // setelah janji berhasil dibuat, langsung tampilkan struk + QR
      onCreated: (ctx, janji) => tampilkanBuktiJanji(ctx, janji, baru: true),
      // janji lama tetap bisa dibuka buktinya kapan saja
      cardFooter: (ctx, r) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 38),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            foregroundColor: AppColors.janji,
            side: BorderSide(color: AppColors.janji.withAlpha(90)),
            textStyle:
                const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          icon: const Icon(Icons.qr_code_2, size: 18),
          label: const Text('Lihat bukti / QR'),
          onPressed: () => tampilkanBuktiJanji(ctx, r),
        ),
      ),
    );
  }
}

/// Profil pasien yang sedang masuk (hanya bisa diubah).
class ProfilSayaPage extends StatelessWidget {
  final VoidCallback? onChanged;
  const ProfilSayaPage({super.key, this.onChanged});

  @override
  Widget build(BuildContext context) {
    final saya = AuthService.pasienId;
    return CrudPage(
      spec: pasienSpec,
      onChanged: onChanged,
      filter: (r) => r['id'] == saya,
      canAdd: false,
      canDelete: false,
      showSearch: false,
      hiddenFields: const {'nama'},
      editTitle: 'Lengkapi profil',
    );
  }
}
