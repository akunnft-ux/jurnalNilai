import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/pembaruan.dart';
import '../core/tema.dart';

/// Layar Pemeriksaan Pembaruan: mengecek rilis terbaru di GitHub Releases,
/// lalu membuka halaman rilis di browser untuk unduh + pasang manual.
/// Tidak ada izin REQUEST_INSTALL_PACKAGES di aplikasi.
class PembaruanTab extends StatefulWidget {
  const PembaruanTab({super.key});

  @override
  State<PembaruanTab> createState() => _PembaruanTabState();
}

class _PembaruanTabState extends State<PembaruanTab> {
  bool _memuat = true;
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

  Future<void> _bukaHalamanRilis() async {
    final info = _info;
    if (info == null) return;
    final uri = Uri.parse(info.halamanRilis);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal membuka browser. Periksa koneksi internet.')),
      );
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
                                  if (_info != null)
                                    ElevatedButton.icon(
                                      onPressed: _bukaHalamanRilis,
                                      icon: const Icon(Icons.open_in_new_rounded),
                                      label: const Text('Buka Halaman Rilis'),
                                    )
                                  else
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
                            'Cara memperbarui: ketuk "Buka Halaman Rilis", unduh app-release.apk, '
                            'lalu pasang. Karena tanda tangan APK sama, aplikasi lama akan ditimpa '
                            'dan data di dalamnya tetap aman (tidak perlu uninstall).',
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
