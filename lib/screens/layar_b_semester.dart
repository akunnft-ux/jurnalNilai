import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/sesi.dart';
import '../core/tema.dart';
import '../data/repo_tahun.dart';
import 'shell.dart';

/// Layar B — Pilih Semester (PRD bagian 6.1).
/// Menampilkan satu kartu per program dengan chip periode. Ketuk chip untuk
/// menyusun sesi lalu masuk ke Shell utama.
class LayarBSemester extends StatefulWidget {
  final Map<String, Object?> tahunAjaran;

  const LayarBSemester({super.key, required this.tahunAjaran});

  @override
  State<LayarBSemester> createState() => _LayarBSemesterState();
}

class _LayarBSemesterState extends State<LayarBSemester> {
  List<Map<String, Object?>> _program = [];
  bool _memuat = true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final program = await RepoTahun.daftarProgram();
    if (!mounted) return;
    setState(() {
      _program = program;
      _memuat = false;
    });
  }

  String _labelPeriode(int periodeKe, int periodePerTahun) {
    if (periodePerTahun == 2) return periodeKe == 1 ? 'Ganjil' : 'Genap';
    return 'Periode $periodeKe';
  }

  void _pilihPeriode(
    Map<String, Object?> program,
    int periodeKe,
    int periodePerTahun,
  ) {
    context.read<Sesi>().atur(
          tahunAjaranId: widget.tahunAjaran['id'] as int,
          tahunAjaranNama: widget.tahunAjaran['nama'] as String,
          programId: program['id'] as int,
          programNama: program['nama'] as String,
          periodePerTahun: periodePerTahun,
          programLamaStudi: program['lama_studi'] as int,
          periodeKe: periodeKe,
        );
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const Shell()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tahunNama = widget.tahunAjaran['nama'] as String;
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
                    Expanded(
                      child: Text(
                        'Pilih Semester · $tahunNama',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _memuat
                    ? const Center(
                        child: CircularProgressIndicator(color: Tema.unguUtama),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                        children: [
                          for (final p in _program) _kartuProgram(p),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kartuProgram(Map<String, Object?> p) {
    final nama = p['nama'] as String;
    final lamaStudi = p['lama_studi'] as int;
    final totalSemester = p['total_semester'] as int;
    final periodePerTahun = totalSemester ~/ lamaStudi;

    return KartuLembut(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: Tema.unguMuda,
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                  child: const Icon(Icons.menu_book_rounded, color: Tema.unguUtama),
                ),
                const SizedBox(width: 12),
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
                      Text(
                        '$lamaStudi tahun · $totalSemester semester · '
                        '$periodePerTahun periode/tahun',
                        style: const TextStyle(fontSize: 12, color: Tema.teksSekunder),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (int i = 1; i <= periodePerTahun; i++)
                  ActionChip(
                    label: Text(_labelPeriode(i, periodePerTahun)),
                    backgroundColor: Tema.unguMuda,
                    side: BorderSide.none,
                    labelStyle: const TextStyle(
                      color: Tema.unguUtama,
                      fontWeight: FontWeight.w600,
                    ),
                    onPressed: () => _pilihPeriode(p, i, periodePerTahun),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
