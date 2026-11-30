import 'package:flutter/material.dart';

/// Fungsi bantu untuk jadwal praktik dokter dan tanggal.

const namaHari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

/// Daftar hari praktik dokter, mis. ['Senin', 'Rabu'].
List<String> hariDokter(Map<String, dynamic> d) => (d['hari'] ?? '')
    .toString()
    .split(',')
    .map((e) => e.trim())
    .where((e) => e.isNotEmpty)
    .toList();

/// Hari praktik dalam bentuk angka DateTime.weekday (1 = Senin ... 7 = Minggu).
Set<int> weekdayDokter(Map<String, dynamic> d) => hariDokter(d)
    .map((h) => namaHari.indexOf(h) + 1)
    .where((i) => i > 0)
    .toSet();

/// Jam praktik, mis. "08:00–12:00". Kosong jika belum diisi.
String jamDokter(Map<String, dynamic> d) {
  final m = (d['jam_mulai'] ?? '').toString();
  final s = (d['jam_selesai'] ?? '').toString();
  if (m.isEmpty || s.isEmpty) return '';
  return '$m–$s';
}

/// Ringkasan jadwal satu baris, mis. "Senin, Rabu • 08:00–12:00".
String ringkasJadwal(Map<String, dynamic> d) {
  final h = hariDokter(d);
  final j = jamDokter(d);
  if (h.isEmpty && j.isEmpty) {
    final lama = (d['jadwal'] ?? '').toString(); // data versi lama
    return lama.isEmpty ? 'Jadwal belum diisi' : lama;
  }
  return '${h.join(', ')}${j.isEmpty ? '' : ' • $j'}';
}

String formatJam(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

TimeOfDay? parseJam(String? s) {
  if (s == null || !s.contains(':')) return null;
  final p = s.split(':');
  final h = int.tryParse(p[0]);
  final m = int.tryParse(p[1]);
  if (h == null || m == null) return null;
  return TimeOfDay(hour: h, minute: m);
}

String tanggalStr(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String hariIniStr() => tanggalStr(DateTime.now());

/// Hari dalam bahasa Indonesia dari teks tanggal "yyyy-MM-dd".
String namaHariDari(String? tanggal) {
  final d = DateTime.tryParse(tanggal ?? '');
  return d == null ? '' : namaHari[d.weekday - 1];
}

/// Tanggal terdekat (mulai hari ini) yang jatuh pada hari praktik.
DateTime tanggalAwal(Set<int> weekdays) {
  var d = DateTime.now();
  if (weekdays.isEmpty) return d;
  for (var i = 0; i < 14; i++) {
    if (weekdays.contains(d.weekday)) return d;
    d = d.add(const Duration(days: 1));
  }
  return DateTime.now();
}
