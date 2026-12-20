import 'package:sqflite/sqflite.dart';

import '../core/db.dart';

/// Repository nilai (PRD bagian 6.5 dan 6.6).
class RepoNilai {
  RepoNilai._();

  /// Seluruh nilai untuk kelas x mapel x periode (beserta data siswa),
  /// untuk tabel Rekap. Diurutkan menurut nama lalu jenis/urutan.
  static Future<List<Map<String, Object?>>> nilaiRekap({
    required int kelasId,
    required int mapelId,
    required int periodeKe,
  }) async {
    final db = await Db.buka();
    return db.rawQuery(
      'SELECT n.id AS id, n.anggota_kelas_id AS anggota_kelas_id, '
      'n.mapel_id AS mapel_id, n.periode_ke AS periode_ke, n.jenis AS jenis, '
      'n.urutan AS urutan, n.skor AS skor, n.tanggal AS tanggal, n.materi AS materi, '
      'ak.siswa_id AS siswa_id, s.nis AS nis, s.nama AS nama '
      'FROM nilai n '
      'JOIN anggota_kelas ak ON ak.id = n.anggota_kelas_id '
      'JOIN siswa s ON s.id = ak.siswa_id '
      'WHERE ak.kelas_id = ? AND n.mapel_id = ? AND n.periode_ke = ? '
      'ORDER BY s.nama ASC, n.jenis ASC, n.urutan ASC',
      [kelasId, mapelId, periodeKe],
    );
  }

  /// Seluruh nilai untuk semua anggota kelas dalam satu sesi (mapel/jenis
  /// apa pun) pada periode tertentu. Setiap baris memuat `anggota_kelas_id`,
  /// `kelas_id`, `mapel_id`, `jenis`, `urutan`, `skor`. Dipakai Beranda.
  static Future<List<Map<String, Object?>>> nilaiSesi({
    required int tahunAjaranId,
    required int programId,
    required int periodeKe,
  }) async {
    final db = await Db.buka();
    return db.rawQuery(
      'SELECT n.anggota_kelas_id AS anggota_kelas_id, ak.kelas_id AS kelas_id, '
      'n.mapel_id AS mapel_id, n.jenis AS jenis, n.urutan AS urutan, n.skor AS skor '
      'FROM nilai n '
      'JOIN anggota_kelas ak ON ak.id = n.anggota_kelas_id '
      'JOIN kelas k ON k.id = ak.kelas_id '
      'WHERE k.tahun_ajaran_id = ? AND k.program_id = ? AND n.periode_ke = ?',
      [tahunAjaranId, programId, periodeKe],
    );
  }

  /// Urutan UH tertinggi yang terpakai untuk kelas x mapel x periode
  /// (0 bila belum ada). Dipakai untuk "UH berikutnya" dan lebar tabel Rekap.
  static Future<int> uhTerpakaiTinggi({
    required int kelasId,
    required int mapelId,
    required int periodeKe,
  }) async {
    final db = await Db.buka();
    final rows = await db.rawQuery(
      "SELECT MAX(n.urutan) AS u FROM nilai n "
      'JOIN anggota_kelas ak ON ak.id = n.anggota_kelas_id '
      "WHERE ak.kelas_id = ? AND n.mapel_id = ? AND n.periode_ke = ? AND n.jenis = 'UH'",
      [kelasId, mapelId, periodeKe],
    );
    return (rows.first['u'] as int?) ?? 0;
  }

  /// Skor terisi untuk satu jenis+urutan tertentu: anggotaKelasId -> skor.
  static Future<Map<int, double>> skorTerisi({
    required int kelasId,
    required int mapelId,
    required int periodeKe,
    required String jenis,
    required int urutan,
  }) async {
    final db = await Db.buka();
    final rows = await db.rawQuery(
      'SELECT n.anggota_kelas_id AS anggota_kelas_id, n.skor AS skor FROM nilai n '
      'JOIN anggota_kelas ak ON ak.id = n.anggota_kelas_id '
      'WHERE ak.kelas_id = ? AND n.mapel_id = ? AND n.periode_ke = ? '
      'AND n.jenis = ? AND n.urutan = ?',
      [kelasId, mapelId, periodeKe, jenis, urutan],
    );
    final hasil = <int, double>{};
    for (final r in rows) {
      final skor = r['skor'] as num?;
      if (skor != null) hasil[r['anggota_kelas_id'] as int] = skor.toDouble();
    }
    return hasil;
  }

  /// Menyimpan (upsert) satu nilai siswa. Baris lama dengan kunci unik yang
  /// sama akan diganti (ConflictAlgorithm.replace).
  static Future<void> simpanNilai({
    required int anggotaKelasId,
    required int mapelId,
    required int periodeKe,
    required String jenis,
    required int urutan,
    required double skor,
    String? tanggal,
    String? materi,
  }) async {
    final db = await Db.buka();
    await db.insert(
      'nilai',
      {
        'anggota_kelas_id': anggotaKelasId,
        'mapel_id': mapelId,
        'periode_ke': periodeKe,
        'jenis': jenis,
        'urutan': urutan,
        'skor': skor,
        'tanggal': tanggal,
        'materi': materi,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Menghapus satu nilai siswa (dipanggil saat sel dikosongkan).
  static Future<void> hapusNilai({
    required int anggotaKelasId,
    required int mapelId,
    required int periodeKe,
    required String jenis,
    required int urutan,
  }) async {
    final db = await Db.buka();
    await db.delete(
      'nilai',
      where: 'anggota_kelas_id = ? AND mapel_id = ? AND periode_ke = ? '
          'AND jenis = ? AND urutan = ?',
      whereArgs: [anggotaKelasId, mapelId, periodeKe, jenis, urutan],
    );
  }

  /// Apakah tahun ajaran sudah berisi nilai (untuk peringatan ubah bobot).
  static Future<bool> tahunPunyaNilai(int tahunAjaranId) async {
    final db = await Db.buka();
    final rows = await db.rawQuery(
      'SELECT 1 FROM nilai n '
      'JOIN anggota_kelas ak ON ak.id = n.anggota_kelas_id '
      'JOIN kelas k ON k.id = ak.kelas_id '
      'WHERE k.tahun_ajaran_id = ? LIMIT 1',
      [tahunAjaranId],
    );
    return rows.isNotEmpty;
  }
}
