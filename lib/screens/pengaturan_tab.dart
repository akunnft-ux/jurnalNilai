import 'package:flutter/material.dart';

import '../core/pembaruan.dart';
import '../core/tema.dart';
import 'backup_restore.dart';
import 'kelola_mapel.dart';
import 'kelola_tahun_ajaran.dart';
import 'pembaruan_tab.dart';

/// Tab Pengaturan (PRD bagian 6.8).
class PengaturanTab extends StatelessWidget {
  const PengaturanTab({super.key});

  void _tentang(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'Nilai Siswa',
      applicationVersion: versiAplikasi > 0 ? 'v$versiAplikasi' : '1.0.0',
      applicationIcon: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: Tema.unguUtama,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.school_rounded, color: Colors.white),
      ),
      children: const [
        Text('Aplikasi pencatat nilai siswa. Data tersimpan di perangkat (offline).'),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: Text(
            'Pengaturan',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Tema.teks),
          ),
        ),
        KartuLembut(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              _baris(
                icon: Icons.menu_book_rounded,
                warna: Tema.unguUtama,
                title: 'Kelola Mapel',
                subtitle: 'Mapel, kode, warna, dan KKM',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const KelolaMapel()),
                ),
              ),
              const Divider(height: 1),
              _baris(
                icon: Icons.calendar_month_rounded,
                warna: Tema.info,
                title: 'Kelola Tahun Ajaran',
                subtitle: 'Bobot nilai dan hapus tahun',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const KelolaTahunAjaran()),
                ),
              ),
              const Divider(height: 1),
              _baris(
                icon: Icons.backup_rounded,
                warna: Tema.sukses,
                title: 'Backup dan Restore',
                subtitle: 'Simpan dan pulihkan data',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BackupRestore()),
                ),
              ),
              const Divider(height: 1),
              _baris(
                icon: Icons.system_update_rounded,
                warna: Tema.unguUtama,
                title: 'Pembaruan Aplikasi',
                subtitle: 'Periksa versi terbaru',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PembaruanTab()),
                ),
              ),
              const Divider(height: 1),
              _baris(
                icon: Icons.info_outline_rounded,
                warna: Tema.teksSekunder,
                title: 'Tentang',
                subtitle: 'Nilai Siswa',
                onTap: () => _tentang(context),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _baris({
    required IconData icon,
    required Color warna,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: warna.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: warna),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, color: Tema.teks)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: Tema.teksSekunder)),
      trailing: const Icon(Icons.chevron_right_rounded, color: Tema.teksSekunder),
    );
  }
}
