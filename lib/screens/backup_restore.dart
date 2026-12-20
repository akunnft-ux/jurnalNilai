import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import '../core/db.dart';
import '../core/sesi.dart';
import '../core/tema.dart';
import '../data/repo_tahun.dart';
import 'layar_a_tahun.dart';

/// Layar Backup dan Restore (PRD bagian 8).
///
/// Backup: tutup koneksi, salin `nilai_siswa.db` ke berkas sementara, buka lagi,
/// tawarkan Simpan/Bagikan, catat `backup_terakhir`.
/// Restore: pilih berkas, validasi pada salinan sementara read-only, konfirmasi,
/// buat salinan pengaman, timpa berkas, buka lagi, reset sesi, kembali ke Layar A.
class BackupRestore extends StatefulWidget {
  const BackupRestore({super.key});

  @override
  State<BackupRestore> createState() => _BackupRestoreState();
}

class _BackupRestoreState extends State<BackupRestore> {
  String? _backupTerakhir;
  bool _memuat = true;
  bool _sibuk = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final nilai = await RepoTahun.bacaPengaturan(Db.kunciBackupTerakhir);
    if (!mounted) return;
    setState(() {
      _backupTerakhir = nilai;
      _memuat = false;
    });
  }

  void _pesan(String teks) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  String _stempel() {
    final now = DateTime.now();
    String dua(int n) => n.toString().padLeft(2, '0');
    return '${now.year}-${dua(now.month)}-${dua(now.day)}_${dua(now.hour)}${dua(now.minute)}';
  }

  String? _teksTerakhir() {
    final s = _backupTerakhir;
    if (s == null) return null;
    final dt = DateTime.tryParse(s);
    if (dt == null) return null;
    return DateFormat('dd/MM/yyyy HH:mm').format(dt);
  }

  // Menyalin basis data: tutup koneksi, baca berkas, buka lagi (finally).
  Future<Uint8List> _salinBasisData() async {
    await Db.tutup();
    try {
      final dbPath = await Db.path;
      return await File(dbPath).readAsBytes();
    } finally {
      await Db.buka();
    }
  }

  Future<void> _backup() async {
    setState(() => _sibuk = true);
    try {
      final bytes = await _salinBasisData();
      final nama = 'backup_nilai_${_stempel()}.db';
      final dir = await getTemporaryDirectory();
      final tempFile = File('${dir.path}/$nama');
      await tempFile.writeAsBytes(bytes);

      final now = DateTime.now();
      await RepoTahun.tulisPengaturan(Db.kunciBackupTerakhir, now.toIso8601String());

      if (!mounted) return;
      setState(() {
        _backupTerakhir = now.toIso8601String();
        _sibuk = false;
      });
      await _tawarkan(bytes, nama, tempFile.path);
    } catch (e) {
      if (mounted) setState(() => _sibuk = false);
      _pesan('Gagal backup: $e');
    }
  }

  Future<void> _tawarkan(Uint8List bytes, String nama, String tempPath) async {
    if (!mounted) return;
    final aksi = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 14),
            Text(
              nama,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w600, color: Tema.teks),
            ),
            const SizedBox(height: 6),
            ListTile(
              leading: const Icon(Icons.save_alt_rounded, color: Tema.unguUtama),
              title: const Text('Simpan ke perangkat'),
              onTap: () => Navigator.pop(ctx, 'simpan'),
            ),
            ListTile(
              leading: const Icon(Icons.share_rounded, color: Tema.unguUtama),
              title: const Text('Bagikan'),
              onTap: () => Navigator.pop(ctx, 'bagikan'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (aksi == 'simpan') {
      final uri = await FilePicker.saveFile(
        dialogTitle: 'Simpan berkas backup',
        fileName: nama,
        bytes: bytes,
      );
      if (uri != null) _pesan('Berkas backup tersimpan');
    } else if (aksi == 'bagikan') {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(tempPath)],
          fileNameOverrides: [nama],
          text: 'Berkas backup Nilai Siswa',
        ),
      );
    }
  }

  // Validasi berkas backup pada salinan sementara yang dibuka read-only.
  Future<bool> _validasiBerkas(Uint8List bytes) async {
    final dir = await getTemporaryDirectory();
    final tempPath = '${dir.path}/validasi_${DateTime.now().millisecondsSinceEpoch}.db';
    final tempFile = File(tempPath);
    await tempFile.writeAsBytes(bytes);
    Database? db;
    try {
      db = await openDatabase(tempPath, readOnly: true);
      final tabel = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table'");
      final nama = tabel.map((t) => t['name'] as String).toSet();
      if (!nama.containsAll(<String>{'tahun_ajaran', 'siswa', 'kelas', 'nilai'})) {
        return false;
      }
      final pv = await db.rawQuery('PRAGMA user_version');
      final versi = (pv.isNotEmpty ? pv.first['user_version'] as int? : null) ?? 0;
      return versi <= Db.versi;
    } catch (e) {
      return false;
    } finally {
      if (db != null) {
        try {
          await db.close();
        } catch (_) {}
      }
      try {
        await tempFile.delete();
      } catch (_) {}
    }
  }

  Future<void> _restore() async {
    setState(() => _sibuk = true);
    try {
      final files = await FilePicker.pickFiles(type: FileType.any);
      if (files.isEmpty) {
        if (mounted) setState(() => _sibuk = false);
        return;
      }
      final bytes = await files.first.readAsBytes();
      if (!mounted) return;

      final valid = await _validasiBerkas(bytes);
      if (!valid) {
        if (mounted) setState(() => _sibuk = false);
        _pesan('Berkas ini bukan backup aplikasi Nilai Siswa');
        return;
      }

      final konfirmasi = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Pulihkan backup?'),
          content: const Text(
            'Data saat ini akan diganti dengan isi berkas backup.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Pulihkan', style: TextStyle(color: Tema.bahaya)),
            ),
          ],
        ),
      );
      if (konfirmasi != true || !mounted) {
        if (mounted) setState(() => _sibuk = false);
        return;
      }

      await _lakukanRestore(bytes);
      // Sukses: pengguna diarahkan ke Layar A (widget ini dilepas).
    } catch (e) {
      if (mounted) {
        setState(() => _sibuk = false);
        _pesan('Gagal restore: $e');
      }
    }
  }

  Future<void> _lakukanRestore(Uint8List bytes) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final pengaman = File('${docsDir.path}/pengaman_sebelum_restore.db');
    final dbPath = await Db.path;

    await Db.tutup();
    try {
      // Salinan pengaman data sebelum ditimpa.
      await File(dbPath).copy(pengaman.path);
      // Timpa berkas database dengan isi backup.
      await File(dbPath).writeAsBytes(bytes);
    } finally {
      await Db.buka();
    }

    if (!mounted) return;
    context.read<Sesi>().reset();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LayarATahun()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LatarLayar(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    const Expanded(
                      child: Text(
                        'Backup dan Restore',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _memuat
                    ? const Center(child: CircularProgressIndicator(color: Tema.unguUtama))
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                        children: [
                          _kartu(
                            icon: Icons.backup_rounded,
                            warna: Tema.unguUtama,
                            title: 'Cadangkan data',
                            subtitle: _teksTerakhir() != null
                                ? 'Backup terakhir: ${_teksTerakhir()}'
                                : 'Belum pernah backup. Data tersimpan hanya di aplikasi ini.',
                            tombol: 'Backup Sekarang',
                            onPressed: _sibuk ? null : _backup,
                          ),
                          const SizedBox(height: 16),
                          _kartu(
                            icon: Icons.settings_backup_restore_rounded,
                            warna: Tema.oranye,
                            title: 'Pulihkan data',
                            subtitle: 'Muat data dari berkas backup. Data saat ini akan diganti.',
                            tombol: 'Pilih Berkas Backup',
                            onPressed: _sibuk ? null : _restore,
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kartu({
    required IconData icon,
    required Color warna,
    required String title,
    required String subtitle,
    required String tombol,
    required VoidCallback? onPressed,
  }) {
    return KartuLembut(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(color: warna, borderRadius: BorderRadius.circular(13)),
                  child: Icon(icon, color: Colors.white),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Tema.teks),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(subtitle, style: const TextStyle(fontSize: 13, color: Tema.teksSekunder)),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: onPressed,
              child: Text(tombol),
            ),
          ],
        ),
      ),
    );
  }
}
