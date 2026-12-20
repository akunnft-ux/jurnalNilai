import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/db.dart';
import '../core/format.dart';
import '../core/hitung.dart';
import '../core/sesi.dart';
import '../core/tema.dart';
import '../data/repo_kelas.dart';
import '../data/repo_mapel.dart';
import '../data/repo_nilai.dart';
import '../data/repo_siswa.dart';
import '../data/repo_tahun.dart';
import '../widgets/cincin_progres.dart';
import 'backup_restore.dart';
import 'rekap_nilai.dart';

/// Tab Beranda (PRD bagian 6.3): kartu kelengkapan nilai, daftar kelas
/// (horizontal), dan daftar mapel. Banner pengingat backup ditambahkan Fase 7.
class BerandaTab extends StatefulWidget {
  const BerandaTab({super.key});

  @override
  State<BerandaTab> createState() => _BerandaTabState();
}

class _BerandaTabState extends State<BerandaTab> {
  List<Map<String, Object?>> _kelas = [];
  List<Map<String, Object?>> _mapel = [];
  List<Map<String, Object?>> _anggota = [];
  int _bobotUh = 60;
  int _bobotSumatif = 40;
  bool _memuat = true;
  int _versiDimuat = -1;
  bool _sedatMuat = false;
  bool _perluPengingatBackup = true;

  // Hasil hitungan.
  double _persenKelengkapan = 0;
  final Map<int, double> _kelengkapanKelas = {};
  final Map<int, double?> _rataMapel = {};

  @override
  Widget build(BuildContext context) {
    final sesi = context.watch<Sesi>();

    // Muat ulang saat versi data berubah (nilai diisi/dihapus di layar lain).
    if (sesi.aktif && sesi.versiData != _versiDimuat && !_sedatMuat) {
      _versiDimuat = sesi.versiData;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _muat();
      });
    }

    if (!sesi.aktif) {
      return const Center(child: Text('Belum ada sesi aktif'));
    }
    if (_memuat) {
      return const Center(child: CircularProgressIndicator(color: Tema.unguUtama));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        if (_perluPengingatBackup) _bannerBackup(),
        _kartuKelengkapan(sesi),
        const SizedBox(height: 20),
        _bagianKelas(sesi),
        const SizedBox(height: 20),
        _bagianMapel(),
      ],
    );
  }

  Future<void> _muat() async {
    final sesi = context.read<Sesi>();
    if (!sesi.aktif) {
      if (mounted) setState(() => _memuat = false);
      return;
    }
    setState(() => _sedatMuat = true);
    final taId = sesi.tahunAjaranId!;
    final pId = sesi.programId!;
    final periode = sesi.periodeKe;

    final ta = await RepoTahun.byId(taId);
    final kelas = await RepoKelas.daftarKelasSesi(taId, pId);
    final mapel = await RepoMapel.daftarMapel();
    final anggota = await RepoSiswa.anggotaSesi(tahunAjaranId: taId, programId: pId);
    final nilai = await RepoNilai.nilaiSesi(
      tahunAjaranId: taId,
      programId: pId,
      periodeKe: periode,
    );
    final backupTerakhir =
        await RepoTahun.bacaPengaturan(Db.kunciBackupTerakhir);
    var perluBackup = true;
    if (backupTerakhir != null) {
      final dt = DateTime.tryParse(backupTerakhir);
      if (dt != null) {
        perluBackup = DateTime.now().difference(dt).inDays > 7;
      }
    }

    if (!mounted) return;
    setState(() {
      _bobotUh = (ta?['bobot_uh'] as int?) ?? 60;
      _bobotSumatif = (ta?['bobot_sumatif'] as int?) ?? 40;
      _kelas = kelas;
      _mapel = mapel;
      _anggota = anggota;
      _perluPengingatBackup = perluBackup;
      _hitungRingkasan(nilai);
      _memuat = false;
      _sedatMuat = false;
    });
  }

  void _hitungRingkasan(List<Map<String, Object?>> nilai) {
    final totalMapel = _mapel.length;
    final totalPasangan = _anggota.length * totalMapel;

    // Kelompokkan nilai per pasangan (anggota x mapel).
    final perPasangan = <String, List<Map<String, Object?>>>{};
    for (final n in nilai) {
      final kunci = '${n['anggota_kelas_id']}_${n['mapel_id']}';
      perPasangan.putIfAbsent(kunci, () => []).add(n);
    }
    final kelasPerAnggota = <int, int>{};
    for (final a in _anggota) {
      kelasPerAnggota[a['anggota_id'] as int] = a['kelas_id'] as int;
    }

    var lengkap = 0;
    final lengkapPerKelas = <int, int>{};
    final skorNaPerMapel = <int, List<double>>{};

    for (final baris in perPasangan.values) {
      final anggotaId = baris.first['anggota_kelas_id'] as int;
      final mapelId = baris.first['mapel_id'] as int;
      final skorUh = <double>[];
      double? sumatif;
      for (final n in baris) {
        final skor = (n['skor'] as num?)?.toDouble();
        if (skor == null) continue;
        if (n['jenis'] == 'UH') {
          skorUh.add(skor);
        } else if (n['jenis'] == 'SUMATIF') {
          sumatif = skor;
        }
      }
      final na = nilaiAkhir(rataUH(skorUh), sumatif, _bobotUh, _bobotSumatif);
      if (na != null) {
        lengkap++;
        final kelasId = kelasPerAnggota[anggotaId];
        if (kelasId != null) {
          lengkapPerKelas[kelasId] = (lengkapPerKelas[kelasId] ?? 0) + 1;
        }
        skorNaPerMapel.putIfAbsent(mapelId, () => <double>[]).add(na);
      }
    }

    _persenKelengkapan = totalPasangan > 0 ? lengkap / totalPasangan : 0;

    _kelengkapanKelas.clear();
    for (final k in _kelas) {
      final kelasId = k['id'] as int;
      final jumlahSiswa = _anggota.where((a) => a['kelas_id'] == kelasId).length;
      final totalKelas = jumlahSiswa * totalMapel;
      final l = lengkapPerKelas[kelasId] ?? 0;
      _kelengkapanKelas[kelasId] = totalKelas > 0 ? l / totalKelas : 0;
    }

    _rataMapel.clear();
    for (final m in _mapel) {
      final mapelId = m['id'] as int;
      final daftar = skorNaPerMapel[mapelId];
      if (daftar == null || daftar.isEmpty) {
        _rataMapel[mapelId] = null;
      } else {
        final total = daftar.fold<double>(0, (a, b) => a + b);
        _rataMapel[mapelId] = total / daftar.length;
      }
    }
  }

  void _bukaRekap({int? kelasId, int? mapelId}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RekapNilai(
        initialKelasId: kelasId,
        initialMapelId: mapelId,
      )),
    );
  }

  Widget _bannerBackup() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0x14FF9F43),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x33FF9F43)),
      ),
      child: Row(
        children: [
          const Icon(Icons.backup_rounded, color: Tema.oranye),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Jangan lupa backup data agar aman.',
              style: TextStyle(fontSize: 13, color: Tema.teks),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BackupRestore()),
            ),
            style: TextButton.styleFrom(foregroundColor: Tema.oranye),
            child: const Text('Backup'),
          ),
        ],
      ),
    );
  }

  Widget _kartuKelengkapan(Sesi sesi) {
    final persen = _persenKelengkapan;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Tema.unguUtama,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Color(0x1A5F33E1), blurRadius: 16, offset: Offset(0, 6)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Kelengkapan nilai',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 6),
                Text(
                  'Nilai akhir lengkap untuk sesi ${sesi.labelSesi}.',
                  style: const TextStyle(fontSize: 12, color: Color(0xCCFFFFFF)),
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () => _bukaRekap(),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: const Color(0x33FFFFFF),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  ),
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: const Text('Lihat'),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          CincinProgres(
            nilai: persen,
            label: '${(persen * 100).round()}%',
            ukuran: 76,
            warna: Colors.white,
            warnaLatar: const Color(0x33FFFFFF),
          ),
        ],
      ),
    );
  }

  Widget _bagianKelas(Sesi sesi) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Kelas',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Tema.teks),
        ),
        const SizedBox(height: 10),
        if (_kelas.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('Belum ada kelas. Tambahkan di tab Siswa.',
                style: TextStyle(color: Tema.teksSekunder)),
          )
        else
          SizedBox(
            height: 132,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _kelas.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, i) => _kartuKelas(_kelas[i], sesi),
            ),
          ),
      ],
    );
  }

  Widget _kartuKelas(Map<String, Object?> k, Sesi sesi) {
    final kelasId = k['id'] as int;
    final nama = k['nama'] as String;
    final tingkat = k['tingkat'] as int;
    final jumlahSiswa = _anggota.where((a) => a['kelas_id'] == kelasId).length;
    final semester = semesterKe(tingkat, sesi.periodeKe, sesi.periodePerTahun);
    final lengkap = _kelengkapanKelas[kelasId] ?? 0;

    return SizedBox(
      width: 180,
      child: KartuLembut(
        margin: EdgeInsets.zero,
        onTap: () => _bukaRekap(kelasId: kelasId),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                nama,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Tema.teks),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text('$jumlahSiswa siswa',
                  style: const TextStyle(fontSize: 12, color: Tema.teksSekunder)),
              const Spacer(),
              Text('Semester ke-$semester',
                  style: const TextStyle(fontSize: 12, color: Tema.teksSekunder)),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: lengkap,
                  minHeight: 7,
                  color: Tema.unguUtama,
                  backgroundColor: Tema.unguMuda,
                ),
              ),
              const SizedBox(height: 4),
              Text('${(lengkap * 100).round()}% lengkap',
                  style: const TextStyle(fontSize: 11, color: Tema.teksSekunder)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bagianMapel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Mapel',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Tema.teks),
        ),
        const SizedBox(height: 10),
        if (_mapel.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('Belum ada mapel. Tambahkan di Pengaturan.',
                style: TextStyle(color: Tema.teksSekunder)),
          )
        else
          ..._mapel.map(_kartuMapel),
      ],
    );
  }

  Widget _kartuMapel(Map<String, Object?> m) {
    final mapelId = m['id'] as int;
    final nama = m['nama'] as String;
    final kode = '${m['kode']}';
    final warnaIdx = m['warna'] as int;
    final idx = warnaIdx >= 0 && warnaIdx < Tema.warnaMapelPreset.length ? warnaIdx : 0;
    final warna = Tema.warnaMapelPreset[idx];
    final rata = _rataMapel[mapelId];

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: KartuLembut(
        margin: EdgeInsets.zero,
        onTap: () => _bukaRekap(mapelId: mapelId),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          leading: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: warna, borderRadius: BorderRadius.circular(12)),
            child: Center(
              child: Text(
                kode,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
          ),
          title: Text(nama,
              style: const TextStyle(fontWeight: FontWeight.w600, color: Tema.teks)),
          subtitle: Text(
            rata != null ? 'Rata nilai akhir ${formatAngka(rata)}' : 'Belum ada nilai',
            style: const TextStyle(fontSize: 12, color: Tema.teksSekunder),
          ),
          trailing: CincinProgres(
            nilai: (rata ?? 0) / 100,
            label: rata != null ? formatAngka(rata) : '-',
            ukuran: 46,
            warna: warna,
            warnaLatar: const Color(0xFFF0EDF8),
          ),
        ),
      ),
    );
  }
}
