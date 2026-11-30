import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Penyimpanan data sederhana (JSON) yang meniru tabel database.
class Db {
  static late SharedPreferences _p;

  static Future<void> init() async => _p = await SharedPreferences.getInstance();

  static SharedPreferences get prefs => _p;

  static List<Map<String, dynamic>> all(String table) {
    final s = _p.getString(table);
    if (s == null) return [];
    return (jsonDecode(s) as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static Future<void> _save(String table, List rows) =>
      _p.setString(table, jsonEncode(rows));

  // CREATE
  static Future<void> insert(String table, Map<String, dynamic> row) async {
    final rows = all(table);
    row['id'] = DateTime.now().microsecondsSinceEpoch;
    rows.add(row);
    await _save(table, rows);
  }

  // UPDATE
  static Future<void> update(String table, Map<String, dynamic> row) async {
    final rows = all(table);
    final i = rows.indexWhere((r) => r['id'] == row['id']);
    if (i >= 0) rows[i] = row;
    await _save(table, rows);
  }

  // DELETE
  static Future<void> delete(String table, int id) async {
    final rows = all(table)..removeWhere((r) => r['id'] == id);
    await _save(table, rows);
  }

  /// Ambil kolom 'nama' dari sebuah baris berdasarkan id.
  static String nama(String table, dynamic id) {
    for (final r in all(table)) {
      if (r['id'] == id) return r['nama'] ?? '-';
    }
    return '(data dihapus)';
  }
}
