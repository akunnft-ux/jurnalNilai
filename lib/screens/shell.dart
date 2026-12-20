import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/sesi.dart';
import '../core/tema.dart';
import 'beranda_tab.dart';
import 'input_nilai.dart';
import 'layar_a_tahun.dart';
import 'layar_b_semester.dart';
import 'pengaturan_tab.dart';
import 'siswa_tab.dart';

/// Shell utama dengan bottom navigation 5 posisi (PRD bagian 6.2).
/// Fase 2: chip sesi di header + bottom sheet ganti tahun/semester sudah aktif;
/// isi tab masih placeholder (diisi pada fase 3-5).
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

  void _gantiSesi(BuildContext context) {
    final sesi = context.read<Sesi>();
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Text(
              sesi.aktif ? sesi.labelSesi : 'Belum ada sesi',
              style: const TextStyle(fontWeight: FontWeight.w600, color: Tema.teksSekunder),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.calendar_month_rounded, color: Tema.unguUtama),
              title: const Text('Ganti Tahun Ajaran'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LayarATahun()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.event_rounded, color: Tema.unguUtama),
              title: const Text('Ganti Semester'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LayarBSemester(
                      tahunAjaran: <String, Object?>{
                        'id': sesi.tahunAjaranId,
                        'nama': sesi.tahunAjaranNama,
                      },
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sesi = context.watch<Sesi>();
    return Scaffold(
      body: LatarLayar(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _headerSesi(context, sesi),
              Expanded(
                child: IndexedStack(
                  index: _index,
                  children: const [
                    BerandaTab(),
                    SiswaTab(),
                    _TabPlaceholder(nama: 'Laporan'),
                    PengaturanTab(),
                  ],
                ),
              ),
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
            _NavButton(spec: _tabs[0], dipilih: _index == 0, onTap: () => setState(() => _index = 0)),
            _NavButton(spec: _tabs[1], dipilih: _index == 1, onTap: () => setState(() => _index = 1)),
            const Expanded(child: SizedBox()), // celah untuk FAB
            _NavButton(spec: _tabs[2], dipilih: _index == 2, onTap: () => setState(() => _index = 2)),
            _NavButton(spec: _tabs[3], dipilih: _index == 3, onTap: () => setState(() => _index = 3)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const InputNilai()),
          );
        },
        shape: const CircleBorder(),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  Widget _headerSesi(BuildContext context, Sesi sesi) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Center(
        child: InkWell(
          onTap: () => _gantiSesi(context),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Tema.unguMuda,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.tune_rounded, size: 16, color: Tema.unguUtama),
                const SizedBox(width: 6),
                Text(
                  sesi.aktif ? sesi.labelSesi : 'Pilih sesi',
                  style: const TextStyle(
                    color: Tema.unguUtama,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const Icon(Icons.expand_more_rounded, size: 18, color: Tema.unguUtama),
              ],
            ),
          ),
        ),
      ),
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
