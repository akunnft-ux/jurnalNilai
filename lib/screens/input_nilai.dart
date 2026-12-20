import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/sesi.dart';
import '../core/tema.dart';
import '../data/repo_kelas.dart';
import '../data/repo_mapel.dart';
import '../data/repo_nilai.dart';
import '../data/repo_siswa.dart';
import 'kelola_mapel.dart';

/// Input Nilai (PRD bagian 6.5): pilih kelas, mapel, jenis (UH/Sumatif),
/// isi skor tiap siswa, lalu simpan (upsert) atau hapus (sel dikosongkan).
///
/// [initialKelasId], [initialMapelId], dan [initialUrutan] opsional — dipakai
/// tombol "+ UH" di Rekap untuk membuka input pada UH berikutnya.
class InputNilai extends StatefulWidget {
  final int? initialKelasId;
  final int? initialMapelId;
  final int? initialUrutan;

  const InputNilai({
    super.key,
    this.initialKelasId,
    this.initialMapelId,
    this.initialUrutan,
  });

  @override
  State<InputNilai> createState() => _InputNilaiState();
}

class _InputNilaiState extends State<InputNilai> {
  List<Map<String, Object?>> _kelas = [];
  List<Map<String, Object?>> _mapel = [];
  int? _kelasId;
  int? _mapelId;
  String _jenis = 'UH';
  int _urutan = 1;
  DateTime _tanggal = DateTime.now();
  int _periodeKeSesi = 1;
  final TextEditingController _materiCtrl = TextEditingController();

  List<Map<String, Object?>> _anggota = [];
  final List<TextEditingController> _skorCtrl = [];
  final Map<int, String> _errors = {};
  bool _memuat = true;
  bool _menyimpan = false;
  bool _dimuat = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_dimuat) {
      _dimuat = true;
      _muatAwal();
    }
  }

  @override
  void dispose() {
    _materiCtrl.dispose();
    for (final c in _skorCtrl) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _muatAwal() async {
    final sesi = context.read<Sesi>();
    _periodeKeSesi = sesi.periodeKe;
    final kelas = await RepoKelas.daftarKelasSesi(sesi.tahunAjaranId ?? 0, sesi.programId ?? 0);
    final mapel = await RepoMapel.daftarMapel();
    if (!mounted) return;

    int? kelasId;
    if (widget.initialKelasId != null &&
        kelas.any((k) => k['id'] == widget.initialKelasId)) {
      kelasId = widget.initialKelasId;
    }
    int? mapelId;
    if (widget.initialMapelId != null &&
        mapel.any((m) => m['id'] == widget.initialMapelId)) {
      mapelId = widget.initialMapelId;
    }
    var jenis = 'UH';
    var urutan = 1;
    if (widget.initialUrutan != null) {
      jenis = 'UH';
      final u = widget.initialUrutan!;
      urutan = u < 1 ? 1 : (u > 10 ? 10 : u);
    }

    setState(() {
      _kelas = kelas;
      _mapel = mapel;
      _kelasId = kelasId;
      _mapelId = mapelId;
      _jenis = jenis;
      _urutan = urutan;
      _memuat = false;
    });

    if (_kelasId != null) {
      await _muatAnggota();
      await _preloadSkor();
    }
  }

  Future<void> _pilihKelas(int kelasId) async {
    setState(() {
      _kelasId = kelasId;
      _mapelId = null;
      _errors.clear();
    });
    await _muatAnggota();
  }

  Future<void> _muatAnggota() async {
    _bersihkanKontroler();
    if (_kelasId == null) {
      setState(() => _anggota = []);
      return;
    }
    final anggota = await RepoSiswa.daftarAnggota(_kelasId!);
    if (!mounted) return;
    setState(() => _anggota = anggota);
    _buatKontrolerSkor();
  }

  void _bersihkanKontroler() {
    for (final c in _skorCtrl) {
      c.dispose();
    }
    _skorCtrl.clear();
  }

  void _buatKontrolerSkor() {
    _bersihkanKontroler();
    for (var i = 0; i < _anggota.length; i++) {
      _skorCtrl.add(TextEditingController());
    }
  }

  /// Mengisi ulang kolom skor dengan nilai yang sudah ada untuk
  /// kelas x mapel x periode x jenis x urutan terpilih.
  Future<void> _preloadSkor() async {
    if (_kelasId == null || _mapelId == null || _anggota.isEmpty) return;
    final terisi = await RepoNilai.skorTerisi(
      kelasId: _kelasId!,
      mapelId: _mapelId!,
      periodeKe: _periodeKeSesi,
      jenis: _jenis,
      urutan: _urutan,
    );
    if (!mounted) return;
    setState(() {
      _errors.clear();
      for (var i = 0; i < _anggota.length; i++) {
        final anggotaId = _anggota[i]['anggota_id'] as int;
        final skor = terisi[anggotaId];
        _skorCtrl[i].text = skor != null ? formatAngka(skor) : '';
      }
    });
  }

  /// Menentukan jenis+urutan default: UH berikutnya yang belum dipakai,
  /// atau Sumatif bila 10 UH sudah semua (PRD bagian 6.5).
  Future<void> _tentukanDefaultJenis() async {
    if (_kelasId == null || _mapelId == null) return;
    final tertinggi = await RepoNilai.uhTerpakaiTinggi(
      kelasId: _kelasId!,
      mapelId: _mapelId!,
      periodeKe: _periodeKeSesi,
    );
    if (!mounted) return;
    setState(() {
      if (tertinggi < 10) {
        _jenis = 'UH';
        _urutan = tertinggi + 1;
      } else {
        _jenis = 'SUMATIF';
        _urutan = 1;
      }
    });
    await _preloadSkor();
  }

  String get _nilaiJenisTerpilih => _jenis == 'UH' ? 'UH:$_urutan' : 'SUM:1';

  Future<void> _onJenisChanged(String? nilai) async {
    if (nilai == null) return;
    if (nilai == 'SUM:1') {
      setState(() {
        _jenis = 'SUMATIF';
        _urutan = 1;
      });
    } else {
      final bagian = nilai.split(':');
      setState(() {
        _jenis = 'UH';
        _urutan = int.parse(bagian[1]);
      });
    }
    await _preloadSkor();
  }

  Future<void> _pilihTanggal() async {
    final terpilih = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (terpilih != null && mounted) {
      setState(() => _tanggal = terpilih);
    }
  }

  Future<void> _tambahMapel() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const KelolaMapel()),
    );
    final mapel = await RepoMapel.daftarMapel();
    if (!mounted) return;
    setState(() {
      _mapel = mapel;
      _mapelId = null;
    });
  }

  Future<void> _simpan() async {
    if (_kelasId == null || _mapelId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih kelas dan mapel terlebih dahulu')),
      );
      return;
    }
    if (_anggota.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kelas ini belum punya siswa')),
      );
      return;
    }
    setState(() {
      _menyimpan = true;
      _errors.clear();
    });

    final periodeKe = _periodeKeSesi;
    final mapelId = _mapelId!;
    final jenis = _jenis;
    final urutan = _urutan;
    final tanggalStr = DateFormat('yyyy-MM-dd').format(_tanggal);
    final materi = _materiCtrl.text.trim().isEmpty ? null : _materiCtrl.text.trim();
    var tersimpan = 0, dihapus = 0, gagal = 0;

    for (var i = 0; i < _anggota.length; i++) {
      final anggotaId = _anggota[i]['anggota_id'] as int;
      final teks = _skorCtrl[i].text;
      if (teks.trim().isEmpty) {
        await RepoNilai.hapusNilai(
          anggotaKelasId: anggotaId,
          mapelId: mapelId,
          periodeKe: periodeKe,
          jenis: jenis,
          urutan: urutan,
        );
        dihapus++;
        continue;
      }
      final skor = parseDesimal(teks);
      if (skor == null || skor < 0 || skor > 100) {
        _errors[anggotaId] = 'Skor harus 0 sampai 100';
        gagal++;
        continue;
      }
      await RepoNilai.simpanNilai(
        anggotaKelasId: anggotaId,
        mapelId: mapelId,
        periodeKe: periodeKe,
        jenis: jenis,
        urutan: urutan,
        skor: skor,
        tanggal: tanggalStr,
        materi: materi,
      );
      tersimpan++;
    }

    if (!mounted) return;
    setState(() => _menyimpan = false);

    if (tersimpan + dihapus > 0) {
      context.read<Sesi>().tingkatkanData();
    }
    final pesan = 'Tersimpan: $tersimpan · Dihapus: $dihapus'
        '${gagal > 0 ? ' · Gagal: $gagal' : ''}';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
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
                        'Input Nilai',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _memuat
                    ? const Center(child: CircularProgressIndicator(color: Tema.unguUtama))
                    : _kelas.isEmpty
                        ? _emptyState('Belum ada kelas', 'Buat kelas dulu di tab Siswa.')
                        : _formDanDaftar(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState(String judul, String subtitle) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.edit_note_rounded, size: 56, color: Tema.unguMuda),
            const SizedBox(height: 16),
            Text(
              judul,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Tema.teks),
            ),
            const SizedBox(height: 6),
            Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Tema.teksSekunder)),
          ],
        ),
      ),
    );
  }

  Widget _formDanDaftar() {
    final siap = _kelasId != null && _mapelId != null;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        _dropdownKelas(),
        const SizedBox(height: 12),
        _dropdownMapel(),
        const SizedBox(height: 12),
        _dropdownJenis(),
        const SizedBox(height: 12),
        _barisTanggalMateri(),
        const SizedBox(height: 16),
        if (siap) ...[
          if (_anggota.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text('Kelas ini belum punya siswa.', textAlign: TextAlign.center),
            )
          else
            for (var i = 0; i < _anggota.length; i++) _barisSiswa(i),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _menyimpan ? null : _simpan,
            child: _menyimpan
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                  )
                : const Text('Simpan'),
          ),
        ],
      ],
    );
  }

  Widget _dropdownKelas() {
    return DropdownButtonFormField<int>(
      value: _kelasId,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Kelas',
        prefixIcon: Icon(Icons.groups_rounded),
      ),
      hint: const Text('Pilih kelas'),
      items: [
        for (final k in _kelas)
          DropdownMenuItem(value: k['id'] as int, child: Text('${k['nama']}')),
      ],
      onChanged: (v) {
        if (v != null) _pilihKelas(v);
      },
    );
  }

  Widget _dropdownMapel() {
    return DropdownButtonFormField<String>(
      value: _mapelId?.toString(),
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Mapel',
        prefixIcon: Icon(Icons.menu_book_rounded),
      ),
      hint: const Text('Pilih mapel'),
      items: [
        for (final m in _mapel)
          DropdownMenuItem(value: '${m['id']}', child: Text('${m['nama']}')),
        const DropdownMenuItem(
          value: '__tambah',
          child: Row(
            children: [
              Icon(Icons.add_circle_outline_rounded, size: 18, color: Tema.unguUtama),
              SizedBox(width: 8),
              Text('+ Tambah Mapel', style: TextStyle(color: Tema.unguUtama)),
            ],
          ),
        ),
      ],
      onChanged: (v) async {
        if (v == null) return;
        if (v == '__tambah') {
          await _tambahMapel();
          return;
        }
        setState(() => _mapelId = int.parse(v));
        await _tentukanDefaultJenis();
      },
    );
  }

  Widget _dropdownJenis() {
    final aktif = _kelasId != null && _mapelId != null;
    return DropdownButtonFormField<String>(
      value: aktif ? _nilaiJenisTerpilih : null,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Jenis nilai',
        prefixIcon: Icon(Icons.tag_rounded),
      ),
      hint: Text(aktif ? 'Pilih jenis' : 'Pilih kelas & mapel dulu'),
      items: [
        for (int i = 1; i <= 10; i++)
          DropdownMenuItem(value: 'UH:$i', child: Text('UH ke-$i')),
        const DropdownMenuItem(value: 'SUM:1', child: Text('Sumatif')),
      ],
      onChanged: aktif ? _onJenisChanged : null,
    );
  }

  Widget _barisTanggalMateri() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: InkWell(
            onTap: _pilihTanggal,
            borderRadius: BorderRadius.circular(14),
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Tanggal',
                prefixIcon: Icon(Icons.event_rounded),
              ),
              child: Text(DateFormat('dd/MM/yyyy').format(_tanggal)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TextField(
            controller: _materiCtrl,
            decoration: const InputDecoration(
              labelText: 'Materi (ops.)',
              prefixIcon: Icon(Icons.description_rounded),
            ),
          ),
        ),
      ],
    );
  }

  Widget _barisSiswa(int i) {
    final a = _anggota[i];
    final anggotaId = a['anggota_id'] as int;
    final error = _errors[anggotaId];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${a['nama']}',
                  style: const TextStyle(fontWeight: FontWeight.w600, color: Tema.teks),
                ),
                Text('NIS ${a['nis']}', style: const TextStyle(fontSize: 12, color: Tema.teksSekunder)),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(error, style: const TextStyle(fontSize: 11, color: Tema.bahaya)),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 90,
            child: TextField(
              controller: _skorCtrl[i],
              textAlign: TextAlign.center,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: error != null ? Tema.bahaya : const Color(0xFFE5E1F0),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
