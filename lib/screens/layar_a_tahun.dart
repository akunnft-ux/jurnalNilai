import 'package:flutter/material.dart';

import '../core/tema.dart';
import '../data/repo_tahun.dart';
import 'layar_b_semester.dart';
import 'tambah_tahun_ajaran.dart';

/// Layar A — Pilih Tahun Ajaran (PRD bagian 6.1).
/// Layar pertama setiap aplikasi dibuka.
class LayarATahun extends StatefulWidget {
  const LayarATahun({super.key});

  @override
  State<LayarATahun> createState() => _LayarATahunState();
}

class _LayarATahunState extends State<LayarATahun> {
  List<Map<String, Object?>> _tahun = [];
  int? _terakhirDibuka;
  bool _memuat = true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final tahun = await RepoTahun.daftarTahunAjaran();
    final terakhir = await RepoTahun.tahunTerakhirDibuka();
    if (!mounted) return;
    setState(() {
      _tahun = tahun;
      _terakhirDibuka = terakhir;
      _memuat = false;
    });
  }

  Future<void> _pilihTahun(Map<String, Object?> t) async {
    final id = t['id'] as int;
    await RepoTahun.setTahunTerakhirDibuka(id);
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => LayarBSemester(tahunAjaran: t)),
    );
    await _muat();
  }

  Future<void> _tambahTahun() async {
    final terakhir = await RepoTahun.tahunTerakhir();
    if (!mounted) return;
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TambahTahunAjaran(tahunTerakhir: terakhir),
      ),
    );
    if (result == true) await _muat();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LatarLayar(
        child: SafeArea(
          child: _memuat
              ? const Center(child: CircularProgressIndicator(color: Tema.unguUtama))
              : Column(
                  children: [
                    Expanded(
                      child: _tahun.isEmpty ? _emptyState() : _listState(),
                    ),
                    _tombolTambah(),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: const BoxDecoration(
                color: Tema.unguMuda,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.school_rounded, size: 64, color: Tema.unguUtama),
            ),
            const SizedBox(height: 24),
            const Text(
              'Selamat datang di Nilai Siswa',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Tema.teks),
            ),
            const SizedBox(height: 8),
            const Text(
              'Mulai dengan menambahkan tahun ajaran untuk mencatat nilai siswa.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Tema.teksSekunder),
            ),
          ],
        ),
      ),
    );
  }

  Widget _listState() {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      itemCount: _tahun.length + 1,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        if (i == 0) {
          return const Padding(
            padding: EdgeInsets.only(bottom: 4),
            child: Text(
              'Pilih Tahun Ajaran',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Tema.teks),
            ),
          );
        }
        final t = _tahun[i - 1];
        final id = t['id'] as int;
        final nama = t['nama'] as String;
        final bobotUh = t['bobot_uh'] as int;
        final bobotSumatif = t['bobot_sumatif'] as int;
        final isTerakhir = id == _terakhirDibuka;
        return KartuLembut(
          onTap: () => _pilihTahun(t),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: Tema.unguMuda,
                    borderRadius: BorderRadius.all(Radius.circular(14)),
                  ),
                  child: const Icon(Icons.calendar_month_rounded, color: Tema.unguUtama),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              nama,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Tema.teks,
                              ),
                            ),
                          ),
                          if (isTerakhir) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Tema.unguMuda,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Terakhir dibuka',
                                style: TextStyle(fontSize: 10, color: Tema.unguUtama, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Bobot UH $bobotUh · Sumatif $bobotSumatif',
                        style: const TextStyle(fontSize: 13, color: Tema.teksSekunder),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Tema.teksSekunder),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _tombolTambah() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: ElevatedButton.icon(
        onPressed: _tambahTahun,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Tahun Ajaran'),
      ),
    );
  }
}
