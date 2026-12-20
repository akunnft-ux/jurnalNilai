import 'package:flutter/material.dart';

import '../core/tema.dart';
import 'backup_restore.dart';
import 'kelola_mapel.dart';

/// Tab Pengaturan (PRD bagian 6.8).
/// Fase 3: Kelola Mapel aktif. Kelola Tahun Ajaran, Backup & Restore, dan
/// Tentang diisi pada fase berikutnya.
class PengaturanTab extends StatelessWidget {
  const PengaturanTab({super.key});

  void _segera(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Segera hadir pada fase berikutnya')),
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
                onTap: () => _segera(context),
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
                icon: Icons.info_outline_rounded,
                warna: Tema.teksSekunder,
                title: 'Tentang',
                subtitle: 'Nilai Siswa',
                onTap: () => _segera(context),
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
