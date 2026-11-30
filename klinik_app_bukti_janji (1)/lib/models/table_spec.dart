import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Jenis isian: teks, angka, tanggal, relasi (pilih dari tabel lain),
/// hari (pilih beberapa hari), dan jam.
enum Kind { text, number, date, ref, days, time }

/// Satu kolom pada sebuah tabel.
class Field {
  final String key, label;
  final Kind kind;
  final String? refTable; // dipakai jika kind == Kind.ref
  final String Function(Map<String, dynamic>)? refLabel; // teks pilihan relasi
  final String? dependsOn; // untuk tanggal: kunci kolom dokter yang dipilih
  const Field(
    this.key,
    this.label, {
    this.kind = Kind.text,
    this.refTable,
    this.refLabel,
    this.dependsOn,
  });
}

/// Deskripsi sebuah tabel: kolom-kolomnya dan cara menampilkannya.
class TableSpec {
  final String table, title, singular;
  final IconData icon;
  final List<Field> fields;
  final String Function(Map<String, dynamic>) head, sub;
  final String? usedAs; // nama kolom di tabel janji yang merujuk tabel ini
  final Color color; // warna khas tabel
  final bool useInitials; // tampilkan inisial nama pada avatar

  /// Mengembalikan pesan jika baris tidak boleh dihapus, atau null jika boleh.
  final String? Function(Map<String, dynamic>)? blokirHapus;

  /// Pemeriksaan sebelum disimpan. Mengembalikan pesan error, atau null jika benar.
  final String? Function(Map<String, dynamic>)? validasi;

  TableSpec(
    this.table,
    this.title,
    this.singular,
    this.icon,
    this.fields,
    this.head,
    this.sub, {
    this.usedAs,
    this.color = AppColors.primary,
    this.useInitials = true,
    this.blokirHapus,
    this.validasi,
  });
}
