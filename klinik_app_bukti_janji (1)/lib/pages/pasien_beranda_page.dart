import 'package:flutter/material.dart';

import '../database/db.dart';
import '../models/jadwal.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/section_title.dart';

/// Beranda untuk PASIEN: keunggulan klinik, daftar dokter, dan jadwal praktik.
class PasienBerandaPage extends StatelessWidget {
  final void Function(int tab, {Map<String, dynamic>? open}) onGoto;
  const PasienBerandaPage({super.key, required this.onGoto});

  static const _tabJanji = 1;

  // ---------- janji berikutnya ----------
  Map<String, dynamic>? _janjiBerikutnya() {
    final saya = AuthService.pasienId;
    final hariIni = hariIniStr();
    final daftar = Db.all('janji')
        .where((j) =>
            j['pasien_id'] == saya &&
            (j['tanggal'] ?? '').toString().compareTo(hariIni) >= 0)
        .toList()
      ..sort((a, b) => '${a['tanggal']} ${a['jam'] ?? ''}'
          .compareTo('${b['tanggal']} ${b['jam'] ?? ''}'));
    return daftar.isEmpty ? null : daftar.first;
  }

  Widget _ajakan() {
    final berikut = _janjiBerikutnya();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (berikut != null) ...[
            Row(
              children: [
                Icon(Icons.event_available,
                    size: 18, color: Colors.white.withAlpha(200)),
                const SizedBox(width: 6),
                Text('Janji temu Anda berikutnya',
                    style: TextStyle(
                        color: Colors.white.withAlpha(200), fontSize: 13)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${namaHariDari(berikut['tanggal']?.toString())}, ${berikut['tanggal']}'
              '${(berikut['jam'] ?? '').toString().isEmpty ? '' : ' • ${berikut['jam']}'}',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text('dengan ${Db.nama('dokter', berikut['dokter_id'])}',
                style: TextStyle(color: Colors.white.withAlpha(210))),
            const SizedBox(height: 16),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(color: Colors.white.withAlpha(120)),
              ),
              onPressed: () => onGoto(_tabJanji),
              child: const Text('Lihat janji saya'),
            ),
          ] else ...[
            const Text(
              'Butuh konsultasi?',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3),
            ),
            const SizedBox(height: 6),
            Text(
              'Pilih dokter di bawah sesuai hari dan jam praktiknya, lalu buat janji temu tanpa antre.',
              style: TextStyle(
                  color: Colors.white.withAlpha(210), height: 1.4),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.ink,
              ),
              onPressed: () => onGoto(_tabJanji, open: {}),
              child: const Text('Buat janji temu'),
            ),
          ],
        ],
      ),
    );
  }

  // ---------- keunggulan ----------
  Widget _unggul(IconData ikon, Color warna, String judul, String isi) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: warna.withAlpha(28),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(ikon, color: warna, size: 22),
            ),
            const SizedBox(height: 12),
            Text(judul,
                style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                    color: AppColors.text)),
            const SizedBox(height: 4),
            Text(isi,
                style: const TextStyle(
                    fontSize: 12.5, color: AppColors.muted, height: 1.35)),
          ],
        ),
      ),
    );
  }

  Widget _keunggulan() {
    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _unggul(Icons.workspace_premium_outlined, AppColors.primary,
                  'Dokter spesialis', 'Ditangani dokter sesuai bidangnya.'),
              const SizedBox(width: 10),
              _unggul(Icons.timer_outlined, AppColors.janji, 'Tanpa antre',
                  'Buat janji dari HP, datang sesuai jam.'),
            ],
          ),
        ),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _unggul(Icons.calendar_month_outlined, AppColors.dokter,
                  'Jadwal jelas', 'Hari dan jam praktik dokter tertera.'),
              const SizedBox(width: 10),
              _unggul(Icons.history, AppColors.pasien, 'Riwayat tercatat',
                  'Semua janji temu Anda tersimpan rapi.'),
            ],
          ),
        ),
      ],
    );
  }

  // ---------- dokter ----------
  String _inisial(String t) {
    final b = t.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (b.isEmpty) return '?';
    if (b.length == 1) return b[0][0].toUpperCase();
    return (b[0][0] + b[1][0]).toUpperCase();
  }

  Widget _kartuDokter(Map<String, dynamic> d) {
    final hari = hariDokter(d);
    final jam = jamDokter(d);
    final nama = (d['nama'] ?? '').toString();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.dokter.withAlpha(28),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(_inisial(nama),
                    style: const TextStyle(
                        color: AppColors.dokter,
                        fontWeight: FontWeight.w800,
                        fontSize: 16)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nama,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.text)),
                    const SizedBox(height: 2),
                    Text((d['spesialis'] ?? '').toString(),
                        style: const TextStyle(
                            fontSize: 13.5, color: AppColors.muted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (hari.isEmpty && jam.isEmpty)
            Text(ringkasJadwal(d),
                style: const TextStyle(color: AppColors.muted))
          else ...[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final h in hari)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.dokter.withAlpha(24),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(h,
                        style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.dokter)),
                  ),
              ],
            ),
            if (jam.isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.schedule, size: 17, color: AppColors.muted),
                  const SizedBox(width: 6),
                  Text('Pukul $jam',
                      style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.text)),
                ],
              ),
            ],
          ],
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.dokter,
                minimumSize: const Size(0, 42),
                padding: const EdgeInsets.symmetric(horizontal: 20),
              ),
              onPressed: () => onGoto(_tabJanji, open: {'dokter_id': d['id']}),
              child: const Text('Buat janji'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dokter = Db.all('dokter');
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        _ajakan(),
        const SectionTitle('Kenapa memilih Klinik Sehat'),
        _keunggulan(),
        const SectionTitle('Dokter kami dan jadwal praktik'),
        if (dokter.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.line),
            ),
            child: const Text(
              'Belum ada dokter yang terdaftar. Silakan hubungi admin klinik.',
              style: TextStyle(color: AppColors.muted),
            ),
          )
        else ...[
          for (final d in dokter) _kartuDokter(d),
          const Padding(
            padding: EdgeInsets.only(top: 4, left: 2, right: 2),
            child: Text(
              'Saat membuat janji, hanya tanggal sesuai hari praktik dokter yang bisa dipilih. '
              'Jam kunjungan harus berada di rentang jam praktik.',
              style: TextStyle(
                  fontSize: 12.5, color: AppColors.muted, height: 1.4),
            ),
          ),
        ],
      ],
    );
  }
}
