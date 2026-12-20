import 'package:sqflite/sqflite.dart';

import '../core/db.dart';

/// Repository tahun ajaran dan program (PRD bagian 6.1).
///
/// Semua fungsi membuka database sendiri melalui [Db.buka] (singleton),
/// sehingga pemanggil tidak perlu meneruskannya.
class RepoTahun {
  RepoTahun._();

  /// Semua tahun ajaran, terbaru lebih dulu (format `YYYY/YYYY` sehingga
  /// urutan lexicographic sama dengan urutan tahun).
  static Future<List<Map<String, Object?>>> daftarTahunAjaran() async {
    final db = await Db.buka();
    return db.query('tahun_ajaran', orderBy: 'nama DESC');
  }

  /// Tahun ajaran existing dengan tahun mulai terbesar (tahun terakhir).
  static Future<Map<String, Object?>?> tahunTerakhir() async {
    final semua = await daftarTahunAjaran();
    if (semua.isEmpty) return null;
    return semua.first;
  }

  /// Semua program (data awal: Program 3 Tahun, Program 2 Tahun).
  static Future<List<Map<String, Object?>>> daftarProgram() async {
    final db = await Db.buka();
    return db.query('program', orderBy: 'id');
  }

  /// Satu tahun ajaran berdasarkan id (berisi bobot_uh, bobot_sumatif).
  static Future<Map<String, Object?>?> byId(int id) async {
    final db = await Db.buka();
    final rows = await db.query(
      'tahun_ajaran',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  /// Satu program berdasarkan id.
  static Future<Map<String, Object?>?> programById(int id) async {
    final db = await Db.buka();
    final rows = await db.query('program', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : rows.first;
  }

  /// ID tahun ajaran terakhir yang dibuka (tabel `pengaturan`).
  static Future<int?> tahunTerakhirDibuka() async {
    final db = await Db.buka();
    final rows = await db.query(
      'pengaturan',
      where: 'kunci = ?',
      whereArgs: [Db.kunciTahunAjaranTerakhir],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return int.tryParse('${rows.first['nilai']}');
  }

  /// Menyimpan tahun ajaran terakhir yang dibuka.
  static Future<void> setTahunTerakhirDibuka(int id) async {
    await tulisPengaturan(Db.kunciTahunAjaranTerakhir, '$id');
  }

  /// Membaca nilai tabel `pengaturan` berdasarkan kunci (null bila belum ada).
  static Future<String?> bacaPengaturan(String kunci) async {
    final db = await Db.buka();
    final rows = await db.query(
      'pengaturan',
      where: 'kunci = ?',
      whereArgs: [kunci],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['nilai'] as String?;
  }

  /// Menulis nilai tabel `pengaturan` berdasarkan kunci (upsert).
  static Future<void> tulisPengaturan(String kunci, String nilai) async {
    final db = await Db.buka();
    await db.insert(
      'pengaturan',
      {'kunci': kunci, 'nilai': nilai},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Apakah nama tahun ajaran sudah dipakai.
  static Future<bool> namaSudahAda(String nama) async {
    final db = await Db.buka();
    final rows = await db.query(
      'tahun_ajaran',
      where: 'nama = ?',
      whereArgs: [nama],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Menambah tahun ajaran dalam satu transaksi:
  /// insert tahun, salin baris `kkm_mapel` dari tahun sebelumnya, dan bila
  /// [salin] aktif jalankan aturan Salin kelas dan siswa (PRD bagian 6.1).
  static Future<int> tambahTahunAjaran({
    required String nama,
    required int bobotUh,
    required bool salin,
  }) async {
    final db = await Db.buka();
    return db.transaction((txn) async {
      // Tahun sebelumnya = tahun ajaran existing dengan tahun mulai terbesar.
      final existing = await txn.query('tahun_ajaran', orderBy: 'nama DESC');
      final Map<String, Object?>? tahunSebelumnya =
          existing.isEmpty ? null : existing.first;

      final idTahun = await txn.insert('tahun_ajaran', {
        'nama': nama,
        'bobot_uh': bobotUh,
        'bobot_sumatif': 100 - bobotUh,
        'dibuat_pada': DateTime.now().toIso8601String(),
      });

      if (tahunSebelumnya != null) {
        final idLama = tahunSebelumnya['id'] as int;
        // Salin seluruh baris kkm_mapel tahun sebelumnya.
        await txn.rawInsert(
          'INSERT INTO kkm_mapel (tahun_ajaran_id, mapel_id, kkm) '
          'SELECT ?, mapel_id, kkm FROM kkm_mapel WHERE tahun_ajaran_id = ?',
          [idTahun, idLama],
        );
        if (salin) {
          await _jalankanAturanSalin(txn, idLama, idTahun);
        }
      }
      return idTahun;
    });
  }

  /// Mengubah bobot UH tahun ajaran (sumatif = 100 - UH).
  static Future<void> ubahBobot(int idTahunAjaran, int bobotUh) async {
    final db = await Db.buka();
    await db.update(
      'tahun_ajaran',
      {'bobot_uh': bobotUh, 'bobot_sumatif': 100 - bobotUh},
      where: 'id = ?',
      whereArgs: [idTahunAjaran],
    );
  }

  /// Menghapus tahun ajaran beserta seluruh kelas dan nilainya
  /// (cascade melalui foreign key).
  static Future<void> hapusTahunAjaran(int idTahunAjaran) async {
    final db = await Db.buka();
    await db.delete(
      'tahun_ajaran',
      where: 'id = ?',
      whereArgs: [idTahunAjaran],
    );
  }

  /// Aturan Salin (PRD bagian 6.1): untuk tiap kelas di tahun lama, bila
  /// tingkat < lama_studi program buat kelas tingkat+1 dan salin anggota
  /// yang aktif; bila tingkat = lama_studi luluskan anggotanya tanpa menyalin.
  static Future<void> _jalankanAturanSalin(
    Transaction txn,
    int idTahunLama,
    int idTahunBaru,
  ) async {
    final kelasLama = await txn.query(
      'kelas',
      where: 'tahun_ajaran_id = ?',
      whereArgs: [idTahunLama],
    );
    for (final k in kelasLama) {
      final idKelas = k['id'] as int;
      final programId = k['program_id'] as int;
      final tingkat = k['tingkat'] as int;
      final namaKelas = k['nama'] as String;

      final programRows = await txn.query(
        'program',
        where: 'id = ?',
        whereArgs: [programId],
        limit: 1,
      );
      if (programRows.isEmpty) continue;
      final lamaStudi = programRows.first['lama_studi'] as int;

      if (tingkat < lamaStudi) {
        final tingkatBaru = tingkat + 1;
        final namaBaru = ubahNamaKelas(namaKelas, tingkat, tingkatBaru);
        final idKelasBaru = await txn.insert('kelas', {
          'tahun_ajaran_id': idTahunBaru,
          'program_id': programId,
          'tingkat': tingkatBaru,
          'nama': namaBaru,
        });
        // Salin hanya anggota yang siswanya masih aktif.
        await txn.rawInsert(
          'INSERT INTO anggota_kelas (siswa_id, kelas_id) '
          'SELECT ak.siswa_id, ? FROM anggota_kelas ak '
          'JOIN siswa s ON s.id = ak.siswa_id '
          "WHERE ak.kelas_id = ? AND s.status = 'aktif'",
          [idKelasBaru, idKelas],
        );
      } else {
        // Tingkat akhir: luluskan seluruh anggota, jangan disalin.
        await txn.rawUpdate(
          "UPDATE siswa SET status = 'lulus' "
          'WHERE id IN (SELECT siswa_id FROM anggota_kelas WHERE kelas_id = ?)',
          [idKelas],
        );
      }
    }
  }

  /// Mengubah nama kelas saat naik tingkat: bila diawali angka yang sama
  /// dengan tingkat lama, ganti angka itu dengan tingkat baru; selain itu
  /// nama tetap (PRD bagian 6.1).
  static String ubahNamaKelas(
    String namaLama,
    int tingkatLama,
    int tingkatBaru,
  ) {
    final m = RegExp(r'^(\d+)').firstMatch(namaLama);
    if (m != null) {
      final angkaDepan = int.tryParse(m.group(1)!);
      if (angkaDepan == tingkatLama) {
        return '${namaLama.substring(0, m.start)}$tingkatBaru'
            '${namaLama.substring(m.end)}';
      }
    }
    return namaLama;
  }
}
