import 'package:flutter/material.dart';

import '../core/tema.dart';

/// Shell utama dengan bottom navigation 5 posisi (PRD bagian 6.2).
/// Versi Fase 0: kerangka kosong — tab dan chip sesi diisi pada fase berikutnya.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;

  static const _tabs = [
    _TabSpec(icon: Icons.home_outlined, selectedIcon: Icons.home_rounded, label: 'Beranda'),
    _TabSpec(icon: Icons.people_outline_rounded, selectedIcon: Icons.people_rounded, label: 'Siswa'),
    _TabSpec(icon: Icons.summarize_outlined, selectedIcon: Icons.summarize_rounded, label: 'Laporan'),
    _TabSpec(icon: Icons.settings_outlined, selectedIcon: Icons.settings_rounded, label: 'Pengaturan'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LatarLayar(
        child: SafeArea(
          child: IndexedStack(
            index: _index,
            children: [
              _TabPlaceholder(nama: 'Beranda'),
              _TabPlaceholder(nama: 'Siswa'),
              _TabPlaceholder(nama: 'Laporan'),
              _TabPlaceholder(nama: 'Pengaturan'),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomAppBar(
        height: 64,
        notchMargin: 8,
        shape: const CircularNotchedRectangle(),
        padding: EdgeInsets.zero,
        child: Row(
          children: [
            _NavButton(
              spec: _tabs[0],
              dipilih: _index == 0,
              onTap: () => setState(() => _index = 0),
            ),
            _NavButton(
              spec: _tabs[1],
              dipilih: _index == 1,
              onTap: () => setState(() => _index = 1),
            ),
            const Expanded(child: SizedBox()), // celah untuk FAB
            _NavButton(
              spec: _tabs[2],
              dipilih: _index == 2,
              onTap: () => setState(() => _index = 2),
            ),
            _NavButton(
              spec: _tabs[3],
              dipilih: _index == 3,
              onTap: () => setState(() => _index = 3),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Fase 4: buka Input Nilai
        },
        shape: const CircleBorder(),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }
}

class _TabSpec {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  const _TabSpec({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}

class _NavButton extends StatelessWidget {
  final _TabSpec spec;
  final bool dipilih;
  final VoidCallback onTap;
  const _NavButton({
    required this.spec,
    required this.onTap,
    required this.dipilih,
  });

  @override
  Widget build(BuildContext context) {
    final warna = dipilih ? Tema.unguUtama : Tema.teksSekunder;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(dipilih ? spec.selectedIcon : spec.icon, color: warna, size: 24),
            const SizedBox(height: 2),
            Text(
              spec.label,
              style: TextStyle(
                fontSize: 11,
                color: warna,
                fontWeight: dipilih ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabPlaceholder extends StatelessWidget {
  final String nama;
  const _TabPlaceholder({required this.nama});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.construction_rounded, size: 48, color: Tema.unguMuda),
          const SizedBox(height: 12),
          Text(
            'Tab $nama',
            style: const TextStyle(color: Tema.teksSekunder, fontSize: 16),
          ),
          const SizedBox(height: 4),
          const Text(
            '(diisi pada fase berikutnya)',
            style: TextStyle(color: Tema.teksSekunder, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
