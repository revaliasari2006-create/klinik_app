import 'package:flutter/material.dart';

import '../database/db.dart';
import '../models/jadwal.dart';
import '../models/table_spec.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

/// Halaman CRUD generik, dipakai oleh semua tabel dan semua peran.
class CrudPage extends StatefulWidget {
  final TableSpec spec;
  final VoidCallback? onChanged; // dipanggil setelah data berubah

  // --- pengaturan per peran ---
  final bool Function(Map<String, dynamic>)? filter; // baris yang ditampilkan
  final bool canAdd, canEdit, canDelete, showSearch;
  final Set<String> hiddenFields; // kolom yang tidak muncul di formulir
  final Map<String, dynamic> preset; // nilai otomatis untuk data baru
  final String Function(Map<String, dynamic>)? headBuilder;
  final String Function(Map<String, dynamic>)? subBuilder;
  final String? editTitle;
  final Map<String, dynamic>? autoOpen; // buka formulir tambah otomatis

  /// Dipanggil setelah data BARU berhasil disimpan (mis. untuk menampilkan bukti).
  final Future<void> Function(BuildContext, Map<String, dynamic>)? onCreated;

  /// Widget tambahan di bawah isi kartu (mis. tombol "Lihat bukti").
  final Widget Function(BuildContext, Map<String, dynamic>)? cardFooter;

  const CrudPage({
    super.key,
    required this.spec,
    this.onChanged,
    this.filter,
    this.canAdd = true,
    this.canEdit = true,
    this.canDelete = true,
    this.showSearch = true,
    this.hiddenFields = const {},
    this.preset = const {},
    this.headBuilder,
    this.subBuilder,
    this.editTitle,
    this.autoOpen,
    this.onCreated,
    this.cardFooter,
  });

  @override
  State<CrudPage> createState() => _CrudPageState();
}

class _CrudPageState extends State<CrudPage> {
  TableSpec get s => widget.spec;
  String _cari = '';

  @override
  void initState() {
    super.initState();
    if (widget.autoOpen != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _form(null, widget.autoOpen);
      });
    }
  }

  List<Field> get _fieldTampil =>
      s.fields.where((f) => !widget.hiddenFields.contains(f.key)).toList();

  String _head(Map<String, dynamic> r) => (widget.headBuilder ?? s.head)(r);
  String _sub(Map<String, dynamic> r) => (widget.subBuilder ?? s.sub)(r);

  void _snack(String msg) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(msg)));

  void _berubah() {
    setState(() {});
    widget.onChanged?.call();
  }

  // ---------- CREATE & UPDATE ----------
  Future<void> _form([
    Map<String, dynamic>? data,
    Map<String, dynamic>? awal,
  ]) async {
    final isEdit = data != null;
    final nilai = <String, dynamic>{
      if (!isEdit) ...widget.preset,
      if (!isEdit && awal != null) ...awal,
      ...?data,
    };
    final formKey = GlobalKey<FormState>();
    String? galat; // pesan error dari validasi tabel

    // tabel referensi harus ada isinya dulu
    for (final f in _fieldTampil.where((f) => f.kind == Kind.ref)) {
      if (Db.all(f.refTable!).isEmpty) {
        _snack(AuthService.isAdmin
            ? 'Isi data ${f.refTable} dulu sebelum membuat ${s.singular}.'
            : 'Data ${f.refTable} belum tersedia. Hubungi admin klinik.');
        return;
      }
    }

    final judulForm = isEdit
        ? (widget.editTitle ?? 'Ubah ${s.singular}')
        : 'Tambah ${s.singular}';

    final simpan = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 0, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judulForm,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 16),
                for (final f in _fieldTampil)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _input(ctx, f, nilai,
                        (g) => setSheet(() => galat = g)),
                  ),
                if (galat != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withAlpha(24),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.error_outline,
                            size: 18, color: AppColors.danger),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            galat!,
                            style: const TextStyle(
                                color: AppColors.danger,
                                fontSize: 13.5,
                                height: 1.35),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        style:
                            FilledButton.styleFrom(backgroundColor: s.color),
                        onPressed: () {
                          if (!formKey.currentState!.validate()) return;
                          final g = s.validasi?.call(nilai);
                          if (g != null) {
                            setSheet(() => galat = g);
                          } else {
                            Navigator.pop(ctx, true);
                          }
                        },
                        child: const Text('Simpan'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );

    if (simpan != true) return;
    if (isEdit) {
      await Db.update(s.table, nilai);
      _snack('${s.title} berhasil diubah');
    } else {
      await Db.insert(s.table, nilai);
      _snack('${s.title} berhasil ditambahkan');
      _berubah();
      if (mounted && widget.onCreated != null) {
        await widget.onCreated!(context, Map<String, dynamic>.from(nilai));
      }
      return;
    }
    _berubah();
  }

  Widget _input(
    BuildContext ctx,
    Field f,
    Map<String, dynamic> nilai,
    void Function(String?) setGalat,
  ) {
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
          decoration: AppTheme.deco(f.label),
          borderRadius: BorderRadius.circular(14),
          items: [
            for (final o in opsi)
              DropdownMenuItem(
                value: o['id'] as int,
                child: Text(
                  f.refLabel != null ? f.refLabel!(o) : (o['nama'] ?? ''),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          validator: wajib,
          onChanged: (v) => nilai[f.key] = v,
        );
      case Kind.date:
        final c = TextEditingController(text: nilai[f.key]?.toString() ?? '');
        return TextFormField(
          controller: c,
          readOnly: true,
          decoration: AppTheme.deco(f.label,
              suffix: const Icon(Icons.calendar_today_outlined, size: 20)),
          validator: wajib,
          onTap: () async {
            // tanggal mengikuti hari praktik dokter yang dipilih
            var hariOk = <int>{};
            if (f.dependsOn != null) {
              final rel = s.fields.firstWhere((x) => x.key == f.dependsOn);
              Map<String, dynamic>? dok;
              for (final r in Db.all(rel.refTable!)) {
                if (r['id'] == nilai[rel.key]) dok = r;
              }
              if (dok == null) {
                setGalat('Pilih ${rel.label.toLowerCase()} terlebih dahulu.');
                return;
              }
              hariOk = weekdayDokter(dok);
              setGalat(null);
            }
            final lama = DateTime.tryParse(c.text);
            final awal = (lama != null &&
                    (hariOk.isEmpty || hariOk.contains(lama.weekday)))
                ? lama
                : tanggalAwal(hariOk);
            final d = await showDatePicker(
              context: ctx,
              initialDate: awal,
              firstDate: DateTime(2020),
              lastDate: DateTime(2100),
              selectableDayPredicate:
                  hariOk.isEmpty ? null : (x) => hariOk.contains(x.weekday),
            );
            if (d != null) {
              final t = tanggalStr(d);
              c.text = t;
              nilai[f.key] = t;
            }
          },
        );
      case Kind.time:
        final ct = TextEditingController(text: nilai[f.key]?.toString() ?? '');
        return TextFormField(
          controller: ct,
          readOnly: true,
          decoration: AppTheme.deco(f.label,
              suffix: const Icon(Icons.schedule, size: 20)),
          validator: wajib,
          onTap: () async {
            final t = await showTimePicker(
              context: ctx,
              initialTime:
                  parseJam(ct.text) ?? const TimeOfDay(hour: 8, minute: 0),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(alwaysUse24HourFormat: true),
                child: child!,
              ),
            );
            if (t != null) {
              final teks = formatJam(t);
              ct.text = teks;
              nilai[f.key] = teks;
            }
          },
        );
      case Kind.days:
        return FormField<String>(
          initialValue: (nilai[f.key] ?? '').toString(),
          validator: (v) =>
              (v == null || v.isEmpty) ? 'Pilih minimal satu hari' : null,
          builder: (state) {
            final dipilih = (state.value ?? '')
                .split(',')
                .where((e) => e.isNotEmpty)
                .toSet();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  f.label,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final h in namaHari)
                      FilterChip(
                        label: Text(h),
                        selected: dipilih.contains(h),
                        selectedColor: s.color.withAlpha(40),
                        checkmarkColor: s.color,
                        side: const BorderSide(color: AppColors.line),
                        onSelected: (on) {
                          final baru = Set<String>.from(dipilih);
                          if (on) {
                            baru.add(h);
                          } else {
                            baru.remove(h);
                          }
                          final teks = namaHari.where(baru.contains).join(',');
                          nilai[f.key] = teks;
                          state.didChange(teks);
                        },
                      ),
                  ],
                ),
                if (state.hasError)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      state.errorText!,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.danger),
                    ),
                  ),
              ],
            );
          },
        );
      default:
        return TextFormField(
          initialValue: nilai[f.key]?.toString() ?? '',
          keyboardType:
              f.kind == Kind.number ? TextInputType.number : TextInputType.text,
          decoration: AppTheme.deco(f.label),
          validator: wajib,
          onChanged: (v) => nilai[f.key] = v,
        );
    }
  }

  // ---------- DELETE ----------
  Future<void> _hapus(Map<String, dynamic> row) async {
    final blokir = s.blokirHapus?.call(row);
    if (blokir != null) {
      _snack(blokir);
      return;
    }
    // jangan hapus kalau masih dipakai di tabel janji temu
    if (s.usedAs != null &&
        Db.all('janji').any((j) => j[s.usedAs] == row['id'])) {
      _snack('Tidak bisa dihapus: masih dipakai di data janji temu.');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Hapus ${s.singular}?'),
        content: Text(_head(row)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.danger,
                  minimumSize: const Size(90, 44)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true) return;
    await Db.delete(s.table, row['id'] as int);
    _snack('${s.title} dihapus');
    _berubah();
  }

  // ---------- TAMPILAN ----------
  String _inisial(String teks) {
    final bagian =
        teks.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (bagian.isEmpty) return '?';
    if (bagian.length == 1) return bagian[0][0].toUpperCase();
    return (bagian[0][0] + bagian[1][0]).toUpperCase();
  }

  Widget? _aksi(Map<String, dynamic> r) {
    if (widget.canEdit && !widget.canDelete) {
      return IconButton(
        tooltip: 'Ubah',
        icon: const Icon(Icons.edit_outlined, color: AppColors.muted),
        onPressed: () => _form(r),
      );
    }
    if (!widget.canEdit && !widget.canDelete) return null;
    return PopupMenuButton<String>(
      tooltip: 'Menu',
      icon: const Icon(Icons.more_vert, color: AppColors.muted),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onSelected: (v) => v == 'ubah' ? _form(r) : _hapus(r),
      itemBuilder: (_) => [
        if (widget.canEdit)
          const PopupMenuItem(
            value: 'ubah',
            child: Row(children: [
              Icon(Icons.edit_outlined, size: 20),
              SizedBox(width: 10),
              Text('Ubah'),
            ]),
          ),
        if (widget.canDelete)
          const PopupMenuItem(
            value: 'hapus',
            child: Row(children: [
              Icon(Icons.delete_outline, size: 20, color: AppColors.danger),
              SizedBox(width: 10),
              Text('Hapus', style: TextStyle(color: AppColors.danger)),
            ]),
          ),
      ],
    );
  }

  Widget _kartu(Map<String, dynamic> r) {
    final judul = _head(r);
    final aksi = _aksi(r);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(14, 14, aksi == null ? 14 : 4, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: s.color.withAlpha(28),
                borderRadius: BorderRadius.circular(16),
              ),
              child: s.useInitials
                  ? Text(
                      _inisial(judul),
                      style: TextStyle(
                        color: s.color,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    )
                  : Icon(s.icon, color: s.color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    judul,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (final baris in _sub(r).split('\n'))
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        baris,
                        style: const TextStyle(
                            fontSize: 13.5, color: AppColors.muted),
                      ),
                    ),
                  if (widget.cardFooter != null) widget.cardFooter!(context, r),
                ],
              ),
            ),
            if (aksi != null) aksi,
          ],
        ),
      ),
    );
  }

  Widget _kosong() {
    final mencari = _cari.isNotEmpty;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: s.color.withAlpha(24),
                shape: BoxShape.circle,
              ),
              child: Icon(mencari ? Icons.search_off : s.icon,
                  size: 34, color: s.color),
            ),
            const SizedBox(height: 16),
            Text(
              mencari ? 'Tidak ada hasil' : 'Belum ada data ${s.singular}',
              style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text),
            ),
            const SizedBox(height: 6),
            Text(
              mencari
                  ? 'Tidak ada ${s.singular} yang cocok dengan "$_cari".'
                  : (widget.canAdd
                      ? 'Ketuk tombol Tambah di bawah untuk menambahkan ${s.singular} pertama.'
                      : 'Data ${s.singular} belum tersedia.'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = Db.all(s.table)
        .where((r) => widget.filter == null || widget.filter!(r))
        .where((r) {
      final teks = '${_head(r)} ${_sub(r)}'.toLowerCase();
      return teks.contains(_cari.toLowerCase());
    }).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: widget.canAdd
          ? FloatingActionButton.extended(
              onPressed: () => _form(),
              backgroundColor: s.color,
              foregroundColor: Colors.white,
              elevation: 2,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18)),
              icon: const Icon(Icons.add),
              label: Text('Tambah ${s.singular}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            )
          : null,
      body: Column(
        children: [
          if (widget.showSearch)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                decoration: AppTheme.deco(
                  '',
                  hint: 'Cari ${s.singular}',
                  icon: Icons.search,
                ).copyWith(
                  fillColor: Colors.white,
                  enabledBorder: AppTheme.border(AppColors.line),
                ),
                onChanged: (v) => setState(() => _cari = v),
              ),
            ),
          Expanded(
            child: data.isEmpty
                ? _kosong()
                : ListView.builder(
                    padding: EdgeInsets.fromLTRB(
                        16, widget.showSearch ? 4 : 16, 16, widget.canAdd ? 96 : 16),
                    itemCount: data.length,
                    itemBuilder: (_, i) => _kartu(data[i]),
                  ),
          ),
        ],
      ),
    );
  }
}
