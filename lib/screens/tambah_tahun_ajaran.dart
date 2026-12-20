import 'package:flutter/material.dart';

import '../core/tema.dart';
import '../data/repo_tahun.dart';

/// Form tambah tahun ajaran (PRD bagian 6.1, Layar A).
/// Mengembalikan `true` ke layar sebelumnya bila berhasil disimpan.
class TambahTahunAjaran extends StatefulWidget {
  /// Tahun ajaran terakhir (untuk auto-isi nama & bobot, serta saklar Salin).
  final Map<String, Object?>? tahunTerakhir;

  const TambahTahunAjaran({super.key, this.tahunTerakhir});

  @override
  State<TambahTahunAjaran> createState() => _TambahTahunAjaranState();
}

class _TambahTahunAjaranState extends State<TambahTahunAjaran> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaCtrl;
  late int _bobotUh;
  late bool _salin;
  bool _menyimpan = false;

  bool get _adaTahunSebelumnya => widget.tahunTerakhir != null;

  @override
  void initState() {
    super.initState();
    _namaCtrl = TextEditingController(text: _namaOtomatis());
    _bobotUh = (widget.tahunTerakhir?['bobot_uh'] as int?) ?? 60;
    _salin = _adaTahunSebelumnya;
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    super.dispose();
  }

  /// Tahun berikutnya dari tahun terakhir, contoh `2027/2028`.
  String _namaOtomatis() {
    final t = widget.tahunTerakhir;
    if (t == null) return '';
    final bagian = (t['nama'] as String).split('/');
    if (bagian.length != 2) return '';
    final y1 = int.tryParse(bagian[0].trim());
    final y2 = int.tryParse(bagian[1].trim());
    if (y1 == null || y2 == null) return '';
    return '${y1 + 1}/${y2 + 1}';
  }

  String? _validasiNama(String? value) {
    final nama = (value ?? '').trim();
    if (nama.isEmpty) return 'Nama tahun ajaran wajib diisi';
    final m = RegExp(r'^(\d{4})/(\d{4})$').firstMatch(nama);
    if (m == null) return 'Format harus YYYY/YYYY, contoh 2026/2027';
    final y1 = int.parse(m.group(1)!);
    final y2 = int.parse(m.group(2)!);
    if (y2 != y1 + 1) return 'Tahun kedua harus tahun pertama + 1';
    return null;
  }

  Future<void> _simpan() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final nama = _namaCtrl.text.trim();

    final sudahAda = await RepoTahun.namaSudahAda(nama);
    if (!mounted) return;
    if (sudahAda) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tahun ajaran itu sudah ada')),
      );
      return;
    }

    setState(() => _menyimpan = true);
    try {
      await RepoTahun.tambahTahunAjaran(
        nama: nama,
        bobotUh: _bobotUh,
        salin: _salin,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _menyimpan = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan: $e')),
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
                    const Text(
                      'Tambah Tahun Ajaran',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        KartuLembut(
                          margin: EdgeInsets.zero,
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                TextFormField(
                                  controller: _namaCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Nama tahun ajaran',
                                    hintText: '2026/2027',
                                    prefixIcon: Icon(Icons.calendar_month_rounded),
                                  ),
                                  validator: _validasiNama,
                                  keyboardType: TextInputType.text,
                                ),
                                const SizedBox(height: 20),
                                Text(
                                  'Bobot nilai (UH $_bobotUh% · Sumatif ${100 - _bobotUh}%)',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Tema.teks,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Slider(
                                  value: _bobotUh.toDouble(),
                                  min: 0,
                                  max: 100,
                                  divisions: 100,
                                  activeColor: Tema.unguUtama,
                                  label: '$_bobotUh',
                                  onChanged: (v) => setState(() => _bobotUh = v.round()),
                                ),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('UH $_bobotUh%',
                                        style: const TextStyle(color: Tema.unguUtama, fontWeight: FontWeight.w600)),
                                    Text('Sumatif ${100 - _bobotUh}%',
                                        style: const TextStyle(color: Tema.teksSekunder)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        KartuLembut(
                          margin: EdgeInsets.zero,
                          child: SwitchListTile(
                            value: _salin && _adaTahunSebelumnya,
                            onChanged: _adaTahunSebelumnya
                                ? (v) => setState(() => _salin = v)
                                : null,
                            activeThumbColor: Tema.unguUtama,
                            title: const Text(
                              'Salin kelas dan siswa dari tahun sebelumnya',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              _adaTahunSebelumnya
                                  ? 'Siswa naik tingkat; yang di tingkat akhir menjadi lulus.'
                                  : 'Tidak ada tahun sebelumnya.',
                              style: const TextStyle(fontSize: 12, color: Tema.teksSekunder),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: ElevatedButton(
                  onPressed: _menyimpan ? null : _simpan,
                  child: _menyimpan
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                        )
                      : const Text('Simpan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
