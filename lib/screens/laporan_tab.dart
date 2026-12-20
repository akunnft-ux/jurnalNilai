import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/format.dart';
import '../core/hitung.dart';
import '../core/sesi.dart';
import '../core/tema.dart';
import '../data/repo_kelas.dart';
import '../data/repo_mapel.dart';
import '../data/repo_nilai.dart';
import '../data/repo_siswa.dart';
import '../data/repo_tahun.dart';

const String _mimeXlsx =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

// ---------------------------------------------------------------------------
// Model data untuk xlsx
// ---------------------------------------------------------------------------

class _SiswaLaporan {
  final String nis;
  final String nama;
  final Map<int, double> uh;
  final double? sumatif;
  const _SiswaLaporan({
    required this.nis,
    required this.nama,
    required this.uh,
    this.sumatif,
  });
}

class _DataLaporan {
  final String tahunAjaran;
  final String kelas;
  final String mapel;
  final int periode;
  final int bobotUh;
  final int bobotSumatif;
  final int kkm;
  final int semesterKe;
  final List<_SiswaLaporan> siswa;

  const _DataLaporan({
    required this.tahunAjaran,
    required this.kelas,
    required this.mapel,
    required this.periode,
    required this.bobotUh,
    required this.bobotSumatif,
    required this.kkm,
    required this.semesterKe,
    required this.siswa,
  });
}

class _HasilImpor {
  final int barisDiproses;
  final int nilaiTersimpan;
  final List<String> gagal;
  const _HasilImpor(this.barisDiproses, this.nilaiTersimpan, this.gagal);
}

// ---------------------------------------------------------------------------
// Helper xlsx
// ---------------------------------------------------------------------------

// Huruf kolom dari indeks 0-based (0 -> A, 1 -> B, ... 16 -> Q).
String _hurufKolom(int i) => String.fromCharCode(65 + i);

// Membangun workbook sheet `Nilai` sesuai PRD bagian 7.
Uint8List _bangunXlsx(_DataLaporan d, {required bool template}) {
  final excel = Excel.createExcel();
  excel.rename('Sheet1', 'Nilai');
  final sheet = excel['Nilai'];

  void isiSel(String alamat, CellValue? nilai) {
    sheet.updateCell(CellIndex.indexByString(alamat), nilai);
  }

  // Metadata (label di kolom A, isi di kolom B).
  isiSel('A1', TextCellValue('Tahun ajaran'));
  isiSel('B1', TextCellValue(d.tahunAjaran));
  isiSel('A2', TextCellValue('Kelas'));
  isiSel('B2', TextCellValue(d.kelas));
  isiSel('A3', TextCellValue('Mapel'));
  isiSel('B3', TextCellValue(d.mapel));
  isiSel('A4', TextCellValue('Periode'));
  isiSel('B4', IntCellValue(d.periode));
  isiSel('A5', TextCellValue('Bobot UH (%)'));
  isiSel('B5', IntCellValue(d.bobotUh));
  isiSel('A6', TextCellValue('Bobot Sumatif (%)'));
  isiSel('B6', IntCellValue(d.bobotSumatif));
  isiSel('A7', TextCellValue('KKM'));
  isiSel('B7', IntCellValue(d.kkm));

  // Header baris 8.
  const header = [
    'No', 'NIS', 'Nama',
    'UH1', 'UH2', 'UH3', 'UH4', 'UH5', 'UH6', 'UH7', 'UH8', 'UH9', 'UH10',
    'SUMATIF', 'RATA_UH', 'NILAI_AKHIR', 'STATUS',
  ];
  for (var i = 0; i < header.length; i++) {
    isiSel('${_hurufKolom(i)}8', TextCellValue(header[i]));
  }

  // Data mulai baris 9.
  for (var j = 0; j < d.siswa.length; j++) {
    final s = d.siswa[j];
    final r = 9 + j;
    isiSel('A$r', IntCellValue(j + 1));
    isiSel('B$r', TextCellValue(s.nis));
    isiSel('C$r', TextCellValue(s.nama));
    for (var u = 1; u <= 10; u++) {
      final skor = template ? null : s.uh[u];
      if (skor != null) {
        isiSel('${_hurufKolom(2 + u)}$r', DoubleCellValue(skor));
      }
    }
    final sum = template ? null : s.sumatif;
    if (sum != null) {
      isiSel('N$r', DoubleCellValue(sum));
    }
    // Kolom hasil (O, P, Q) memakai rumus Excel.
    isiSel('O$r', FormulaCellValue('=IFERROR(AVERAGE(D$r:M$r),"")'));
    isiSel(
      'P$r',
      FormulaCellValue(
        '=IF(OR(O$r="",N$r=""),"",ROUND(\$B\$5/100*O$r+\$B\$6/100*N$r,2))',
      ),
    );
    isiSel(
      'Q$r',
      FormulaCellValue(
        '=IF(P$r="","Belum lengkap",IF(P$r>=\$B\$7,"Tuntas","Remedial"))',
      ),
    );
  }

  final bytes = excel.encode();
  if (bytes == null) {
    throw StateError('Gagal membuat berkas xlsx');
  }
  return Uint8List.fromList(bytes);
}

// Baca nilai sel sebagai teks (NIS/header).
String? _teks(CellValue? v) {
  if (v is TextCellValue) return v.value.text;
  if (v is IntCellValue) return '${v.value}';
  if (v is DoubleCellValue) {
    final double d = v.value;
    return d == d.roundToDouble() ? '${d.toInt()}' : '$d';
  }
  return null;
}

// Baca nilai sel sebagai angka (UH/Sumatif).
double? _angka(CellValue? v) {
  if (v is IntCellValue) return v.value.toDouble();
  if (v is DoubleCellValue) return v.value;
  if (v is TextCellValue) return parseDesimal(v.value.text ?? '');
  return null;
}

// Impor nilai dari bytes xlsx. Kelas/mapel/periode dari pilihan layar.
Future<_HasilImpor> _imporXlsx(
  Uint8List bytes,
  Map<String, int> nisKeAnggota, {
  required int mapelId,
  required int periodeKe,
}) async {
  final excel = Excel.decodeBytes(bytes);
  if (excel.tables.isEmpty) {
    return const _HasilImpor(0, 0, ['Berkas tidak memiliki sheet']);
  }
  final sheet = excel.tables.values.first;

  // susun grid [rowIndex][columnIndex] = nilai
  final grid = <int, Map<int, CellValue?>>{};
  for (final row in sheet.rows) {
    for (final cell in row) {
      if (cell == null) continue;
      grid.putIfAbsent(cell.rowIndex, () => <int, CellValue?>{})[cell.columnIndex] =
          cell.value;
    }
  }

  // cari baris header: kolom B (indeks 1) bertuliskan NIS
  int? headerRow;
  for (final entry in grid.entries) {
    final v = entry.value[1];
    if (v is TextCellValue && (v.value.text ?? '').trim().toUpperCase() == 'NIS') {
      headerRow = entry.key;
      break;
    }
  }
  if (headerRow == null) {
    return const _HasilImpor(0, 0, ['Baris header NIS tidak ditemukan']);
  }
  final int hr = headerRow;
  final rowIndices = grid.keys.where((r) => r > hr).toList()..sort();
  var barisDiproses = 0;
  var nilaiTersimpan = 0;
  final gagal = <String>[];

  for (final r in rowIndices) {
    final baris = grid[r]!;
    final nis = (_teks(baris[1]) ?? '').trim();
    if (nis.isEmpty) continue; // baris kosong
    final anggotaId = nisKeAnggota[nis];
    if (anggotaId == null) {
      gagal.add('Baris ${r + 1}: NIS $nis tidak ada di kelas');
      continue;
    }
    barisDiproses++;
    // UH1-UH10 di kolom D-M (indeks 3-12).
    for (var u = 1; u <= 10; u++) {
      final v = baris[2 + u];
      if (v == null) continue; // sel kosong -> dilewati
      final skor = _angka(v);
      if (skor == null || skor < 0 || skor > 100) {
        gagal.add('Baris ${r + 1}: UH$u bukan angka 0-100');
        continue;
      }
      await RepoNilai.simpanNilai(
        anggotaKelasId: anggotaId,
        mapelId: mapelId,
        periodeKe: periodeKe,
        jenis: 'UH',
        urutan: u,
        skor: skor,
      );
      nilaiTersimpan++;
    }
    // SUMATIF di kolom N (indeks 13).
    final vSum = baris[13];
    if (vSum != null) {
      final skor = _angka(vSum);
      if (skor == null || skor < 0 || skor > 100) {
        gagal.add('Baris ${r + 1}: Sumatif bukan angka 0-100');
      } else {
        await RepoNilai.simpanNilai(
          anggotaKelasId: anggotaId,
          mapelId: mapelId,
          periodeKe: periodeKe,
          jenis: 'SUMATIF',
          urutan: 1,
          skor: skor,
        );
        nilaiTersimpan++;
      }
    }
  }
  return _HasilImpor(barisDiproses, nilaiTersimpan, gagal);
}

// ---------------------------------------------------------------------------
// Layar Laporan
// ---------------------------------------------------------------------------

/// Tab Laporan (PRD bagian 6.7 dan 7): unduh template, import, dan export xlsx.
class LaporanTab extends StatefulWidget {
  const LaporanTab({super.key});

  @override
  State<LaporanTab> createState() => _LaporanTabState();
}

class _LaporanTabState extends State<LaporanTab> {
  List<Map<String, Object?>> _kelas = [];
  List<Map<String, Object?>> _mapel = [];
  int? _kelasId;
  int? _mapelId;
  bool _memuat = true;
  bool _dimuat = false;
  bool _sibuk = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_dimuat) {
      _dimuat = true;
      _muat();
    }
  }

  Future<void> _muat() async {
    final sesi = context.read<Sesi>();
    final kelas =
        await RepoKelas.daftarKelasSesi(sesi.tahunAjaranId ?? 0, sesi.programId ?? 0);
    final mapel = await RepoMapel.daftarMapel();
    if (!mounted) return;
    setState(() {
      _kelas = kelas;
      _mapel = mapel;
      _memuat = false;
    });
  }

  void _pesan(String teks) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  bool _siap() {
    if (_kelasId == null || _mapelId == null) {
      _pesan('Pilih kelas dan mapel terlebih dahulu');
      return false;
    }
    return true;
  }

  Future<_DataLaporan> _kumpulkanData({required bool denganNilai}) async {
    final sesi = context.read<Sesi>();
    final ta = await RepoTahun.byId(sesi.tahunAjaranId ?? 0);
    final kelas = await RepoKelas.kelasById(_kelasId!);
    final mapel = await RepoMapel.mapelById(_mapelId!);
    final anggota = await RepoSiswa.daftarAnggota(_kelasId!);
    final kkm = await RepoMapel.kkmUntuk(sesi.tahunAjaranId ?? 0, _mapelId!);

    final uhPerAnggota = <int, Map<int, double>>{};
    final sumatifPerAnggota = <int, double>{};
    if (denganNilai) {
      final nilai = await RepoNilai.nilaiRekap(
        kelasId: _kelasId!,
        mapelId: _mapelId!,
        periodeKe: sesi.periodeKe,
      );
      for (final n in nilai) {
        final skor = (n['skor'] as num?)?.toDouble();
        if (skor == null) continue;
        final akId = n['anggota_kelas_id'] as int;
        if (n['jenis'] == 'UH') {
          uhPerAnggota.putIfAbsent(akId, () => <int, double>{})[n['urutan'] as int] = skor;
        } else if (n['jenis'] == 'SUMATIF') {
          sumatifPerAnggota[akId] = skor;
        }
      }
    }

    final siswa = <_SiswaLaporan>[];
    for (final a in anggota) {
      final akId = a['anggota_id'] as int;
      siswa.add(_SiswaLaporan(
        nis: '${a['nis']}',
        nama: '${a['nama']}',
        uh: uhPerAnggota[akId] ?? const <int, double>{},
        sumatif: sumatifPerAnggota[akId],
      ));
    }
    siswa.sort((x, y) => x.nama.compareTo(y.nama));

    final tingkat = kelas?['tingkat'] as int? ?? 1;
    return _DataLaporan(
      tahunAjaran: '${ta?['nama'] ?? ''}',
      kelas: '${kelas?['nama'] ?? ''}',
      mapel: '${mapel?['nama'] ?? ''}',
      periode: sesi.periodeKe,
      bobotUh: (ta?['bobot_uh'] as int?) ?? 60,
      bobotSumatif: (ta?['bobot_sumatif'] as int?) ?? 40,
      kkm: kkm,
      semesterKe: semesterKe(tingkat, sesi.periodeKe, sesi.periodePerTahun),
      siswa: siswa,
    );
  }

  String _namaBerkas(String prefiks, _DataLaporan d) {
    String aman(String s) => s.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final tahun = d.tahunAjaran.replaceAll('/', '-');
    return '${prefiks}_${aman(d.kelas)}_${aman(d.mapel)}_S${d.semesterKe}_$tahun.xlsx';
  }

  Future<void> _unduhTemplate() async {
    if (!_siap()) return;
    setState(() => _sibuk = true);
    try {
      final data = await _kumpulkanData(denganNilai: false);
      final bytes = _bangunXlsx(data, template: true);
      await _tawarkan(bytes, _namaBerkas('Template', data));
    } catch (e) {
      _pesan('Gagal membuat template: $e');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _ekspor() async {
    if (!_siap()) return;
    setState(() => _sibuk = true);
    try {
      final data = await _kumpulkanData(denganNilai: true);
      final bytes = _bangunXlsx(data, template: false);
      await _tawarkan(bytes, _namaBerkas('Nilai', data));
    } catch (e) {
      _pesan('Gagal export: $e');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _impor() async {
    if (!_siap()) return;
    setState(() => _sibuk = true);
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
      );
      if (files.isEmpty) {
        if (mounted) setState(() => _sibuk = false);
        return;
      }
      final bytes = await files.first.readAsBytes();
      if (!mounted) return;
      final sesi = context.read<Sesi>();
      final anggota = await RepoSiswa.daftarAnggota(_kelasId!);
      final nisKeAnggota = <String, int>{};
      for (final a in anggota) {
        nisKeAnggota['${a['nis']}'] = a['anggota_id'] as int;
      }
      final hasil = await _imporXlsx(
        bytes,
        nisKeAnggota,
        mapelId: _mapelId!,
        periodeKe: sesi.periodeKe,
      );
      if (!mounted) return;
      _tampilRingkasan(hasil);
      context.read<Sesi>().tingkatkanData();
    } catch (e) {
      _pesan('Berkas ini bukan backup/berkas xlsx yang valid: $e');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  void _tampilRingkasan(_HasilImpor h) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hasil import'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Baris diproses: ${h.barisDiproses}'),
              Text('Nilai tersimpan: ${h.nilaiTersimpan}'),
              Text('Gagal: ${h.gagal.length}'),
              if (h.gagal.isNotEmpty) ...[
                const SizedBox(height: 10),
                const Text('Rincian (maksimal 20):',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                for (final g in h.gagal.take(20))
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

  Future<void> _tawarkan(Uint8List bytes, String namaFile) async {
    if (!mounted) return;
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
        dialogTitle: 'Simpan berkas nilai',
        fileName: namaFile,
        bytes: bytes,
      );
      if (uri != null) _pesan('Berkas tersimpan');
    } else if (aksi == 'bagikan') {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, mimeType: _mimeXlsx)],
          fileNameOverrides: [namaFile],
          text: 'Berkas nilai siswa',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_memuat) {
      return const Center(child: CircularProgressIndicator(color: Tema.unguUtama));
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: Text(
            'Laporan',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Tema.teks),
          ),
        ),
        _dropdownKelas(),
        const SizedBox(height: 12),
        _dropdownMapel(),
        const SizedBox(height: 20),
        _kartuAksi(
          icon: Icons.description_outlined,
          warna: Tema.info,
          title: 'Unduh Template',
          subtitle: 'Berkas xlsx kosong dengan NIS dan Nama terisi',
          onTap: _sibuk ? null : _unduhTemplate,
        ),
        const SizedBox(height: 12),
        _kartuAksi(
          icon: Icons.upload_file_rounded,
          warna: Tema.oranye,
          title: 'Import Nilai (xlsx)',
          subtitle: 'Muat nilai dari berkas xlsx ke kelas terpilih',
          onTap: _sibuk ? null : _impor,
        ),
        const SizedBox(height: 12),
        _kartuAksi(
          icon: Icons.file_download_rounded,
          warna: Tema.sukses,
          title: 'Export Nilai (xlsx)',
          subtitle: 'Unduh nilai dari database sebagai berkas xlsx',
          onTap: _sibuk ? null : _ekspor,
        ),
      ],
    );
  }

  Widget _dropdownKelas() {
    return DropdownButtonFormField<int>(
      value: _kelasId,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Kelas', prefixIcon: Icon(Icons.groups_rounded)),
      hint: const Text('Pilih kelas'),
      items: [
        for (final k in _kelas)
          DropdownMenuItem(value: k['id'] as int, child: Text('${k['nama']}')),
      ],
      onChanged: (v) => setState(() => _kelasId = v),
    );
  }

  Widget _dropdownMapel() {
    return DropdownButtonFormField<int>(
      value: _mapelId,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Mapel', prefixIcon: Icon(Icons.menu_book_rounded)),
      hint: const Text('Pilih mapel'),
      items: [
        for (final m in _mapel)
          DropdownMenuItem(value: m['id'] as int, child: Text('${m['nama']}')),
      ],
      onChanged: (v) => setState(() => _mapelId = v),
    );
  }

  Widget _kartuAksi({
    required IconData icon,
    required Color warna,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
  }) {
    return KartuLembut(
      margin: EdgeInsets.zero,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(color: warna, borderRadius: BorderRadius.circular(13)),
              child: Icon(icon, color: Colors.white),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Tema.teks)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: const TextStyle(fontSize: 12, color: Tema.teksSekunder)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Tema.teksSekunder),
          ],
        ),
      ),
    );
  }
}
