import 'package:sqflite/sqflite.dart';

import '../core/db.dart';

/// Repository mapel, KKM, dan arsip (PRD bagian 6.8).
///
/// Kolom `mapel.warna` menyimpan INDEKS (0-7) dari [Tema.warnaMapelPreset],
/// bukan nilai ARGB, agar stabil lintas versi Flutter dan sesuai "8 warna
/// preset" pada PRD.
class RepoMapel {
  RepoMapel._();

  /// Daftar mapel. Secara bawaan hanya yang tidak diarsipkan.
  static Future<List<Map<String, Object?>>> daftarMapel({
    bool termasukArsip = false,
  }) async {
    final db = await Db.buka();
    return db.query(
      'mapel',
      where: termasukArsip ? null : 'diarsipkan = 0',
      orderBy: 'nama ASC',
    );
  }

  /// Satu mapel berdasarkan id.
  static Future<Map<String, Object?>?> mapelById(int id) async {
    final db = await Db.buka();
    final rows = await db.query('mapel', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : rows.first;
  }

  /// Menambah mapel. Mengembalikan id baru.
  static Future<int> tambahMapel({
    required String nama,
    required String kode,
    required int warna,
    String? keterangan,
  }) async {
    final db = await Db.buka();
    return db.insert('mapel', {
      'nama': nama,
      'kode': kode,
      'warna': warna,
      'keterangan': keterangan,
      'diarsipkan': 0,
    });
  }

  /// Mengubah data mapel.
  static Future<void> ubahMapel({
    required int id,
    required String nama,
    required String kode,
    required int warna,
    String? keterangan,
  }) async {
    final db = await Db.buka();
    await db.update(
      'mapel',
      {'nama': nama, 'kode': kode, 'warna': warna, 'keterangan': keterangan},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Mengarsipkan mapel (hilang dari pilihan baru, nilai tetap aman).
  static Future<void> arsipkanMapel(int id) async {
    final db = await Db.buka();
    await db.update('mapel', {'diarsipkan': 1}, where: 'id = ?', whereArgs: [id]);
  }

  /// Mengembalikan mapel dari arsip.
  static Future<void> pulihkanMapel(int id) async {
    final db = await Db.buka();
    await db.update('mapel', {'diarsipkan': 0}, where: 'id = ?', whereArgs: [id]);
  }

  /// Apakah mapel sudah punya nilai (tidak boleh dihapus, hanya diarsipkan).
  static Future<bool> punyaNilai(int mapelId) async {
    final db = await Db.buka();
    final rows = await db.rawQuery(
      'SELECT 1 FROM nilai WHERE mapel_id = ? LIMIT 1',
      [mapelId],
    );
    return rows.isNotEmpty;
  }

  /// Menghapus mapel beserta baris KKM-nya. Hanya untuk mapel tanpa nilai.
  static Future<void> hapusMapel(int id) async {
    final db = await Db.buka();
    await db.transaction((txn) async {
      await txn.delete('kkm_mapel', where: 'mapel_id = ?', whereArgs: [id]);
      await txn.delete('mapel', where: 'id = ?', whereArgs: [id]);
    });
  }

  /// KKM sebuah mapel untuk tahun ajaran tertentu (bawaan 75 bila belum ada).
  static Future<int> kkmUntuk(int tahunAjaranId, int mapelId) async {
    final db = await Db.buka();
    final rows = await db.query(
      'kkm_mapel',
      where: 'tahun_ajaran_id = ? AND mapel_id = ?',
      whereArgs: [tahunAjaranId, mapelId],
      limit: 1,
    );
    if (rows.isEmpty) return 75;
    return rows.first['kkm'] as int;
  }

  /// Menyimpan KKM mapel untuk tahun ajaran (upsert).
  static Future<void> setKkm({
    required int tahunAjaranId,
    required int mapelId,
    required int kkm,
  }) async {
    final db = await Db.buka();
    await db.insert(
      'kkm_mapel',
      {'tahun_ajaran_id': tahunAjaranId, 'mapel_id': mapelId, 'kkm': kkm},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
