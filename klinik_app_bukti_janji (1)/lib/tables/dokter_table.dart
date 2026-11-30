import 'package:flutter/material.dart';

import '../models/jadwal.dart';
import '../models/table_spec.dart';
import '../pages/crud_page.dart';
import '../theme/app_theme.dart';

/// TABEL 2: DOKTER (lengkap dengan hari dan jam praktik)
final dokterSpec = TableSpec(
  'dokter',
  'Dokter',
  'dokter',
  Icons.medical_services_outlined,
  const [
    Field('nama', 'Nama dokter'),
    Field('spesialis', 'Spesialis'),
    Field('hari', 'Hari praktik', kind: Kind.days),
    Field('jam_mulai', 'Jam mulai praktik', kind: Kind.time),
    Field('jam_selesai', 'Jam selesai praktik', kind: Kind.time),
  ],
  (r) => r['nama'] ?? '',
  (r) => '${r['spesialis'] ?? ''}\n${ringkasJadwal(r)}',
  usedAs: 'dokter_id',
  color: AppColors.dokter,
  validasi: (v) {
    final m = (v['jam_mulai'] ?? '').toString();
    final s = (v['jam_selesai'] ?? '').toString();
    if (m.isNotEmpty && s.isNotEmpty && m.compareTo(s) >= 0) {
      return 'Jam selesai harus lebih besar dari jam mulai.';
    }
    return null;
  },
);

class DokterPage extends StatelessWidget {
  final VoidCallback? onChanged;
  final Map<String, dynamic>? autoOpen;
  const DokterPage({super.key, this.onChanged, this.autoOpen});

  @override
  Widget build(BuildContext context) =>
      CrudPage(spec: dokterSpec, onChanged: onChanged, autoOpen: autoOpen);
}
