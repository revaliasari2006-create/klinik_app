import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../database/db.dart';
import '../services/auth_service.dart';
import '../tables/dokter_table.dart';
import '../tables/janji_table.dart';
import '../tables/pasien_table.dart';
import '../theme/app_theme.dart';
import 'admin_beranda_page.dart';
import 'pasien_beranda_page.dart';
import 'pasien_pages.dart';

/// Satu tab pada menu bawah.
class _TabItem {
  final String label, title;
  final IconData icon, selectedIcon;
  final Widget Function(VoidCallback onChanged, Map<String, dynamic>? open)
      page;

  _TabItem(this.label, this.title, this.icon, this.selectedIcon, this.page);
}

/// Kotak ringkasan di header (tidak tampil di tab Beranda).
class _Stat {
  final String label;
  final int Function() count;
  final int tab; // tab yang dibuka saat diketuk
  _Stat(this.label, this.count, this.tab);
}

class HomePage extends StatefulWidget {
  final VoidCallback onLogout;
  const HomePage({super.key, required this.onLogout});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;

  /// Jika tidak null, tab tujuan langsung membuka formulir tambah
  /// (dengan isian awal dari map ini).
  Map<String, dynamic>? _open;

  void _segarkan() => setState(() {});

  void _goto(int tab, {Map<String, dynamic>? open}) => setState(() {
        _tab = tab;
        _open = open;
      });

  /// Menu yang tampil tergantung peran.
  List<_TabItem> _tabs() {
    if (AuthService.isAdmin) {
      return [
        _TabItem('Beranda', 'Beranda Admin', Icons.home_outlined, Icons.home,
            (cb, open) => AdminBerandaPage(onGoto: _goto)),
        _TabItem(
            'Janji Temu',
            'Janji Temu',
            Icons.event_note_outlined,
            Icons.event_note,
            (cb, open) => JanjiPage(onChanged: cb, autoOpen: open)),
        _TabItem(
            'Pasien',
            'Pasien',
            Icons.personal_injury_outlined,
            Icons.personal_injury,
            (cb, open) => PasienPage(onChanged: cb, autoOpen: open)),
        _TabItem(
            'Dokter',
            'Dokter dan Jadwal',
            Icons.medical_services_outlined,
            Icons.medical_services,
            (cb, open) => DokterPage(onChanged: cb, autoOpen: open)),
      ];
    }
    return [
      _TabItem('Beranda', 'Beranda', Icons.home_outlined, Icons.home,
          (cb, open) => PasienBerandaPage(onGoto: _goto)),
      _TabItem(
          'Janji Saya',
          'Janji Saya',
          Icons.event_note_outlined,
          Icons.event_note,
          (cb, open) => JanjiSayaPage(onChanged: cb, autoOpen: open)),
      _TabItem('Profil', 'Profil Saya', Icons.person_outline, Icons.person,
          (cb, open) => ProfilSayaPage(onChanged: cb)),
    ];
  }

  List<_Stat> _stats() {
    if (AuthService.isAdmin) {
      return [
        _Stat('Janji Temu', () => Db.all('janji').length, 1),
        _Stat('Pasien', () => Db.all('pasien').length, 2),
        _Stat('Dokter', () => Db.all('dokter').length, 3),
      ];
    }
    return [
      _Stat(
          'Janji Saya',
          () => Db.all('janji')
              .where((j) => j['pasien_id'] == AuthService.pasienId)
              .length,
          1),
      _Stat('Dokter', () => Db.all('dokter').length, 0),
    ];
  }

  Future<void> _keluar() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Keluar dari akun?'),
        content: const Text('Anda perlu masuk lagi untuk mengakses data.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(90, 44)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Keluar')),
        ],
      ),
    );
    if (ok != true) return;
    await AuthService.logout();
    widget.onLogout();
  }

  Widget _statBox(_Stat st) {
    final aktif = st.tab == _tab;
    return Expanded(
      child: GestureDetector(
        onTap: () => _goto(st.tab),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: aktif ? Colors.white : Colors.white.withAlpha(30),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${st.count()}',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: aktif ? AppColors.ink : Colors.white,
                ),
              ),
              Text(
                st.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: aktif ? AppColors.muted : Colors.white.withAlpha(200),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(List<_TabItem> tabs, String nama) {
    final stats = _stats();
    final tampilStat = _tab != 0; // di Beranda, ringkasan ada di halamannya
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: AppTheme.headerGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 12, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text('Halo,',
                                style: TextStyle(
                                    color: Colors.white.withAlpha(190),
                                    fontSize: 13)),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.white.withAlpha(40),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                AuthService.isAdmin ? 'Admin' : 'Pasien',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Keluar',
                    onPressed: _keluar,
                    style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withAlpha(30)),
                    icon: const Icon(Icons.logout, color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  tabs[_tab].title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              if (tampilStat) ...[
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Row(
                    children: [
                      for (var k = 0; k < stats.length; k++) ...[
                        if (k > 0) const SizedBox(width: 8),
                        _statBox(stats[k]),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nama = AuthService.currentUser?['nama'] ?? '';
    final tabs = _tabs();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Column(
          children: [
            _header(tabs, nama),
            // key berubah saat ganti tab, sehingga halaman selalu dimuat ulang
            Expanded(
              child: KeyedSubtree(
                key: ValueKey(_tab),
                child: tabs[_tab].page(_segarkan, _open),
              ),
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => _goto(i),
          destinations: [
            for (final t in tabs)
              NavigationDestination(
                icon: Icon(t.icon),
                selectedIcon: Icon(t.selectedIcon),
                label: t.label,
              ),
          ],
        ),
      ),
    );
  }
}
