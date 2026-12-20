import '../core/db.dart';

/// Repository kelas (PRD bagian 6.4).
class RepoKelas {
  RepoKelas._();

  /// Kelas milik sesi (tahun ajaran + program), urut tingkat lalu nama.
  static Future<List<Map<String, Object?>>> daftarKelasSesi(
    int tahunAjaranId,
    int programId,
  ) async {
    final db = await Db.buka();
    return db.query(
      'kelas',
      where: 'tahun_ajaran_id = ? AND program_id = ?',
      whereArgs: [tahunAjaranId, programId],
      orderBy: 'tingkat ASC, nama ASC',
    );
  }

  /// Satu kelas berdasarkan id.
  static Future<Map<String, Object?>?> kelasById(int id) async {
    final db = await Db.buka();
    final rows = await db.query('kelas', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : rows.first;
  }

  /// Menambah kelas. Mengembalikan id baru, atau melempar exception bila
  /// nama sudah dipakai pada tahun + program yang sama (UNIQUE).
  static Future<int> tambahKelas({
    required int tahunAjaranId,
    required int programId,
    required int tingkat,
    required String nama,
  }) async {
    final db = await Db.buka();
    return db.insert('kelas', {
      'tahun_ajaran_id': tahunAjaranId,
      'program_id': programId,
      'tingkat': tingkat,
      'nama': nama,
    });
  }

  /// Menghapus kelas; anggota_kelas dan nilai ikut terhapus (cascade FK).
  static Future<void> hapusKelas(int id) async {
    final db = await Db.buka();
    await db.delete('kelas', where: 'id = ?', whereArgs: [id]);
  }

  /// Jumlah anggota sebuah kelas.
  static Future<int> jumlahAnggota(int kelasId) async {
    final db = await Db.buka();
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS n FROM anggota_kelas WHERE kelas_id = ?',
      [kelasId],
    );
    return (rows.first['n'] as int?) ?? 0;
  }
}
