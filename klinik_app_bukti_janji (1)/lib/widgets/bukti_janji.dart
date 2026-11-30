import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../database/db.dart';
import '../models/jadwal.dart';
import '../theme/app_theme.dart';

/// Kode janji yang ringkas dan mudah dibacakan, mis. "KS-482913".
String kodeJanji(Map<String, dynamic> janji) {
  final id = (janji['id'] ?? 0).toString();
  final akhir = id.length > 6 ? id.substring(id.length - 6) : id.padLeft(6, '0');
  return 'KS-$akhir';
}

/// Isi QR: JSON ringkas yang bisa dipindai petugas klinik.
String _dataQr(Map<String, dynamic> j) => jsonEncode({
      'klinik': 'Klinik Sehat',
      'kode': kodeJanji(j),
      'janji_id': j['id'],
      'pasien': Db.nama('pasien', j['pasien_id']),
      'dokter': Db.nama('dokter', j['dokter_id']),
      'tanggal': j['tanggal'],
      'jam': j['jam'],
    });

String _waktuDibuat(Map<String, dynamic> j) {
  final id = j['id'];
  if (id is! int) return '-';
  final d = DateTime.fromMicrosecondsSinceEpoch(id);
  String dua(int n) => n.toString().padLeft(2, '0');
  return '${dua(d.day)}-${dua(d.month)}-${d.year} ${dua(d.hour)}:${dua(d.minute)}';
}

/// Menampilkan bukti janji temu (struk + QR) sebagai bottom sheet.
/// [baru] = true dipakai tepat setelah janji berhasil dibuat.
Future<void> tampilkanBuktiJanji(
  BuildContext context,
  Map<String, dynamic> janji, {
  bool baru = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _BuktiJanjiSheet(janji: janji, baru: baru),
  );
}

class _BuktiJanjiSheet extends StatelessWidget {
  final Map<String, dynamic> janji;
  final bool baru;
  const _BuktiJanjiSheet({required this.janji, required this.baru});

  Map<String, dynamic>? get _dokter {
    for (final d in Db.all('dokter')) {
      if (d['id'] == janji['dokter_id']) return d;
    }
    return null;
  }

  Widget _baris(String label, String nilai, {bool tebal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(label,
                style: const TextStyle(fontSize: 13, color: AppColors.muted)),
          ),
          Expanded(
            child: Text(
              nilai.isEmpty ? '-' : nilai,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 14,
                height: 1.3,
                fontWeight: tebal ? FontWeight.w800 : FontWeight.w600,
                color: AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Garis putus-putus ala struk.
  Widget _garisPutus() {
    return LayoutBuilder(
      builder: (_, c) {
        final jumlah = (c.maxWidth / 8).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            jumlah,
            (_) => Container(width: 4, height: 1.5, color: AppColors.line),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final dok = _dokter;
    final hari = namaHariDari(janji['tanggal']?.toString());
    final tanggal = '${hari.isEmpty ? '' : '$hari, '}${janji['tanggal'] ?? '-'}';
    final kode = kodeJanji(janji);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.dokter.withAlpha(28),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded,
                  size: 32, color: AppColors.dokter),
            ),
            const SizedBox(height: 12),
            Text(
              baru ? 'Janji temu berhasil!' : 'Bukti janji temu',
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                  letterSpacing: -0.3),
            ),
            const SizedBox(height: 4),
            const Text(
              'Tunjukkan QR ini kepada petugas saat tiba di klinik.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, height: 1.35),
            ),
            const SizedBox(height: 18),

            // ---------- struk ----------
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                children: [
                  const Text('KLINIK SEHAT',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2,
                          color: AppColors.ink)),
                  const SizedBox(height: 2),
                  const Text('Bukti Janji Temu',
                      style: TextStyle(fontSize: 12.5, color: AppColors.muted)),
                  const SizedBox(height: 14),
                  _garisPutus(),
                  const SizedBox(height: 8),
                  _baris('Kode', kode, tebal: true),
                  _baris('Pasien', Db.nama('pasien', janji['pasien_id'])),
                  _baris('Dokter', Db.nama('dokter', janji['dokter_id'])),
                  if (dok != null)
                    _baris('Spesialis', (dok['spesialis'] ?? '').toString()),
                  _baris('Tanggal', tanggal),
                  _baris('Jam', (janji['jam'] ?? '').toString()),
                  _baris('Keluhan', (janji['keluhan'] ?? '').toString()),
                  _baris('Dibuat', _waktuDibuat(janji)),
                  const SizedBox(height: 8),
                  _garisPutus(),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: QrImageView(
                      data: _dataQr(janji),
                      version: QrVersions.auto,
                      size: 190,
                      backgroundColor: Colors.white,
                      eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.square, color: AppColors.ink),
                      dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: AppColors.ink),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(kode,
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 3,
                          color: AppColors.text)),
                  const SizedBox(height: 4),
                  const Text(
                    'Datang 10 menit sebelum jam kunjungan.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.copy, size: 18),
                    label: const Text('Salin kode'),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: kode));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Kode disalin')));
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Selesai'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
