import 'package:sqflite/sqflite.dart';

import '../core/db.dart';

/// Repository siswa dan keanggotaan kelas (PRD bagian 6.4).
class RepoSiswa {
  RepoSiswa._();

  /// Anggota sebuah kelas (gabungan anggota_kelas + siswa), urut nama.
  /// Setiap baris: `anggota_id`, `siswa_id`, `nis`, `nama`, `status`.
  static Future<List<Map<String, Object?>>> daftarAnggota(int kelasId) async {
    final db = await Db.buka();
    return db.rawQuery(
      'SELECT ak.id AS anggota_id, s.id AS siswa_id, s.nis AS nis, '
      's.nama AS nama, s.status AS status '
      'FROM anggota_kelas ak JOIN siswa s ON s.id = ak.siswa_id '
      'WHERE ak.kelas_id = ? ORDER BY s.nama ASC',
      [kelasId],
    );
  }

  /// Seluruh anggota kelas dalam satu sesi (semua kelas milik tahun ajaran +
  /// program). Setiap baris: `anggota_id`, `kelas_id`, `siswa_id`, `nis`, `nama`.
  static Future<List<Map<String, Object?>>> anggotaSesi({
    required int tahunAjaranId,
    required int programId,
  }) async {
    final db = await Db.buka();
    return db.rawQuery(
      'SELECT ak.id AS anggota_id, ak.kelas_id AS kelas_id, s.id AS siswa_id, '
      's.nis AS nis, s.nama AS nama '
      'FROM anggota_kelas ak '
      'JOIN kelas k ON k.id = ak.kelas_id '
      'JOIN siswa s ON s.id = ak.siswa_id '
      'WHERE k.tahun_ajaran_id = ? AND k.program_id = ? '
      'ORDER BY s.nama ASC',
      [tahunAjaranId, programId],
    );
  }

  /// Cari siswa berdasarkan NIS (unik). null bila belum ada.
  static Future<Map<String, Object?>?> cariByNis(String nis) async {
    final db = await Db.buka();
    final rows = await db.query('siswa', where: 'nis = ?', whereArgs: [nis], limit: 1);
    return rows.isEmpty ? null : rows.first;
  }

  /// Membuat siswa baru. Mengembalikan id.
  static Future<int> tambahSiswa({required String nis, required String nama}) async {
    final db = await Db.buka();
    return db.insert('siswa', {'nis': nis, 'nama': nama, 'status': 'aktif'});
  }

  /// Mengubah nama/NIS siswa.
  static Future<void> ubahSiswa({
    required int id,
    required String nis,
    required String nama,
  }) async {
    final db = await Db.buka();
    await db.update('siswa', {'nis': nis, 'nama': nama}, where: 'id = ?', whereArgs: [id]);
  }

  /// Menambahkan siswa ke kelas. Bila sudah pernah, diabaikan (UNIQUE).
  static Future<void> tambahKeKelas({required int siswaId, required int kelasId}) async {
    final db = await Db.buka();
    await db.insert(
      'anggota_kelas',
      {'siswa_id': siswaId, 'kelas_id': kelasId},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  /// Apakah siswa sudah menjadi anggota kelas ini.
  static Future<bool> sudahAnggota({required int siswaId, required int kelasId}) async {
    final db = await Db.buka();
    final rows = await db.query(
      'anggota_kelas',
      where: 'siswa_id = ? AND kelas_id = ?',
      whereArgs: [siswaId, kelasId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Mengeluarkan siswa dari kelas; nilainya ikut terhapus (cascade FK).
  static Future<void> keluarkanDariKelas({required int siswaId, required int kelasId}) async {
    final db = await Db.buka();
    await db.delete(
      'anggota_kelas',
      where: 'siswa_id = ? AND kelas_id = ?',
      whereArgs: [siswaId, kelasId],
    );
  }
}
