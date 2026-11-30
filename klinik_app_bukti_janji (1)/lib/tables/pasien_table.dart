import 'package:flutter/material.dart';

import '../database/db.dart';
import '../models/table_spec.dart';
import '../pages/crud_page.dart';
import '../theme/app_theme.dart';

String _teks(dynamic v) => (v ?? '').toString().trim();

/// TABEL 1: PASIEN
final pasienSpec = TableSpec(
  'pasien',
  'Pasien',
  'pasien',
  Icons.personal_injury_outlined,
  const [
    Field('nama', 'Nama lengkap'),
    Field('umur', 'Umur', kind: Kind.number),
    Field('alamat', 'Alamat'),
    Field('telepon', 'No. telepon', kind: Kind.number),
  ],
  (r) => r['nama'] ?? '',
  (r) {
    final umur = _teks(r['umur']);
    final telp = _teks(r['telepon']);
    final alamat = _teks(r['alamat']);
    return '${umur.isEmpty ? 'Umur belum diisi' : '$umur tahun'} • '
        '${telp.isEmpty ? 'Telepon belum diisi' : telp}\n'
        '${alamat.isEmpty ? 'Alamat belum diisi' : alamat}';
  },
  usedAs: 'pasien_id',
  color: AppColors.pasien,
  blokirHapus: (r) {
    final uid = r['user_id'];
    if (uid != null && Db.all('users').any((u) => u['id'] == uid)) {
      return 'Pasien ini punya akun login, jadi tidak dapat dihapus.';
    }
    return null;
  },
);

class PasienPage extends StatelessWidget {
  final VoidCallback? onChanged;
  final Map<String, dynamic>? autoOpen;
  const PasienPage({super.key, this.onChanged, this.autoOpen});

  @override
  Widget build(BuildContext context) =>
      CrudPage(spec: pasienSpec, onChanged: onChanged, autoOpen: autoOpen);
}
