import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Helper database SQLite aplikasi Nilai Siswa (PRD bagian 4).
///
/// Berkas: `nilai_siswa.db`, versi 1. `PRAGMA foreign_keys = ON` diaktifkan
/// pada setiap koneksi via `onConfigure`. Data awal (program) disisipkan di
/// `onCreate`. Dipakai sebagai singleton: panggil [buka] lalu pakai kembali.
class Db {
  Db._();

  /// Nama berkas database di folder databases aplikasi.
  static const String namaFile = 'nilai_siswa.db';

  /// Versi skema database.
  static const int versi = 1;

  static Database? _db;

  /// Path lengkap berkas database.
  static Future<String> get path async =>
      p.join(await getDatabasesPath(), namaFile);

  /// Membuka database (singleton). Panggil sekali, pakai hasilnya lagi.
  static Future<Database> buka() async {
    final yangAda = _db;
    if (yangAda != null) return yangAda;
    final database = await openDatabase(
      await path,
      version: versi,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await buatSkema(db);
        await db.execute(
          "INSERT INTO program (nama, lama_studi, total_semester) "
          "VALUES ('Program 3 Tahun', 3, 6), ('Program 2 Tahun', 2, 6)",
        );
      },
    );
    _db = database;
    return database;
  }

  /// Instance database yang sedang dibuka, jika ada.
  static Database? get instance => _db;

  /// Menutup database dan reset cache. Dipakai sebelum menimpa berkas
  /// (backup/restore) lalu membuka kembali (PRD bagian 8).
  static Future<void> tutup() async {
    final db = _db;
    _db = null;
    if (db != null) await db.close();
  }

  /// Membuat seluruh tabel (PRD bagian 4). Satu statement per pemanggilan
  /// `execute` agar portabel.
  static Future<void> buatSkema(Database db) async {
    await db.execute('''
CREATE TABLE tahun_ajaran (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  nama TEXT NOT NULL UNIQUE,
  bobot_uh INTEGER NOT NULL DEFAULT 60,
  bobot_sumatif INTEGER NOT NULL DEFAULT 40,
  dibuat_pada TEXT NOT NULL
)''');

    await db.execute('''
CREATE TABLE program (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  nama TEXT NOT NULL UNIQUE,
  lama_studi INTEGER NOT NULL,
  total_semester INTEGER NOT NULL DEFAULT 6
)''');

    await db.execute('''
CREATE TABLE siswa (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  nis TEXT NOT NULL UNIQUE,
  nama TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'aktif'
)''');

    await db.execute('''
CREATE TABLE kelas (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  tahun_ajaran_id INTEGER NOT NULL REFERENCES tahun_ajaran(id) ON DELETE CASCADE,
  program_id INTEGER NOT NULL REFERENCES program(id),
  tingkat INTEGER NOT NULL,
  nama TEXT NOT NULL,
  UNIQUE (tahun_ajaran_id, program_id, nama)
)''');

    await db.execute('''
CREATE TABLE anggota_kelas (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  siswa_id INTEGER NOT NULL REFERENCES siswa(id) ON DELETE CASCADE,
  kelas_id INTEGER NOT NULL REFERENCES kelas(id) ON DELETE CASCADE,
  UNIQUE (siswa_id, kelas_id)
)''');

    await db.execute('''
CREATE TABLE mapel (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  nama TEXT NOT NULL UNIQUE,
  kode TEXT NOT NULL,
  warna INTEGER NOT NULL,
  keterangan TEXT,
  diarsipkan INTEGER NOT NULL DEFAULT 0
)''');

    await db.execute('''
CREATE TABLE kkm_mapel (
  tahun_ajaran_id INTEGER NOT NULL REFERENCES tahun_ajaran(id) ON DELETE CASCADE,
  mapel_id INTEGER NOT NULL REFERENCES mapel(id),
  kkm INTEGER NOT NULL DEFAULT 75,
  PRIMARY KEY (tahun_ajaran_id, mapel_id)
)''');

    await db.execute('''
CREATE TABLE nilai (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  anggota_kelas_id INTEGER NOT NULL REFERENCES anggota_kelas(id) ON DELETE CASCADE,
  mapel_id INTEGER NOT NULL REFERENCES mapel(id),
  periode_ke INTEGER NOT NULL,
  jenis TEXT NOT NULL,
  urutan INTEGER NOT NULL,
  skor REAL,
  tanggal TEXT,
  materi TEXT,
  CHECK ((jenis = 'UH' AND urutan BETWEEN 1 AND 10) OR (jenis = 'SUMATIF' AND urutan = 1)),
  CHECK (skor IS NULL OR (skor >= 0 AND skor <= 100)),
  UNIQUE (anggota_kelas_id, mapel_id, periode_ke, jenis, urutan)
)''');

    await db.execute('''
CREATE TABLE pengaturan (kunci TEXT PRIMARY KEY, nilai TEXT)''');
  }

  /// Kunci tabel `pengaturan` yang dipakai aplikasi (PRD bagian 4).
  static const String kunciTahunAjaranTerakhir = 'tahun_ajaran_terakhir';
  static const String kunciBackupTerakhir = 'backup_terakhir';
}
