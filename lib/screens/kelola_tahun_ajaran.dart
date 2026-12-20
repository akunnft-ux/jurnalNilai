import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/sesi.dart';
import '../core/tema.dart';
import '../data/repo_nilai.dart';
import '../data/repo_tahun.dart';
import 'layar_a_tahun.dart';

/// Layar Kelola Tahun Ajaran (PRD bagian 6.8):
/// - ubah bobot UH (sumatif = 100 - UH; beri peringatan jika tahun sudah berisi nilai)
/// - hapus tahun (konfirmasi dengan mengetik nama tahun ajaran)
class KelolaTahunAjaran extends StatefulWidget {
  const KelolaTahunAjaran({super.key});

  @override
  State<KelolaTahunAjaran> createState() => _KelolaTahunAjaranState();
}

class _KelolaTahunAjaranState extends State<KelolaTahunAjaran> {
  List<Map<String, Object?>> _daftar = [];
  bool _memuat = true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final data = await RepoTahun.daftarTahunAjaran();
    if (!mounted) return;
    setState(() {
      _daftar = data;
      _memuat = false;
    });
  }

  void _pesan(String teks) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  Future<void> _ubahBobot(Map<String, Object?> ta) async {
    final id = ta['id'] as int;
    final nama = ta['nama'] as String;
    final awal = (ta['bobot_uh'] as int?) ?? 60;
    var bobotUh = awal;
    final adaNilai = await RepoNilai.tahunPunyaNilai(id);
    if (!mounted) return;

    final hasil = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: Text('Bobot Nilai $nama'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (adaNilai)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0x1AFF9F43),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Tahun ini sudah berisi nilai. Mengubah bobot akan mengubah nilai akhir yang tampil.',
                    style: TextStyle(fontSize: 12, color: Tema.teks),
                  ),
                ),
              Text('Bobot UH: $bobotUh%', style: const TextStyle(fontWeight: FontWeight.w600)),
              Slider(
                value: bobotUh.toDouble(),
                min: 0,
                max: 100,
                divisions: 20,
                activeColor: Tema.unguUtama,
                label: '$bobotUh%',
                onChanged: (v) => setStateDialog(() => bobotUh = v.round()),
              ),
              Text('Bobot Sumatif: ${100 - bobotUh}% (otomatis)',
                  style: const TextStyle(fontSize: 13, color: Tema.teksSekunder)),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, bobotUh),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    if (hasil == null) return;
    await RepoTahun.ubahBobot(id, hasil);
    _pesan('Bobot disimpan');
    await _muat();
  }

  Future<void> _hapus(Map<String, Object?> ta) async {
    final id = ta['id'] as int;
    final nama = ta['nama'] as String;
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Hapus Tahun Ajaran'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Semua kelas dan nilai pada tahun $nama akan dihapus permanen. '
                'Ketik nama tahun ajaran untuk konfirmasi.',
                style: const TextStyle(fontSize: 13, color: Tema.teksSekunder),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                autofocus: true,
                decoration: InputDecoration(hintText: nama),
                onChanged: (_) => setStateDialog(() {}),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            TextButton(
              onPressed: ctrl.text.trim() == nama ? () => Navigator.pop(ctx, true) : null,
              child: const Text('Hapus', style: TextStyle(color: Tema.bahaya)),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    if (ok != true) return;

    await RepoTahun.hapusTahunAjaran(id);
    if (!mounted) return;
    // Jika tahun yang dihapus adalah sesi aktif, reset dan kembali ke Layar A.
    final sesi = context.read<Sesi>();
    if (sesi.tahunAjaranId == id) {
      sesi.reset();
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LayarATahun()),
        (route) => false,
      );
      return;
    }
    _pesan('Tahun ajaran dihapus');
    await _muat();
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
                        'Kelola Tahun Ajaran',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _memuat
                    ? const Center(child: CircularProgressIndicator(color: Tema.unguUtama))
                    : _daftar.isEmpty
                        ? const Center(
                            child: Text('Belum ada tahun ajaran.',
                                style: TextStyle(color: Tema.teksSekunder)),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            itemCount: _daftar.length,
                            itemBuilder: (context, i) {
                              final ta = _daftar[i];
                              final nama = ta['nama'] as String;
                              final uh = (ta['bobot_uh'] as int?) ?? 60;
                              final sum = (ta['bobot_sumatif'] as int?) ?? (100 - uh);
                              return KartuLembut(
                                margin: const EdgeInsets.only(bottom: 12),
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: Tema.unguMuda,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: const Icon(Icons.calendar_month_rounded,
                                            color: Tema.unguUtama),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(nama,
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.w600,
                                                    color: Tema.teks)),
                                            const SizedBox(height: 2),
                                            Text('Bobot UH $uh% · Sumatif $sum%',
                                                style: const TextStyle(
                                                    fontSize: 12, color: Tema.teksSekunder)),
                                          ],
                                        ),
                                      ),
                                      PopupMenuButton<String>(
                                        onSelected: (v) {
                                          if (v == 'bobot') _ubahBobot(ta);
                                          if (v == 'hapus') _hapus(ta);
                                        },
                                        itemBuilder: (_) => const [
                                          PopupMenuItem(value: 'bobot', child: Text('Ubah bobot')),
                                          PopupMenuItem(
                                              value: 'hapus',
                                              child: Text('Hapus tahun ajaran',
                                                  style: TextStyle(color: Tema.bahaya))),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
