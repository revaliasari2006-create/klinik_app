import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ======================================================
//  APLIKASI KLINIK (CRUD) - 3 tabel: Pasien, Dokter, Janji Temu
//  Penyimpanan: shared_preferences (JSON) -> jalan di FlutLab
// ======================================================

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Db.init();
  runApp(const KlinikApp());
}

// ---------------- DATABASE SEDERHANA ----------------
class Db {
  static late SharedPreferences _p;
  static Future<void> init() async =>
      _p = await SharedPreferences.getInstance();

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

  static String nama(String table, dynamic id) {
    for (final r in all(table)) {
      if (r['id'] == id) return r['nama'] ?? '-';
    }
    return '(data dihapus)';
  }
}

// ---------------- DEFINISI TABEL ----------------
enum Kind { text, number, date, ref }

class Field {
  final String key, label;
  final Kind kind;
  final String? refTable; // untuk kind == ref
  const Field(this.key, this.label, {this.kind = Kind.text, this.refTable});
}

class TableSpec {
  final String table, title, singular;
  final IconData icon;
  final List<Field> fields;
  final String Function(Map<String, dynamic>) head, sub;
  final String? usedAs; // nama kolom di tabel janji yang merujuk tabel ini
  const TableSpec(this.table, this.title, this.singular, this.icon, this.fields,
      this.head, this.sub,
      {this.usedAs});
}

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
  (r) => '${r['umur']} tahun • ${r['telepon']}\n${r['alamat']}',
  usedAs: 'pasien_id',
);

final dokterSpec = TableSpec(
  'dokter',
  'Dokter',
  'dokter',
  Icons.medical_services_outlined,
  const [
    Field('nama', 'Nama dokter'),
    Field('spesialis', 'Spesialis'),
    Field('jadwal', 'Jadwal praktik (mis. Senin-Rabu 08.00-12.00)'),
  ],
  (r) => r['nama'] ?? '',
  (r) => '${r['spesialis']}\n${r['jadwal']}',
  usedAs: 'dokter_id',
);

final janjiSpec = TableSpec(
  'janji',
  'Janji Temu',
  'janji temu',
  Icons.event_note_outlined,
  const [
    Field('pasien_id', 'Pasien', kind: Kind.ref, refTable: 'pasien'),
    Field('dokter_id', 'Dokter', kind: Kind.ref, refTable: 'dokter'),
    Field('tanggal', 'Tanggal kunjungan', kind: Kind.date),
    Field('keluhan', 'Keluhan'),
  ],
  (r) =>
      '${Db.nama('pasien', r['pasien_id'])}  ke  ${Db.nama('dokter', r['dokter_id'])}',
  (r) => '${r['tanggal']}\nKeluhan: ${r['keluhan']}',
);

// ---------------- APLIKASI ----------------
class KlinikApp extends StatelessWidget {
  const KlinikApp({super.key});

  @override
  Widget build(BuildContext context) {
    const hijau = Color(0xFF0F766E);
    return MaterialApp(
      title: 'Klinik Sehat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: hijau),
        scaffoldBackgroundColor: const Color(0xFFF5F8F7),
        appBarTheme: const AppBarTheme(
          backgroundColor: hijau,
          foregroundColor: Colors.white,
        ),
        inputDecorationTheme:
            const InputDecorationTheme(border: OutlineInputBorder()),
      ),
      home: const Home(),
    );
  }
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int _tab = 0;
  final _specs = [janjiSpec, pasienSpec, dokterSpec];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // key berubah saat ganti tab, sehingga daftar selalu dimuat ulang
      body: CrudPage(key: ValueKey(_tab), spec: _specs[_tab]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          for (final s in _specs)
            NavigationDestination(icon: Icon(s.icon), label: s.title),
        ],
      ),
    );
  }
}

// ---------------- HALAMAN CRUD GENERIK ----------------
class CrudPage extends StatefulWidget {
  final TableSpec spec;
  const CrudPage({super.key, required this.spec});
  @override
  State<CrudPage> createState() => _CrudPageState();
}

class _CrudPageState extends State<CrudPage> {
  TableSpec get s => widget.spec;
  String _cari = '';

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _form([Map<String, dynamic>? data]) async {
    final isEdit = data != null;
    final nilai = Map<String, dynamic>.from(data ?? {});
    final formKey = GlobalKey<FormState>();

    // tabel referensi harus ada isinya dulu
    for (final f in s.fields.where((f) => f.kind == Kind.ref)) {
      if (Db.all(f.refTable!).isEmpty) {
        _snack('Isi data ${f.refTable} dulu sebelum membuat ${s.singular}.');
        return;
      }
    }

    final simpan = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEdit ? 'Ubah ${s.singular}' : 'Tambah ${s.singular}'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final f in s.fields)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: _input(ctx, f, nilai),
                ),
            ]),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (simpan != true) return;
    if (isEdit) {
      await Db.update(s.table, nilai);
      _snack('${s.title} berhasil diubah');
    } else {
      await Db.insert(s.table, nilai);
      _snack('${s.title} berhasil ditambahkan');
    }
    setState(() {});
  }

  Widget _input(BuildContext ctx, Field f, Map<String, dynamic> nilai) {
    String? wajib(Object? v) => (v == null || v.toString().trim().isEmpty)
        ? '${f.label} wajib diisi'
        : null;

    switch (f.kind) {
      case Kind.ref:
        final opsi = Db.all(f.refTable!);
        final ada = opsi.any((o) => o['id'] == nilai[f.key]);
        return DropdownButtonFormField<int>(
          value: ada ? nilai[f.key] as int : null,
          isExpanded: true,
          decoration: InputDecoration(labelText: f.label),
          items: [
            for (final o in opsi)
              DropdownMenuItem(
                  value: o['id'] as int, child: Text(o['nama'] ?? '')),
          ],
          validator: wajib,
          onChanged: (v) => nilai[f.key] = v,
        );
      case Kind.date:
        final c = TextEditingController(text: nilai[f.key]?.toString() ?? '');
        return TextFormField(
          controller: c,
          readOnly: true,
          decoration: InputDecoration(
            labelText: f.label,
            suffixIcon: const Icon(Icons.calendar_today_outlined),
          ),
          validator: wajib,
          onTap: () async {
            final d = await showDatePicker(
              context: ctx,
              initialDate: DateTime.now(),
              firstDate: DateTime(2020),
              lastDate: DateTime(2100),
            );
            if (d != null) {
              final t =
                  '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
              c.text = t;
              nilai[f.key] = t;
            }
          },
        );
      default:
        return TextFormField(
          initialValue: nilai[f.key]?.toString() ?? '',
          keyboardType:
              f.kind == Kind.number ? TextInputType.number : TextInputType.text,
          decoration: InputDecoration(labelText: f.label),
          validator: wajib,
          onChanged: (v) => nilai[f.key] = v,
        );
    }
  }

  Future<void> _hapus(Map<String, dynamic> row) async {
    // jangan hapus kalau masih dipakai di tabel janji temu
    if (s.usedAs != null &&
        Db.all('janji').any((j) => j[s.usedAs] == row['id'])) {
      _snack('Tidak bisa dihapus: masih dipakai di data janji temu.');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Hapus ${s.singular}?'),
        content: Text(s.head(row)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true) return;
    await Db.delete(s.table, row['id'] as int);
    _snack('${s.title} dihapus');
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final data = Db.all(s.table).where((r) {
      final teks = '${s.head(r)} ${s.sub(r)}'.toLowerCase();
      return teks.contains(_cari.toLowerCase());
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text('Klinik Sehat  |  ${s.title}')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _form(),
        icon: const Icon(Icons.add),
        label: Text('Tambah ${s.singular}'),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Cari ${s.singular}',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
            ),
            onChanged: (v) => setState(() => _cari = v),
          ),
        ),
        Expanded(
          child: data.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _cari.isEmpty
                          ? 'Belum ada data ${s.singular}.\nKetuk tombol Tambah untuk mulai.'
                          : 'Tidak ada hasil untuk "$_cari".',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 90),
                  itemCount: data.length,
                  itemBuilder: (_, i) {
                    final r = data[i];
                    return Card(
                      elevation: 0,
                      color: Colors.white,
                      child: ListTile(
                        leading: CircleAvatar(child: Icon(s.icon)),
                        title: Text(s.head(r),
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(s.sub(r)),
                        isThreeLine: true,
                        trailing:
                            Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                            tooltip: 'Ubah',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _form(r),
                          ),
                          IconButton(
                            tooltip: 'Hapus',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _hapus(r),
                          ),
                        ]),
                      ),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}
