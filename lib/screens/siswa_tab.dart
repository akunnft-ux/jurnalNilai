import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/sesi.dart';
import '../core/tema.dart';
import '../data/repo_kelas.dart';
import 'detail_kelas.dart';
import 'rekap_nilai.dart';

/// Hasil dialog tambah kelas.
class _HasilKelas {
  final String nama;
  final int tingkat;
  const _HasilKelas(this.nama, this.tingkat);
}

/// Tab Siswa (PRD bagian 6.4): daftar kelas milik sesi + tambah/hapus kelas.
class SiswaTab extends StatefulWidget {
  const SiswaTab({super.key});

  @override
  State<SiswaTab> createState() => _SiswaTabState();
}

class _SiswaTabState extends State<SiswaTab> {
  List<Map<String, Object?>> _kelas = [];
  bool _memuat = true;
  bool _dimuat = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_dimuat) {
      _dimuat = true;
      _muat();
    }
  }

  Future<void> _muat() async {
    final sesi = context.read<Sesi>();
    final taId = sesi.tahunAjaranId;
    final pId = sesi.programId;
    if (taId == null || pId == null) {
      if (mounted) setState(() => _memuat = false);
      return;
    }
    final kelas = await RepoKelas.daftarKelasSesi(taId, pId);
    if (!mounted) return;
    setState(() {
      _kelas = kelas;
      _memuat = false;
    });
  }

  Future<void> _bukaDetail(Map<String, Object?> k) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DetailKelas(kelas: k)),
    );
    await _muat();
  }

  Future<void> _tambahKelas() async {
    final sesi = context.read<Sesi>();
    final lamaStudi = sesi.programLamaStudi;
    final hasil = await showDialog<_HasilKelas>(
      context: context,
      builder: (_) => DialogKelas(lamaStudi: lamaStudi),
    );
    if (hasil == null || !mounted) return;
    try {
      await RepoKelas.tambahKelas(
        tahunAjaranId: sesi.tahunAjaranId!,
        programId: sesi.programId!,
        tingkat: hasil.tingkat,
        nama: hasil.nama,
      );
      await _muat();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menyimpan kelas. Nama mungkin sudah dipakai.')),
        );
      }
    }
  }

  Future<void> _hapusKelas(Map<String, Object?> k) async {
    final nama = k['nama'] as String;
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus kelas?'),
        content: Text(
          'Kelas "$nama" beserta seluruh nilainya akan dihapus. Tindakan ini tidak bisa dibatalkan.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: Tema.bahaya)),
          ),
        ],
      ),
    );
    if (konfirmasi != true || !mounted) return;
    await RepoKelas.hapusKelas(k['id'] as int);
    await _muat();
  }

  void _bukaRekap() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RekapNilai()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Siswa',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Tema.teks),
                ),
              ),
              IconButton(
                tooltip: 'Rekap nilai',
                onPressed: _bukaRekap,
                icon: const Icon(Icons.table_chart_outlined, color: Tema.unguUtama),
              ),
            ],
          ),
        ),
        Expanded(
          child: _memuat
              ? const Center(child: CircularProgressIndicator(color: Tema.unguUtama))
              : _kelas.isEmpty
                  ? _emptyState()
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      itemCount: _kelas.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, i) => _kartuKelas(_kelas[i]),
                    ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: ElevatedButton.icon(
            onPressed: _tambahKelas,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Tambah Kelas'),
          ),
        ),
      ],
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.groups_rounded, size: 56, color: Tema.unguMuda),
            const SizedBox(height: 16),
            const Text(
              'Belum ada kelas',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Tema.teks),
            ),
            const SizedBox(height: 6),
            const Text(
              'Tambahkan kelas untuk mulai mengelola siswa dan nilai.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Tema.teksSekunder),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kartuKelas(Map<String, Object?> k) {
    final nama = k['nama'] as String;
    final tingkat = k['tingkat'] as int;
    return KartuLembut(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () => _bukaDetail(k),
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: const BoxDecoration(
                          color: Tema.unguMuda,
                          borderRadius: BorderRadius.all(Radius.circular(13)),
                        ),
                        child: const Icon(Icons.groups_rounded, color: Tema.unguUtama),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              nama,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Tema.teks,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Tingkat $tingkat',
                              style: const TextStyle(fontSize: 13, color: Tema.teksSekunder),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: Tema.teksSekunder),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Hapus kelas',
              onPressed: () => _hapusKelas(k),
              icon: const Icon(Icons.delete_outline_rounded, color: Tema.bahaya),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dialog tambah kelas (nama + dropdown tingkat 1..lama_studi).
class DialogKelas extends StatefulWidget {
  final int lamaStudi;
  const DialogKelas({super.key, required this.lamaStudi});

  @override
  State<DialogKelas> createState() => _DialogKelasState();
}

class _DialogKelasState extends State<DialogKelas> {
  final _formKey = GlobalKey<FormState>();
  final _namaCtrl = TextEditingController();
  late int _tingkat = 1;

  @override
  void dispose() {
    _namaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah Kelas'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _namaCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama kelas',
                hintText: 'contoh: 1A',
              ),
              textCapitalization: TextCapitalization.characters,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Nama kelas wajib diisi' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              value: _tingkat,
              decoration: const InputDecoration(labelText: 'Tingkat'),
              items: [
                for (int i = 1; i <= widget.lamaStudi; i++)
                  DropdownMenuItem(value: i, child: Text('Tingkat $i')),
              ],
              onChanged: (v) => setState(() => _tingkat = v ?? 1),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, _HasilKelas(_namaCtrl.text.trim(), _tingkat));
            }
          },
          style: ElevatedButton.styleFrom(minimumSize: const Size(88, 44)),
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
