import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/sesi.dart';
import '../core/tema.dart';
import '../data/repo_mapel.dart';

/// Hasil dialog mapel.
class _HasilMapel {
  final String nama;
  final String kode;
  final int warna;
  final String? keterangan;
  final int kkm;
  const _HasilMapel(this.nama, this.kode, this.warna, this.keterangan, this.kkm);
}

/// Kelola Mapel (PRD bagian 6.8): daftar, tambah, edit, KKM, arsip, hapus.
class KelolaMapel extends StatefulWidget {
  const KelolaMapel({super.key});

  @override
  State<KelolaMapel> createState() => _KelolaMapelState();
}

class _KelolaMapelState extends State<KelolaMapel> {
  List<Map<String, Object?>> _mapel = [];
  bool _memuat = true;
  bool _tampilArsip = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final mapel = await RepoMapel.daftarMapel(termasukArsip: _tampilArsip);
    if (!mounted) return;
    setState(() {
      _mapel = mapel;
      _memuat = false;
    });
  }

  Future<void> _tambahMapel() async {
    final hasil = await showDialog<_HasilMapel>(
      context: context,
      builder: (_) => const DialogMapel(),
    );
    if (hasil == null || !mounted) return;
    final sesi = context.read<Sesi>();
    try {
      final id = await RepoMapel.tambahMapel(
        nama: hasil.nama,
        kode: hasil.kode,
        warna: hasil.warna,
        keterangan: hasil.keterangan,
      );
      final taId = sesi.tahunAjaranId;
      if (taId != null) {
        await RepoMapel.setKkm(tahunAjaranId: taId, mapelId: id, kkm: hasil.kkm);
      }
      await _muat();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menyimpan mapel. Nama mungkin sudah dipakai.')),
        );
      }
    }
  }

  Future<void> _editMapel(Map<String, Object?> m) async {
    final id = m['id'] as int;
    final sesi = context.read<Sesi>();
    final taId = sesi.tahunAjaranId;
    final kkmSekarang = taId != null ? await RepoMapel.kkmUntuk(taId, id) : 75;
    if (!mounted) return;

    final hasil = await showDialog<_HasilMapel>(
      context: context,
      builder: (_) => DialogMapel(
        namaAwal: m['nama'] as String,
        kodeAwal: m['kode'] as String,
        warnaAwal: m['warna'] as int,
        keteranganAwal: m['keterangan'] as String?,
        kkmAwal: kkmSekarang,
      ),
    );
    if (hasil == null || !mounted) return;
    try {
      await RepoMapel.ubahMapel(
        id: id,
        nama: hasil.nama,
        kode: hasil.kode,
        warna: hasil.warna,
        keterangan: hasil.keterangan,
      );
      if (taId != null) {
        await RepoMapel.setKkm(tahunAjaranId: taId, mapelId: id, kkm: hasil.kkm);
      }
      await _muat();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menyimpan mapel. Nama mungkin sudah dipakai.')),
        );
      }
    }
  }

  Future<void> _aksiHapus(Map<String, Object?> m) async {
    final id = m['id'] as int;
    final nama = m['nama'] as String;
    final punya = await RepoMapel.punyaNilai(id);
    if (!mounted) return;
    if (punya) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mapel yang sudah punya nilai tidak bisa dihapus. Gunakan Arsipkan.')),
      );
      return;
    }
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus mapel?'),
        content: Text('Mapel "$nama" akan dihapus permanen.'),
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
    await RepoMapel.hapusMapel(id);
    await _muat();
  }

  void _menuMapel(Map<String, Object?> m) {
    final diarsip = (m['diarsipkan'] as int) == 1;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Text(
              '${m['nama']}  ·  ${m['kode']}',
              style: const TextStyle(fontWeight: FontWeight.w600, color: Tema.teks),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.edit_rounded, color: Tema.unguUtama),
              title: const Text('Edit mapel & KKM'),
              onTap: () {
                Navigator.pop(ctx);
                _editMapel(m);
              },
            ),
            if (diarsip)
              ListTile(
                leading: const Icon(Icons.unarchive_rounded, color: Tema.sukses),
                title: const Text('Pulihkan dari arsip'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await RepoMapel.pulihkanMapel(m['id'] as int);
                  await _muat();
                },
              )
            else
              ListTile(
                leading: const Icon(Icons.archive_rounded, color: Tema.oranye),
                title: const Text('Arsipkan'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await RepoMapel.arsipkanMapel(m['id'] as int);
                  await _muat();
                },
              ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: Tema.bahaya),
              title: const Text('Hapus'),
              onTap: () {
                Navigator.pop(ctx);
                _aksiHapus(m);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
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
                        'Kelola Mapel',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() => _tampilArsip = !_tampilArsip);
                        _muat();
                      },
                      child: Text(_tampilArsip ? 'Aktif' : 'Arsip'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _memuat
                    ? const Center(child: CircularProgressIndicator(color: Tema.unguUtama))
                    : _mapel.isEmpty
                        ? _emptyState()
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                            itemCount: _mapel.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (context, i) => _kartuMapel(_mapel[i]),
                          ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _tambahMapel,
        backgroundColor: Tema.unguUtama,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Mapel'),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.menu_book_rounded, size: 56, color: Tema.unguMuda),
            const SizedBox(height: 16),
            Text(
              _tampilArsip ? 'Tidak ada mapel arsip' : 'Belum ada mapel',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Tema.teks),
            ),
            const SizedBox(height: 6),
            Text(
              _tampilArsip ? '' : 'Tambahkan mapel untuk mulai menilai.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Tema.teksSekunder),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kartuMapel(Map<String, Object?> m) {
    final warnaIdx = m['warna'] as int;
    final idx = warnaIdx >= 0 && warnaIdx < Tema.warnaMapelPreset.length ? warnaIdx : 0;
    final warna = Tema.warnaMapelPreset[idx];
    final diarsip = (m['diarsipkan'] as int) == 1;
    return KartuLembut(
      margin: EdgeInsets.zero,
      child: ListTile(
        onTap: () => _menuMapel(m),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(color: warna, borderRadius: BorderRadius.circular(12)),
          child: Center(
            child: Text(
              '${m['kode']}',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
        ),
        title: Text(
          '${m['nama']}',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: diarsip ? Tema.teksSekunder : Tema.teks,
          ),
        ),
        subtitle: Text(
          diarsip ? 'Diarsipkan' : 'Ketuk untuk edit / KKM',
          style: const TextStyle(fontSize: 12, color: Tema.teksSekunder),
        ),
        trailing: const Icon(Icons.chevron_right_rounded, color: Tema.teksSekunder),
      ),
    );
  }
}

/// Dialog tambah/edit mapel (nama, kode, 8 warna preset, keterangan, KKM).
class DialogMapel extends StatefulWidget {
  final String? namaAwal;
  final String? kodeAwal;
  final int? warnaAwal;
  final String? keteranganAwal;
  final int? kkmAwal;

  const DialogMapel({
    super.key,
    this.namaAwal,
    this.kodeAwal,
    this.warnaAwal,
    this.keteranganAwal,
    this.kkmAwal,
  });

  @override
  State<DialogMapel> createState() => _DialogMapelState();
}

class _DialogMapelState extends State<DialogMapel> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaCtrl;
  late final TextEditingController _kodeCtrl;
  late final TextEditingController _ketCtrl;
  late final TextEditingController _kkmCtrl;
  late int _warna;

  @override
  void initState() {
    super.initState();
    _namaCtrl = TextEditingController(text: widget.namaAwal ?? '');
    _kodeCtrl = TextEditingController(text: widget.kodeAwal ?? '');
    _ketCtrl = TextEditingController(text: widget.keteranganAwal ?? '');
    _kkmCtrl = TextEditingController(text: '${widget.kkmAwal ?? 75}');
    _warna = widget.warnaAwal ?? 0;
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _kodeCtrl.dispose();
    _ketCtrl.dispose();
    _kkmCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.kodeAwal != null;
    return AlertDialog(
      title: Text(isEdit ? 'Edit Mapel' : 'Tambah Mapel'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _namaCtrl,
                decoration: const InputDecoration(labelText: 'Nama mapel'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _kodeCtrl,
                decoration: const InputDecoration(labelText: 'Kode'),
                textCapitalization: TextCapitalization.characters,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Kode wajib diisi' : null,
              ),
              const SizedBox(height: 16),
              const Text('Warna', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (int i = 0; i < Tema.warnaMapelPreset.length; i++)
                    GestureDetector(
                      onTap: () => setState(() => _warna = i),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Tema.warnaMapelPreset[i],
                          shape: BoxShape.circle,
                          border: _warna == i
                              ? Border.all(color: Tema.teks, width: 3)
                              : null,
                        ),
                        child: _warna == i
                            ? const Icon(Icons.check_rounded, color: Colors.white, size: 20)
                            : null,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _ketCtrl,
                decoration: const InputDecoration(labelText: 'Keterangan (opsional)'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _kkmCtrl,
                decoration: const InputDecoration(labelText: 'KKM'),
                keyboardType: TextInputType.number,
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  if (n == null) return 'KKM harus angka';
                  if (n < 0 || n > 100) return 'KKM 0 sampai 100';
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(
                context,
                _HasilMapel(
                  _namaCtrl.text.trim(),
                  _kodeCtrl.text.trim().toUpperCase(),
                  _warna,
                  _ketCtrl.text.trim().isEmpty ? null : _ketCtrl.text.trim(),
                  int.parse(_kkmCtrl.text.trim()),
                ),
              );
            }
          },
          style: ElevatedButton.styleFrom(minimumSize: const Size(88, 44)),
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
