import 'package:flutter/material.dart';

import '../database/db.dart';
import '../models/jadwal.dart';
import '../theme/app_theme.dart';
import '../widgets/section_title.dart';

/// Beranda untuk ADMIN: ringkasan, aksi cepat, janji temu pasien, jadwal dokter.
class AdminBerandaPage extends StatelessWidget {
  final void Function(int tab, {Map<String, dynamic>? open}) onGoto;
  const AdminBerandaPage({super.key, required this.onGoto});

  // nomor tab admin: 1 = Janji Temu, 2 = Pasien, 3 = Dokter
  static const _tabJanji = 1, _tabPasien = 2, _tabDokter = 3;

  Widget _tile(IconData ikon, Color warna, String label, int jumlah, int tab) {
    return Expanded(
      child: GestureDetector(
        onTap: () => onGoto(tab),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: warna.withAlpha(28),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(ikon, color: warna, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$jumlah',
                        style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.text)),
                    Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12.5, color: AppColors.muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _aksi(IconData ikon, Color warna, String label, int tab) {
    return Expanded(
      child: GestureDetector(
        onTap: () => onGoto(tab, open: {}),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          decoration: BoxDecoration(
            color: warna.withAlpha(22),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Icon(ikon, color: warna, size: 26),
              const SizedBox(height: 6),
              Text(label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: warna)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kosong(String teks) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
        ),
        child: Text(teks, style: const TextStyle(color: AppColors.muted)),
      );

  Widget _barisJanji(Map<String, dynamic> j) {
    final hari = namaHariDari(j['tanggal']?.toString());
    final jam = (j['jam'] ?? '').toString();
    return GestureDetector(
      onTap: () => onGoto(_tabJanji),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.janji.withAlpha(28),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.event_note_outlined,
                  color: AppColors.janji),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(Db.nama('pasien', j['pasien_id']),
                      style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text)),
                  const SizedBox(height: 2),
                  Text('dengan ${Db.nama('dokter', j['dokter_id'])}',
                      style: const TextStyle(
                          fontSize: 13.5, color: AppColors.muted)),
                  const SizedBox(height: 2),
                  Text(
                    '${hari.isEmpty ? '' : '$hari, '}${j['tanggal']}${jam.isEmpty ? '' : ' • $jam'}',
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.janji),
                  ),
                  const SizedBox(height: 2),
                  Text('Keluhan: ${j['keluhan']}',
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.muted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _barisDokter(Map<String, dynamic> d) {
    return GestureDetector(
      onTap: () => onGoto(_tabDokter),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.dokter.withAlpha(28),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.medical_services_outlined,
                  color: AppColors.dokter),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${d['nama']}  •  ${d['spesialis']}',
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text)),
                  const SizedBox(height: 2),
                  Text(ringkasJadwal(d),
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.muted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final semuaJanji = Db.all('janji');
    final hariIni = hariIniStr();
    final jumlahHariIni =
        semuaJanji.where((j) => j['tanggal'] == hariIni).length;

    String kunci(Map<String, dynamic> j) => '${j['tanggal']} ${j['jam'] ?? ''}';
    final mendatang = semuaJanji
        .where((j) => (j['tanggal'] ?? '').toString().compareTo(hariIni) >= 0)
        .toList()
      ..sort((a, b) => kunci(a).compareTo(kunci(b)));
    final terbaru = [...semuaJanji]
      ..sort((a, b) => kunci(b).compareTo(kunci(a)));
    final tampil = (mendatang.isNotEmpty ? mendatang : terbaru).take(5).toList();
    final dokter = Db.all('dokter');

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Row(children: [
          _tile(Icons.event_note_outlined, AppColors.janji, 'Janji temu',
              semuaJanji.length, _tabJanji),
          const SizedBox(width: 10),
          _tile(Icons.today_outlined, AppColors.primary, 'Janji hari ini',
              jumlahHariIni, _tabJanji),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          _tile(Icons.personal_injury_outlined, AppColors.pasien, 'Pasien',
              Db.all('pasien').length, _tabPasien),
          const SizedBox(width: 10),
          _tile(Icons.medical_services_outlined, AppColors.dokter, 'Dokter',
              dokter.length, _tabDokter),
        ]),
        const SectionTitle('Aksi cepat'),
        Row(children: [
          _aksi(Icons.medical_services_outlined, AppColors.dokter,
              'Tambah dokter\ndan jadwal', _tabDokter),
          const SizedBox(width: 10),
          _aksi(Icons.person_add_alt_outlined, AppColors.pasien,
              'Tambah\npasien', _tabPasien),
          const SizedBox(width: 10),
          _aksi(Icons.event_available_outlined, AppColors.janji,
              'Buat\njanji temu', _tabJanji),
        ]),
        SectionTitle(
          mendatang.isNotEmpty ? 'Janji temu mendatang' : 'Janji temu terbaru',
          actionLabel: 'Lihat semua',
          onAction: () => onGoto(_tabJanji),
        ),
        if (tampil.isEmpty)
          _kosong('Belum ada pasien yang membuat janji temu.')
        else
          for (final j in tampil) _barisJanji(j),
        SectionTitle(
          'Jadwal dokter',
          actionLabel: 'Kelola',
          onAction: () => onGoto(_tabDokter),
        ),
        if (dokter.isEmpty)
          _kosong('Belum ada dokter. Ketuk "Tambah dokter dan jadwal" di atas.')
        else
          for (final d in dokter) _barisDokter(d),
      ],
    );
  }
}
