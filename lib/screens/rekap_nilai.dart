import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/hitung.dart';
import '../core/sesi.dart';
import '../core/tema.dart';
import '../data/repo_kelas.dart';
import '../data/repo_mapel.dart';
import '../data/repo_nilai.dart';
import '../data/repo_siswa.dart';
import '../data/repo_tahun.dart';
import 'input_nilai.dart';

/// Satu baris rekap per siswa.
class _BarisRekap {
  final int anggotaId;
  final String nis;
  final String nama;
  final Map<int, double> uh;
  final double? sumatif;
  final double? rataUh;
  final double? nilaiAkhir;
  final String status;

  const _BarisRekap({
    required this.anggotaId,
    required this.nis,
    required this.nama,
    required this.uh,
    required this.sumatif,
    required this.rataUh,
    required this.nilaiAkhir,
    required this.status,
  });
}

/// Rekap Nilai (PRD bagian 6.6): tabel UH/Sumatif per siswa dengan nilai
/// akhir dan status. Sel dapat diketuk untuk diubah; "+ UH" membuka Input
/// Nilai untuk UH berikutnya.
class RekapNilai extends StatefulWidget {
  final int? initialKelasId;
  final int? initialMapelId;

  const RekapNilai({super.key, this.initialKelasId, this.initialMapelId});

  @override
  State<RekapNilai> createState() => _RekapNilaiState();
}

class _RekapNilaiState extends State<RekapNilai> {
  List<Map<String, Object?>> _kelas = [];
  List<Map<String, Object?>> _mapel = [];
  int? _kelasId;
  int? _mapelId;

  int _bobotUh = 60;
  int _bobotSumatif = 40;
  int _kkm = 75;
  int _periodeKe = 1;
  int _periodePerTahun = 2;

  List<Map<String, Object?>> _anggota = [];
  List<Map<String, Object?>> _nilai = [];
  int _uhTertinggi = 0;
  List<_BarisRekap> _baris = [];
  bool _memuat = true;
  bool _dimuat = false;

  int get _tahunAjaranId => context.read<Sesi>().tahunAjaranId ?? 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_dimuat) {
      _dimuat = true;
      _muatAwal();
    }
  }

  Future<void> _muatAwal() async {
    final sesi = context.read<Sesi>();
    _periodeKe = sesi.periodeKe;
    _periodePerTahun = sesi.periodePerTahun;

    final ta = await RepoTahun.byId(sesi.tahunAjaranId ?? 0);
    final kelas = await RepoKelas.daftarKelasSesi(sesi.tahunAjaranId ?? 0, sesi.programId ?? 0);
    final mapel = await RepoMapel.daftarMapel();
    if (!mounted) return;

    int? kelasId;
    if (widget.initialKelasId != null && kelas.any((k) => k['id'] == widget.initialKelasId)) {
      kelasId = widget.initialKelasId;
    }
    int? mapelId;
    if (widget.initialMapelId != null && mapel.any((m) => m['id'] == widget.initialMapelId)) {
      mapelId = widget.initialMapelId;
    }

    setState(() {
      _bobotUh = (ta?['bobot_uh'] as int?) ?? 60;
      _bobotSumatif = (ta?['bobot_sumatif'] as int?) ?? 40;
      _kelas = kelas;
      _mapel = mapel;
      _kelasId = kelasId;
      _mapelId = mapelId;
      _memuat = false;
    });

    if (_kelasId != null && _mapelId != null) {
      await _muatRekap();
    }
  }

  Future<void> _muatRekap() async {
    if (_kelasId == null || _mapelId == null) return;
    final taId = _tahunAjaranId;
    setState(() => _memuat = true);
    final kkm = await RepoMapel.kkmUntuk(taId, _mapelId!);
    final anggota = await RepoSiswa.daftarAnggota(_kelasId!);
    final nilai = await RepoNilai.nilaiRekap(
      kelasId: _kelasId!,
      mapelId: _mapelId!,
      periodeKe: _periodeKe,
    );
    final uhTertinggi = await RepoNilai.uhTerpakaiTinggi(
      kelasId: _kelasId!,
      mapelId: _mapelId!,
      periodeKe: _periodeKe,
    );
    if (!mounted) return;
    setState(() {
      _kkm = kkm;
      _anggota = anggota;
      _nilai = nilai;
      _uhTertinggi = uhTertinggi;
      _baris = _bangunBaris();
      _memuat = false;
    });
  }

  List<_BarisRekap> _bangunBaris() {
    final perAnggota = <int, List<Map<String, Object?>>>{};
    for (final n in _nilai) {
      perAnggota.putIfAbsent(n['anggota_kelas_id'] as int, () => []).add(n);
    }
    final hasil = <_BarisRekap>[];
    for (final a in _anggota) {
      final anggotaId = a['anggota_id'] as int;
      final uh = <int, double>{};
      double? sumatif;
      for (final n in perAnggota[anggotaId] ?? const []) {
        final skor = (n['skor'] as num?)?.toDouble();
        if (skor == null) continue;
        if (n['jenis'] == 'UH') {
          uh[n['urutan'] as int] = skor;
        } else if (n['jenis'] == 'SUMATIF') {
          sumatif = skor;
        }
      }
      final rata = rataUH(uh.values.toList());
      final na = nilaiAkhir(rata, sumatif, _bobotUh, _bobotSumatif);
      hasil.add(
        _BarisRekap(
          anggotaId: anggotaId,
          nis: '${a['nis']}',
          nama: '${a['nama']}',
          uh: uh,
          sumatif: sumatif,
          rataUh: rata,
          nilaiAkhir: na,
          status: status(na, _kkm),
        ),
      );
    }
    return hasil;
  }

  Future<void> _editSel(_BarisRekap b, String jenis, int urutan) async {
    final awal = jenis == 'UH' ? b.uh[urutan] : b.sumatif;
    final ctrl = TextEditingController(text: awal != null ? formatAngka(awal) : '');
    final hasil = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${b.nama} · ${jenis == 'UH' ? 'UH ke-$urutan' : 'Sumatif'}'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(hintText: '0 sampai 100, kosongkan untuk hapus'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            style: ElevatedButton.styleFrom(minimumSize: const Size(88, 44)),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (hasil == null || !mounted) return;

    if (hasil.trim().isEmpty) {
      await RepoNilai.hapusNilai(
        anggotaKelasId: b.anggotaId,
        mapelId: _mapelId!,
        periodeKe: _periodeKe,
        jenis: jenis,
        urutan: urutan,
      );
    } else {
      final skor = parseDesimal(hasil);
      if (skor == null || skor < 0 || skor > 100) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Skor harus 0 sampai 100')),
        );
        return;
      }
      await RepoNilai.simpanNilai(
        anggotaKelasId: b.anggotaId,
        mapelId: _mapelId!,
        periodeKe: _periodeKe,
        jenis: jenis,
        urutan: urutan,
        skor: skor,
      );
    }
    if (!mounted) return;
    context.read<Sesi>().tingkatkanData();
    await _muatRekap();
  }

  Future<void> _tambahUh() async {
    if (_uhTertinggi >= 10 || _kelasId == null || _mapelId == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => InputNilai(
          initialKelasId: _kelasId,
          initialMapelId: _mapelId,
          initialUrutan: _uhTertinggi + 1,
        ),
      ),
    );
    await _muatRekap();
  }

  int get _semesterKe {
    final kelas = _kelas.where((k) => k['id'] == _kelasId).toList();
    final tingkat = kelas.isEmpty ? 1 : kelas.first['tingkat'] as int;
    return semesterKe(tingkat, _periodeKe, _periodePerTahun);
  }

  @override
  Widget build(BuildContext context) {
    final siap = _kelasId != null && _mapelId != null;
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
                        'Rekap Nilai',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (siap)
                      TextButton.icon(
                        onPressed: _uhTertinggi >= 10 ? null : _tambahUh,
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('UH'),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Column(
                  children: [
                    _dropdownKelas(),
                    const SizedBox(height: 10),
                    _dropdownMapel(),
                    if (siap) ...[
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Semester ke-$_semesterKe · Bobot $_bobotUh/$_bobotSumatif · KKM $_kkm',
                          style: const TextStyle(fontSize: 12, color: Tema.teksSekunder),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: _memuat
                    ? const Center(child: CircularProgressIndicator(color: Tema.unguUtama))
                    : !siap
                        ? _emptyState('Pilih kelas dan mapel', 'Tabel rekap akan muncul di sini.')
                        : _baris.isEmpty
                            ? _emptyState('Belum ada siswa', 'Tambahkan siswa ke kelas ini dulu.')
                            : _tabel(),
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
            Icon(Icons.table_chart_outlined, size: 56, color: Tema.unguMuda),
            const SizedBox(height: 16),
            Text(judul, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Tema.teks)),
            const SizedBox(height: 6),
            Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Tema.teksSekunder)),
          ],
        ),
      ),
    );
  }

  Widget _dropdownKelas() {
    return DropdownButtonFormField<int>(
      value: _kelasId,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Kelas', isDense: true),
      hint: const Text('Pilih kelas'),
      items: [
        for (final k in _kelas)
          DropdownMenuItem(value: k['id'] as int, child: Text('${k['nama']}')),
      ],
      onChanged: (v) {
        if (v != null) {
          setState(() => _kelasId = v);
          _muatRekap();
        }
      },
    );
  }

  Widget _dropdownMapel() {
    return DropdownButtonFormField<int>(
      value: _mapelId,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Mapel', isDense: true),
      hint: const Text('Pilih mapel'),
      items: [
        for (final m in _mapel)
          DropdownMenuItem(value: m['id'] as int, child: Text('${m['nama']}')),
      ],
      onChanged: (v) {
        if (v != null) {
          setState(() => _mapelId = v);
          _muatRekap();
        }
      },
    );
  }

  Widget _tabel() {
    final nUh = _uhTertinggi < 1 ? 1 : _uhTertinggi;
    final lebarNo = 36.0, lebarNama = 150.0, lebarUh = 48.0, lebarSum = 58.0;
    final lebarRata = 58.0, lebarNa = 66.0, lebarStatus = 100.0;

    Widget headerSel(String label, double lebar) => SizedBox(
          width: lebar,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Tema.teks),
          ),
        );

    final header = Row(
      children: [
        headerSel('No', lebarNo),
        headerSel('Nama', lebarNama),
        for (int i = 1; i <= nUh; i++) headerSel('UH$i', lebarUh),
        headerSel('Sum', lebarSum),
        headerSel('Rata', lebarRata),
        headerSel('Akhir', lebarNa),
        headerSel('Status', lebarStatus),
      ],
    );

    final rows = <Widget>[
      Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFE5E1F0))),
        ),
        child: header,
      ),
      for (var i = 0; i < _baris.length; i++) _barisIsi(_baris[i], i + 1, nUh,
          lebarNo, lebarNama, lebarUh, lebarSum, lebarRata, lebarNa, lebarStatus),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: rows,
          ),
        ),
      ),
    );
  }

  Widget _barisIsi(
    _BarisRekap b,
    int no,
    int nUh,
    double wNo,
    double wNama,
    double wUh,
    double wSum,
    double wRata,
    double wNa,
    double wStatus,
  ) {
    Widget selData(Widget child, double lebar) => SizedBox(
          width: lebar,
          child: Center(child: child),
        );
    Widget selUH(int urutan) {
      final skor = b.uh[urutan];
      return GestureDetector(
        onTap: () => _editSel(b, 'UH', urutan),
        child: Container(
          width: wUh,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(
            skor != null ? formatAngka(skor) : '-',
            style: TextStyle(
              fontSize: 12,
              color: skor != null ? Tema.teks : Tema.teksSekunder,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF0EDF8))),
      ),
      child: Row(
        children: [
          selData(Text('$no', style: const TextStyle(fontSize: 12)), wNo),
          SizedBox(
            width: wNama,
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                b.nama,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          for (int i = 1; i <= nUh; i++) selUH(i),
          GestureDetector(
            onTap: () => _editSel(b, 'SUMATIF', 1),
            child: Container(
              width: wSum,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                b.sumatif != null ? formatAngka(b.sumatif) : '-',
                style: TextStyle(fontSize: 12, color: b.sumatif != null ? Tema.teks : Tema.teksSekunder),
              ),
            ),
          ),
          selData(Text(formatAngka(b.rataUh), style: const TextStyle(fontSize: 12)), wRata),
          selData(
            Text(
              formatAngka(b.nilaiAkhir),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            wNa,
          ),
          selData(_badgeStatus(b.status), wStatus),
        ],
      ),
    );
  }

  Widget _badgeStatus(String status) {
    final Color latar;
    final Color teks;
    if (status == 'Tuntas') {
      latar = Tema.suksesLatar;
      teks = Tema.sukses;
    } else if (status == 'Remedial') {
      latar = Tema.bahayaLatar;
      teks = Tema.bahaya;
    } else {
      latar = Tema.infoLatar;
      teks = Tema.info;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: latar, borderRadius: BorderRadius.circular(20)),
      child: Text(
        status,
        style: TextStyle(fontSize: 10, color: teks, fontWeight: FontWeight.w600),
      ),
    );
  }
}
