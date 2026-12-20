import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/sesi.dart';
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
  bool _sibuk = false;
  String _kataKunci = '';

  static const String _awalanNisOtomatis = 'AUTO-';

  int get _kelasId => widget.kelas['id'] as int;

  /// NIS pengganti bila user tidak mengisi. Unik per kelas + penanda baris,
  /// sehingga import ulang file yang sama tidak membuat duplikat.
  String _nisOtomatis([String? penanda]) =>
      '$_awalanNisOtomatis$_kelasId-${penanda ?? DateTime.now().microsecondsSinceEpoch}';

  String _tampilNis(Object? nis) {
    final s = '${nis ?? ''}';
    return s.startsWith(_awalanNisOtomatis) ? '—' : s;
  }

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

    // NIS boleh kosong. Jika diisi dan sudah ada, pakai siswa itu
    // (dengan konfirmasi); jika belum, buat baru.
    int siswaId;
    if (hasil.nis.isEmpty) {
      siswaId = await RepoSiswa.tambahSiswa(nis: _nisOtomatis(), nama: hasil.nama);
    } else {
      final existing = await RepoSiswa.cariByNis(hasil.nis);
      if (!mounted) return;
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
    // NIS boleh kosong. Bila dikosongkan, pertahankan penanda otomatis lama
    // atau buat yang baru agar tetap unik di tabel siswa.
    final nisLama = '${a['nis'] ?? ''}';
    final nis = hasil.nis.isEmpty
        ? (nisLama.startsWith(_awalanNisOtomatis)
            ? nisLama
            : _nisOtomatis())
        : hasil.nis;
    try {
      await RepoSiswa.ubahSiswa(
        id: a['siswa_id'] as int,
        nis: nis,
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
              '${a['nama']}  ·  ${_tampilNis(a['nis'])}',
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

  // ---------------------- Import / Template siswa (xlsx) ----------------------

  void _pesan(String teks) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  String _namaBerkasTemplate() {
    final namaKelas = (widget.kelas['nama'] as String)
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    // Sertakan id kelas agar dua kelas bernama sama (atau nama yang
    // tersanitasi sama) tidak menghasilkan nama berkas yang bentrok.
    return 'Template_Siswa_${namaKelas}_${_kelasId}.xlsx';
  }

  Uint8List _bangunTemplateSiswa() {
    final excel = Excel.createExcel();
    excel.rename('Sheet1', 'Siswa');
    final sheet = excel['Siswa'];

    void isi(String alamat, CellValue? nilai) {
      sheet.updateCell(CellIndex.indexByString(alamat), nilai);
    }

    // Header (baris 1)
    isi('A1', TextCellValue('No'));
    isi('B1', TextCellValue('NIS'));
    isi('C1', TextCellValue('Nama'));
    // Penanda kelas: dipakai saat import untuk menolak file template lama
    // dari kelas lain yang tidak sengaja dipakai ulang.
    isi('D1', TextCellValue('Kelas: ${widget.kelas['nama']} (id ${_kelasId})'));
    isi('E1', TextCellValue('NIS boleh dikosongkan; Nama wajib diisi'));

    // Contoh baris kosong bernomor agar jelas cara mengisi
    for (var i = 0; i < 20; i++) {
      final r = 2 + i; // mulai baris 2
      isi('A$r', IntCellValue(i + 1));
    }

    return Uint8List.fromList(excel.encode()!);
  }

  Future<void> _tawarkanBerkas(Uint8List bytes, String namaFile) async {
    if (!mounted) return;
    const mime = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    final aksi = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 14),
            Text(namaFile,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w600, color: Tema.teks)),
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
        dialogTitle: 'Simpan template siswa',
        fileName: namaFile,
        bytes: bytes,
      );
      if (uri != null) _pesan('Berkas tersimpan');
    } else if (aksi == 'bagikan') {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, mimeType: mime)],
          fileNameOverrides: [namaFile],
          text: 'Template data siswa',
        ),
      );
    }
  }

  Future<void> _unduhTemplateSiswa() async {
    try {
      final bytes = _bangunTemplateSiswa();
      await _tawarkanBerkas(bytes, _namaBerkasTemplate());
    } catch (e) {
      _pesan('Gagal membuat template: $e');
    }
  }

  String? _teksSel(CellValue? v) {
    if (v == null) return null;
    if (v is TextCellValue) return v.value.text?.trim();
    if (v is IntCellValue) return '${v.value}';
    if (v is DoubleCellValue) {
      final d = v.value;
      if (d == d.roundToDouble()) return d.toInt().toString();
      return d.toString();
    }
    return v.toString().trim();
  }

  Future<void> _importSiswa() async {
    setState(() => _sibuk = true);
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
      );
      if (picked.isEmpty) {
        if (mounted) setState(() => _sibuk = false);
        return;
      }
      final bytes = await picked.first.readAsBytes();
      final excel = Excel.decodeBytes(bytes);
      if (excel.tables.isEmpty) {
        _pesan('Berkas tidak berisi sheet');
        if (mounted) setState(() => _sibuk = false);
        return;
      }
      final sheet = excel.tables.values.first;

      // Susun grid [rowIndex][colIndex] = Data
      final grid = <int, Map<int, CellValue?>>{};
      for (final row in sheet.rows) {
        for (final cell in row) {
          if (cell == null) continue;
          grid.putIfAbsent(cell.rowIndex, () => <int, CellValue?>{})[cell.columnIndex] =
              cell.value;
        }
      }

      // Cari baris header: kolom B berisi "NIS" (case-insensitive)
      int? headerRow;
      for (final entry in grid.entries) {
        final v = _teksSel(entry.value[1]);
        if (v != null && v.toUpperCase() == 'NIS') {
          headerRow = entry.key;
          break;
        }
      }
      // Fallback: anggap baris pertama (index 0) adalah header
      headerRow ??= grid.keys.isEmpty ? null : (grid.keys.toList()..sort()).first;
      if (headerRow == null) {
        _pesan('Format file tidak dikenali (header NIS tidak ditemukan)');
        if (mounted) setState(() => _sibuk = false);
        return;
      }
      final int hr = headerRow;

      // Tolak template yang diunduh dari kelas lain (kasus file lama
      // dipakai ulang). File buatan manual tanpa penanda tetap diterima.
      final penanda = _teksSel(grid[hr]?[3]);
      if (penanda != null) {
        final cocok = RegExp(r'id\s*(\d+)').firstMatch(penanda);
        if (cocok != null) {
          final idFile = int.tryParse(cocok.group(1) ?? '');
          if (idFile != null && idFile != _kelasId) {
            _pesan('File ini adalah template kelas lain (id $idFile). '
                'Unduh template dari kelas yang bersangkutan.');
            if (mounted) setState(() => _sibuk = false);
            return;
          }
        }
      }

      final rowIndices = grid.keys.where((r) => r > hr).toList()..sort();

      var barisDiproses = 0;
      var ditambah = 0;
      var sudahAda = 0;
      var diperbarui = 0;
      var nisOtomatis = 0;
      final gagal = <String>[];

      for (final r in rowIndices) {
        final baris = grid[r]!;
        final nis = (_teksSel(baris[1]) ?? '').trim();
        final nama = (_teksSel(baris[2]) ?? '').trim();
        if (nis.isEmpty && nama.isEmpty) continue; // baris kosong
        if (nama.isEmpty) {
          gagal.add('Baris ${r + 1}: Nama wajib diisi');
          continue;
        }
        // NIS tidak wajib. Bila kosong, beri penanda internal yang unik per
        // kelas dan nomor baris, agar import ulang tidak membuat duplikat.
        final nisEfektif = nis.isEmpty ? _nisOtomatis('r${r + 1}') : nis;
        if (nis.isEmpty) nisOtomatis++;
        barisDiproses++;
        try {
          // Cari siswa existing berdasarkan NIS; bila belum ada buat baru.
          // NIS bersifat unik secara global, jadi NIS yang sama = siswa yang
          // sama. Nama di Excel dijadikan sumber kebenaran: bila berbeda,
          // data lama diperbarui (sebelumnya nama lama diam-diam dipakai,
          // sehingga hasil import tidak sesuai dengan file yang diisi user).
          final existing = await RepoSiswa.cariByNis(nisEfektif);
          int siswaId;
          if (existing != null) {
            siswaId = existing['id'] as int;
            final namaLama = (existing['nama'] as String?) ?? '';
            if (namaLama != nama) {
              await RepoSiswa.ubahSiswa(id: siswaId, nis: nisEfektif, nama: nama);
              diperbarui++;
            }
          } else {
            siswaId = await RepoSiswa.tambahSiswa(nis: nisEfektif, nama: nama);
          }
          final anggota = await RepoSiswa.sudahAnggota(siswaId: siswaId, kelasId: _kelasId);
          if (anggota) {
            sudahAda++;
          } else {
            await RepoSiswa.tambahKeKelas(siswaId: siswaId, kelasId: _kelasId);
            ditambah++;
          }
        } catch (e) {
          gagal.add('Baris ${r + 1}: $e');
        }
      }

      if (!mounted) return;
      setState(() => _sibuk = false);
      await _muat();
      if (!mounted) return;
      // Refresh data Beranda (jumlah anggota berubah).
      context.read<Sesi>().tingkatkanData();
      _tampilkanRingkasanImport(
        barisDiproses,
        ditambah,
        sudahAda,
        diperbarui,
        nisOtomatis,
        gagal,
      );
    } catch (e) {
      if (mounted) setState(() => _sibuk = false);
      _pesan('Gagal import: $e');
    }
  }

  void _tampilkanRingkasanImport(
    int baris,
    int ditambah,
    int sudahAda,
    int diperbarui,
    int nisOtomatis,
    List<String> gagal,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hasil import siswa'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Baris diproses: $baris'),
              Text('Siswa ditambahkan: $ditambah'),
              Text('Sudah ada di kelas (dilewati): $sudahAda'),
              Text('Nama diperbarui dari Excel: $diperbarui'),
              Text('NIS kosong (ditandai otomatis): $nisOtomatis'),
              Text('Gagal: ${gagal.length}'),
              if (diperbarui > 0) ...[
                const SizedBox(height: 8),
                const Text(
                  'Catatan: NIS unik secara global. Nama yang diperbarui juga '
                  'berlaku untuk siswa dengan NIS sama di kelas lain.',
                  style: TextStyle(fontSize: 12, color: Tema.teksSekunder),
                ),
              ],
              if (nisOtomatis > 0) ...[
                const SizedBox(height: 8),
                const Text(
                  'Siswa tanpa NIS diberi penanda internal agar tetap tersimpan. '
                  'Di daftar siswa, NIS-nya ditampilkan sebagai "—".',
                  style: TextStyle(fontSize: 12, color: Tema.teksSekunder),
                ),
              ],
              if (gagal.isNotEmpty) ...[
                const SizedBox(height: 10),
                const Text('Rincian (maksimal 20):',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                for (final g in gagal.take(20))
                  Text(g, style: const TextStyle(fontSize: 12, color: Tema.bahaya)),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
        ],
      ),
    );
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
                        if (v == 'template') _unduhTemplateSiswa();
                        if (v == 'impor') _importSiswa();
                        if (v == 'hapus') _hapusKelas();
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'template', child: Text('Unduh template siswa (.xlsx)')),
                        PopupMenuItem(value: 'impor', child: Text('Import siswa dari Excel')),
                        PopupMenuDivider(),
                        PopupMenuItem(value: 'hapus', child: Text('Hapus kelas', style: TextStyle(color: Tema.bahaya))),
                      ],
                      icon: const Icon(Icons.more_vert_rounded),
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
              if (_sibuk)
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 6),
                  child: LinearProgressIndicator(color: Tema.unguUtama),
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
        subtitle: Text(
          'NIS ${_tampilNis(a['nis'])}',
          style: const TextStyle(color: Tema.teksSekunder),
        ),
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
              decoration: const InputDecoration(
                labelText: 'NIS (opsional)',
                hintText: 'Boleh dikosongkan',
              ),
              keyboardType: TextInputType.number,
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
