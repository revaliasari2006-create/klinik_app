import 'package:flutter/material.dart';

import '../database/db.dart';
import '../models/jadwal.dart';
import '../models/table_spec.dart';
import '../pages/crud_page.dart';
import '../theme/app_theme.dart';

String _labelDokter(Map<String, dynamic> r) =>
    '${r['nama'] ?? ''} • ${r['spesialis'] ?? ''}';

/// Memastikan janji temu sesuai hari dan jam praktik dokter.
String? _validasiJanji(Map<String, dynamic> v) {
  Map<String, dynamic>? dok;
  for (final d in Db.all('dokter')) {
    if (d['id'] == v['dokter_id']) dok = d;
  }
  if (dok == null) return 'Pilih dokter terlebih dahulu.';

  final tgl = DateTime.tryParse((v['tanggal'] ?? '').toString());
  if (tgl == null) return 'Tanggal tidak valid.';

  // janji baru tidak boleh di masa lalu
  if (v['id'] == null && v['tanggal'].toString().compareTo(hariIniStr()) < 0) {
    return 'Tanggal tidak boleh sebelum hari ini.';
  }

  // sesuai hari praktik
  final hari = hariDokter(dok);
  if (hari.isNotEmpty && !hari.contains(namaHari[tgl.weekday - 1])) {
    return '${dok['nama']} hanya praktik pada hari ${hari.join(', ')}. '
        'Pilih tanggal yang sesuai.';
  }

  // sesuai jam praktik
  final mulai = (dok['jam_mulai'] ?? '').toString();
  final selesai = (dok['jam_selesai'] ?? '').toString();
  final jam = (v['jam'] ?? '').toString();
  if (mulai.isNotEmpty && selesai.isNotEmpty && jam.isNotEmpty) {
    if (jam.compareTo(mulai) < 0 || jam.compareTo(selesai) >= 0) {
      return 'Jam praktik ${dok['nama']} pukul $mulai–$selesai. '
          'Pilih jam di rentang itu.';
    }
  }

  // tidak boleh bentrok dengan janji lain
  final bentrok = Db.all('janji').any((j) =>
      j['id'] != v['id'] &&
      j['dokter_id'] == v['dokter_id'] &&
      j['tanggal'] == v['tanggal'] &&
      j['jam'] == v['jam']);
  if (bentrok) return 'Jam tersebut sudah dipesan pasien lain. Pilih jam lain.';

  return null;
}

/// TABEL 3: JANJI TEMU (berelasi ke Pasien dan Dokter)
final janjiSpec = TableSpec(
  'janji',
  'Janji Temu',
  'janji temu',
  Icons.event_note_outlined,
  [
    const Field('pasien_id', 'Pasien', kind: Kind.ref, refTable: 'pasien'),
    const Field('dokter_id', 'Dokter',
        kind: Kind.ref, refTable: 'dokter', refLabel: _labelDokter),
    const Field('tanggal', 'Tanggal kunjungan',
        kind: Kind.date, dependsOn: 'dokter_id'),
    const Field('jam', 'Jam kunjungan', kind: Kind.time),
    const Field('keluhan', 'Keluhan'),
  ],
  (r) =>
      '${Db.nama('pasien', r['pasien_id'])}  ke  ${Db.nama('dokter', r['dokter_id'])}',
  (r) {
    final hari = namaHariDari(r['tanggal']?.toString());
    final jam = (r['jam'] ?? '').toString();
    return '${hari.isEmpty ? '' : '$hari, '}${r['tanggal']}'
        '${jam.isEmpty ? '' : ' • $jam'}\nKeluhan: ${r['keluhan']}';
  },
  color: AppColors.janji,
  useInitials: false,
  validasi: _validasiJanji,
);

class JanjiPage extends StatelessWidget {
  final VoidCallback? onChanged;
  final Map<String, dynamic>? autoOpen;
  const JanjiPage({super.key, this.onChanged, this.autoOpen});

  @override
  Widget build(BuildContext context) =>
      CrudPage(spec: janjiSpec, onChanged: onChanged, autoOpen: autoOpen);
}
