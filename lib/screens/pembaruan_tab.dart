import 'package:flutter/material.dart';

import '../core/pembaruan.dart';
import '../core/tema.dart';

/// Layar Pemeriksaan Pembaruan: cek rilis terbaru di GitHub Releases,
/// unduh APK, lalu buka installer Android (tanpa perlu buka Actions/manual).
class PembaruanTab extends StatefulWidget {
  const PembaruanTab({super.key});

  @override
  State<PembaruanTab> createState() => _PembaruanTabState();
}

class _PembaruanTabState extends State<PembaruanTab> {
  bool _memuat = true;
  bool _mengunduh = false;
  double _progres = 0;
  String? _pesan;
  Pembaruan? _info;

  @override
  void initState() {
    super.initState();
    _cek();
  }

  Future<void> _cek() async {
    setState(() {
      _memuat = true;
      _pesan = null;
      _info = null;
    });
    try {
      final info = await cekPembaruan();
      if (!mounted) return;
      setState(() {
        _info = info;
        _memuat = false;
        if (info == null) _pesan = 'Aplikasi sudah menggunakan versi terbaru.';
      });
    } on PembaruanError catch (e) {
      if (!mounted) return;
      setState(() {
        _memuat = false;
        _pesan = e.pesan;
      });
    }
  }

  Future<void> _unduhDanPasang() async {
    final info = _info;
    if (info == null) return;
    setState(() {
      _mengunduh = true;
      _progres = 0;
      _pesan = null;
    });
    try {
      final path = await unduhApk(info, onProgres: (v) {
        if (!mounted) return;
        setState(() => _progres = v);
      });
      if (!mounted) return;
      setState(() => _pesan = 'Unduhan selesai. Membuka installer…');
      await pasangApk(path);
    } on PembaruanError catch (e) {
      if (!mounted) return;
      setState(() => _pesan = e.pesan);
    } finally {
      if (mounted) setState(() => _mengunduh = false);
    }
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
                        'Pembaruan Aplikasi',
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
                          KartuLembut(
                            margin: EdgeInsets.zero,
                            child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Versi terpasang: ${versiAplikasi > 0 ? 'v$versiAplikasi' : 'lokal'}',
                                    style: const TextStyle(color: Tema.teksSekunder),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _info != null
                                        ? 'Versi terbaru: ${_info!.labelVersi}'
                                        : (_pesan ?? 'Belum ada informasi versi terbaru.'),
                                    style: const TextStyle(
                                        fontSize: 18, fontWeight: FontWeight.bold, color: Tema.teks),
                                  ),
                                  if (_info?.catatan != null && _info!.catatan.isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    Text(_info!.catatan,
                                        style: const TextStyle(fontSize: 13, color: Tema.teksSekunder)),
                                  ],
                                  const SizedBox(height: 16),
                                  if (_info != null) ...[
                                    if (_mengunduh) ...[
                                      LinearProgressIndicator(value: _progres, color: Tema.unguUtama),
                                      const SizedBox(height: 6),
                                      Text('Mengunduh ${(_progres * 100).toInt()}%',
                                          style: const TextStyle(fontSize: 12, color: Tema.teksSekunder)),
                                      const SizedBox(height: 12),
                                    ],
                                    ElevatedButton.icon(
                                      onPressed: _mengunduh ? null : _unduhDanPasang,
                                      icon: const Icon(Icons.system_update_rounded),
                                      label: Text(_mengunduh ? 'Mengunduh…' : 'Unduh & Pasang'),
                                    ),
                                  ] else
                                    OutlinedButton.icon(
                                      onPressed: _cek,
                                      icon: const Icon(Icons.refresh_rounded),
                                      label: const Text('Periksa Ulang'),
                                    ),
                                  if (_pesan != null && _info == null) ...[
                                    const SizedBox(height: 12),
                                    Text(_pesan!,
                                        style: const TextStyle(fontSize: 13, color: Tema.bahaya)),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Catatan: pemasangan akan menimpa aplikasi lama. Data di aplikasi aman '
                            'selama tanda tangan APK tidak berubah. Pastikan izin '
                            '"Instal aplikasi tidak dikenal" diberikan saat diminta.',
                            style: TextStyle(fontSize: 12, color: Tema.teksSekunder),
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
}
