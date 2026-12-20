import 'package:flutter/material.dart';

import '../core/tema.dart';
import '../data/repo_kelas.dart';
import '../data/repo_siswa.dart';

/// Hasil dialog siswa (nama + NIS).
class _HasilSiswa {
  final String nama;
  final String nis;
  const _HasilSiswa(this.nama, this.nis);
}

/// Daftar anggota sebuah kelas (PRD bagian 6.4).
class DetailKelas extends StatefulWidget {
  final Map<String, Object?> kelas;
  const DetailKelas({super.key, required this.kelas});

  @override
  State<DetailKelas> createState() => _DetailKelasState();
}

class _DetailKelasState extends State<DetailKelas> {
  final _cariCtrl = TextEditingController();
  List<Map<String, Object?>> _anggota = [];
  bool _memuat = true;
  String _kataKunci = '';

  int get _kelasId => widget.kelas['id'] as int;

  @override
  void initState() {
    super.initState();
    _muat();
    _cariCtrl.addListener(() {
      setState(() => _kataKunci = _cariCtrl.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _cariCtrl.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    final anggota = await RepoSiswa.daftarAnggota(_kelasId);
    if (!mounted) return;
    setState(() {
      _anggota = anggota;
      _memuat = false;
    });
  }

  List<Map<String, Object?>> _anggotaTersaring() {
    if (_kataKunci.isEmpty) return _anggota;
    return _anggota.where((a) {
      final nama = '${a['nama']}'.toLowerCase();
      final nis = '${a['nis']}'.toLowerCase();
      return nama.contains(_kataKunci) || nis.contains(_kataKunci);
    }).toList();
  }

  Future<void> _tambahSiswa() async {
    final hasil = await showDialog<_HasilSiswa>(
      context: context,
      builder: (_) => const DialogSiswa(),
    );
    if (hasil == null || !mounted) return;

    // Jika NIS sudah ada, pakai siswa itu (dengan konfirmasi); jika belum, buat baru.
    final existing = await RepoSiswa.cariByNis(hasil.nis);
    if (!mounted) return;
    int siswaId;
    if (existing != null) {
      final namaLama = existing['nama'] as String;
      final pakai = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('NIS sudah terdaftar'),
          content: Text('NIS ${hasil.nis} terdaftar atas nama "$namaLama". Gunakan siswa ini?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(minimumSize: const Size(88, 44)),
              child: const Text('Gunakan'),
            ),
          ],
        ),
      );
      if (pakai != true) return;
      siswaId = existing['id'] as int;
    } else {
      siswaId = await RepoSiswa.tambahSiswa(nis: hasil.nis, nama: hasil.nama);
    }
    if (!mounted) return;
    await RepoSiswa.tambahKeKelas(siswaId: siswaId, kelasId: _kelasId);
    await _muat();
  }

  Future<void> _editSiswa(Map<String, Object?> a) async {
    final hasil = await showDialog<_HasilSiswa>(
      context: context,
      builder: (_) => DialogSiswa(
        namaAwal: a['nama'] as String,
        nisAwal: a['nis'] as String,
      ),
    );
    if (hasil == null || !mounted) return;
    try {
      await RepoSiswa.ubahSiswa(
        id: a['siswa_id'] as int,
        nis: hasil.nis,
        nama: hasil.nama,
      );
      await _muat();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menyimpan. NIS mungkin sudah dipakai siswa lain.')),
        );
      }
    }
  }

  Future<void> _keluarkan(Map<String, Object?> a) async {
    final nama = a['nama'] as String;
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluarkan dari kelas?'),
        content: Text('Nilai "$nama" di kelas ini akan ikut terhapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluarkan', style: TextStyle(color: Tema.bahaya)),
          ),
        ],
      ),
    );
    if (konfirmasi != true || !mounted) return;
    await RepoSiswa.keluarkanDariKelas(
      siswaId: a['siswa_id'] as int,
      kelasId: _kelasId,
    );
    await _muat();
  }

  void _aksiSiswa(Map<String, Object?> a) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Text(
              '${a['nama']}  ·  ${a['nis']}',
              style: const TextStyle(fontWeight: FontWeight.w600, color: Tema.teks),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.edit_rounded, color: Tema.unguUtama),
              title: const Text('Edit nama / NIS'),
              onTap: () {
                Navigator.pop(ctx);
                _editSiswa(a);
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_remove_rounded, color: Tema.bahaya),
              title: const Text('Keluarkan dari kelas'),
              onTap: () {
                Navigator.pop(ctx);
                _keluarkan(a);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _hapusKelas() async {
    final nama = widget.kelas['nama'] as String;
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus kelas?'),
        content: Text(
          'Kelas "$nama" beserta seluruh nilainya akan dihapus.',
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
    await RepoKelas.hapusKelas(_kelasId);
    if (!mounted) return;
    Navigator.pop(context); // kembali ke tab Siswa
  }

  @override
  Widget build(BuildContext context) {
    final namaKelas = widget.kelas['nama'] as String;
    final tingkat = widget.kelas['tingkat'] as int;
    final anggota = _anggotaTersaring();

    return Scaffold(
      body: LatarLayar(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            namaKelas,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Tema.teks,
                            ),
                          ),
                          Text(
                            'Tingkat $tingkat · ${_anggota.length} siswa',
                            style: const TextStyle(fontSize: 12, color: Tema.teksSekunder),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Menu kelas',
                      onSelected: (v) {
                        if (v == 'hapus') _hapusKelas();
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 'hapus', child: Text('Hapus kelas')),
                      ],
                      child: const Icon(Icons.more_vert_rounded),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  controller: _cariCtrl,
                  decoration: InputDecoration(
                    hintText: 'Cari nama atau NIS',
                    prefixIcon: const Icon(Icons.search_rounded),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ),
              Expanded(
                child: _memuat
                    ? const Center(child: CircularProgressIndicator(color: Tema.unguUtama))
                    : anggota.isEmpty
                        ? _emptyState()
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                            itemCount: anggota.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (context, i) => _kartuAnggota(anggota[i]),
                          ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _tambahSiswa,
        backgroundColor: Tema.unguUtama,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Tambah Siswa'),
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
            Icon(Icons.person_search_rounded, size: 56, color: Tema.unguMuda),
            const SizedBox(height: 16),
            Text(
              _kataKunci.isEmpty ? 'Belum ada siswa' : 'Tidak ditemukan',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Tema.teks),
            ),
            const SizedBox(height: 6),
            Text(
              _kataKunci.isEmpty
                  ? 'Tambahkan siswa ke kelas ini.'
                  : 'Coba kata kunci lain.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Tema.teksSekunder),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kartuAnggota(Map<String, Object?> a) {
    final nama = '${a['nama']}';
    return KartuLembut(
      margin: EdgeInsets.zero,
      child: ListTile(
        onTap: () => _aksiSiswa(a),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: Tema.unguMuda,
          child: Text(
            nama.isNotEmpty ? nama[0].toUpperCase() : '?',
            style: const TextStyle(color: Tema.unguUtama, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          '${a['nama']}',
          style: const TextStyle(fontWeight: FontWeight.w600, color: Tema.teks),
        ),
        subtitle: Text('NIS ${a['nis']}', style: const TextStyle(color: Tema.teksSekunder)),
        trailing: const Icon(Icons.chevron_right_rounded, color: Tema.teksSekunder),
      ),
    );
  }
}

/// Dialog tambah/edit siswa. Mengembalikan [_HasilSiswa] atau null bila batal.
class DialogSiswa extends StatefulWidget {
  final String? namaAwal;
  final String? nisAwal;
  const DialogSiswa({super.key, this.namaAwal, this.nisAwal});

  @override
  State<DialogSiswa> createState() => _DialogSiswaState();
}

class _DialogSiswaState extends State<DialogSiswa> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaCtrl;
  late final TextEditingController _nisCtrl;

  @override
  void initState() {
    super.initState();
    _namaCtrl = TextEditingController(text: widget.namaAwal ?? '');
    _nisCtrl = TextEditingController(text: widget.nisAwal ?? '');
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _nisCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.nisAwal != null;
    return AlertDialog(
      title: Text(isEdit ? 'Edit Siswa' : 'Tambah Siswa'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _namaCtrl,
              decoration: const InputDecoration(labelText: 'Nama'),
              textCapitalization: TextCapitalization.words,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nisCtrl,
              decoration: const InputDecoration(labelText: 'NIS'),
              keyboardType: TextInputType.number,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'NIS wajib diisi' : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(
                context,
                _HasilSiswa(_namaCtrl.text.trim(), _nisCtrl.text.trim()),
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
