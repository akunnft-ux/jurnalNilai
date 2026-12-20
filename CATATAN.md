# Catatan Keputusan Proyek

File ini mencatat keputusan teknis dan perubahan signifikan selama development.

---

## Fase 0 - Setup

### Workflow
- Init.yml: workflow_dispatch manual untuk bootstrap Flutter project
- Build.yml: otomatis di setiap push ke main untuk analyze/test/build

### Stack
- Flutter stable, Material 3, Android only
- State management: provider (ChangeNotifier)
- Database: sqflite dengan SQL biasa (tanpa code generation)
- ID paket: id.nilaisiswa.nilai_siswa
- Nama aplikasi: Nilai Siswa

### Struktur
- lib/core/: db, hitung, tema, format, sesi
- lib/data/: repo_* untuk setiap entitas
- lib/screens/: satu file per layar
- lib/widgets/: komponen bersama

### Catatan teknis
- Tidak ada Flutter lokal, semua build di GitHub Actions
- Kode harus sederhana dan eksplisit (tidak bisa test lokal)
- Setiap fase: commit → push → tunggu Build → testing manual di HP

### Keputusan Fase 0
- Font Poppins (Regular/Medium/SemiBold/Bold) diunduh dari repositori resmi Google Fonts ke `assets/fonts/` dan didaftarkan di `pubspec.yaml` (PRD mengizinkan; jika gagal pakai font bawaan — ternyata berhasil).
- Signing release di `android/app/build.gradle.kts`: baca `android/key.properties` bila ada; jika tidak ada (secrets belum diisi / build lokal) fallback ke debug signing, sehingga `flutter build apk --release` tetap menghasilkan APK.
- `.gitignore` ditambah `android/key.properties` dan `*.jks` agar keystore tidak pernah ter-commit.
- Label aplikasi di AndroidManifest diubah menjadi "Nilai Siswa".
- Tema (`lib/core/tema.dart`) memakai API `*ThemeData` modern (CardThemeData, BottomAppBarThemeData, SnackBarThemeData, DialogThemeData) yang terverifikasi ada di Flutter stable terkini.
- Shell Fase 0 (`lib/screens/shell.dart`): kerangka BottomAppBar 5 posisi + FAB plus, tab masih placeholder. Chip sesi & isi tab diisi di fase berikutnya.
- `main.dart` Fase 0 menampilkan Shell langsung; alur Layar A → Layar B → Shell dipasang di Fase 2.

### Keputusan Fase 1
- `lib/core/hitung.dart`: fungsi murni `round2`, `rataUH`, `nilaiAkhir`, `status`, `semesterKe` sesuai PRD bagian 5. `round2` memakai `(x*100).round()/100` yang stabil untuk rentang skor 0–100.
- `lib/core/db.dart`: skema persis PRD bagian 4. Setiap `CREATE TABLE` dijalankan dengan `execute()` terpisah (satu statement per pemanggilan, sesuai anjuran sqflite agar portabel). `PRAGMA foreign_keys = ON` di `onConfigure`. Data awal program disisipkan di `onCreate` (satu statement INSERT dua baris).
- `Db` berupa class statis (singleton) dengan `buka()`, `tutup()`, `instance`, dan `path` — `tutup()` disiapkan untuk kebutuhan backup/restore Fase 7.
- `test/hitung_test.dart` mencakup seluruh kasus wajib PRD bagian 5 plus kasus pendukung (tepat sama KKM, round2).

### Keputusan Fase 2
- `lib/core/sesi.dart`: `Sesi` (ChangeNotifier) menyimpan `tahunAjaranId`, `programId`, `periodeKe` + nama & `periodePerTahun` untuk display; punya `labelSesi` (contoh `2026/2027 · 3 Tahun · Ganjil`) dan `labelPeriode` (Ganjil/Genap atau Periode N).
- `lib/data/repo_tahun.dart`: CRUD tahun ajaran & program. `tambahTahunAjaran` menjalankan satu transaksi: insert tahun → salin `kkm_mapel` → (bila saklar Salin) aturan Salin. Aturan Salin: kelas tingkat < lama_studi dibuat tingkat+1 (nama diawali angka tingkat lama diganti) + salin anggota aktif; tingkat = lama_studi → siswa jadi `lulus`.
- Alur navigasi: `main.dart` home = Layar A; Layar A → (push) Layar B → (pushAndRemoveUntil) Shell. Chip sesi di Shell bisa bottom sheet "Ganti Tahun Ajaran"/"Ganti Semester".
- Import melingkar shell ↔ layar_b legal di Dart (hanya referensi kelas, tanpa inisialisasi top-level yang siklik).
- Nama tahun ajaran auto-isi = tahun terakhir + 1; validasi `^\d{4}/\d{4}$` dan tahun kedua = pertama + 1; cek duplikat saat simpan.

### Keputusan Fase 3
- Repositori: `repo_kelas.dart` (CRUD kelas + jumlah anggota), `repo_siswa.dart` (anggota via JOIN, cari NIS, tambah/ubah siswa, tambah/keluarkan ke kelas), `repo_mapel.dart` (CRUD mapel, KKM per tahun ajaran, arsip/pulihkan, hapus hanya bila tanpa nilai).
- `mapel.warna` menyimpan INDEKS 0-7 dari `Tema.warnaMapelPreset` (bukan ARGB) agar stabil lintas versi Flutter.
- Tab di dalam `IndexedStack` Shell adalah widget konten murni (bukan `Scaffold` ber-FAB) supaya tidak bentrok dengan FAB tengah Shell. "Tambah Kelas" jadi tombol di konten `SiswaTab`.
- `DetailKelas` dan `KelolaMapel` adalah layar penuh (push) dengan Scaffold + app bar + FAB sendiri.
- Tambah siswa: bila NIS sudah ada → konfirmasi pakai siswa itu; jika belum → buat baru; lalu masuk `anggota_kelas` (INSERT OR IGNORE).
- `Sesi` diperluas dengan `programLamaStudi` (batas dropdown tingkat kelas).
- Kelola Tahun Ajaran / Backup & Restore / Tentang di tab Pengaturan masih placeholder "segera hadir" (diisi fase 7-8).

### Keputusan Fase 4
- `lib/core/format.dart`: `formatAngka` (maks 2 desimal tanpa nol di belakang, null -> '-') dan `parseDesimal` (terima titik/koma).
- `lib/data/repo_nilai.dart`: `nilaiRekap` (JOIN siswa), `uhTerpakaiTinggi`, `skorTerisi`, `simpanNilai` (upsert via `ConflictAlgorithm.replace`), `hapusNilai`.
- Input Nilai (FAB tengah Shell): dropdown Kelas/Mapel/Jenis (UH ke-1..10 + Sumatif), auto-pilih UH berikutnya yang belum dipakai (Sumatif bila 10 penuh), tanggal (awal hari ini) + materi, kolom skor per siswa (keyboard numerik, terima titik/koma). Simpan: terisi -> upsert, kosong -> hapus, di luar 0-100 -> pesan di bawah kolom.
- "+ Tambah Mapel" di dropdown mapel membuka layar KelolaMapel (push), lalu daftar mapel dimuat ulang.
- Rekap Nilai: dropdown Kelas/Mapel, info `Semester ke-N · Bobot · KKM`, tabel geser horizontal (No, Nama, UH1..UHn, Sum, Rata, Akhir, Status berbadge). Ketuk sel UH/Sumatif -> dialog ubah (kosongkan = hapus). Tombol "+ UH" membuka InputNilai pada UH berikutnya (nonaktif bila 10).
- Akses Rekap untuk pengujian Fase 4: tombol ikon di header tab Siswa (Fase 5 nanti menambah jalan masuk dari Beranda sesuai PRD).
- Tanggal disimpan `yyyy-MM-dd`; date picker memakai locale bawaan (flutter_localizations tidak ditambahkan agar tetap sederhana).

### Keputusan Fase 5
- `BerandaTab` (widget konten, bukan Scaffold): kartu ungu **Kelengkapan nilai** + cincin persen, daftar **Kelas** horizontal (nama, jumlah siswa, Semester ke-N, progress bar kelengkapan), daftar **Mapel** (ikon berwarna, cincin rata nilai akhir). Ketuk -> Rekap (keseluruhan / kelas / mapel).
- Kelengkapan = pasangan (anggota kelas sesi x mapel tidak diarsipkan) yang `nilaiAkhir`-nya tidak null, dibagi total pasangan. Dihitung di Dart dari `RepoNilai.nilaiSesi` + `RepoSiswa.anggotaSesi` (rumus nilai tetap dari `hitung.dart`).
- Mekanisme muat-ulang: `Sesi.versiData` + `tingkatkanData()` dipanggil setelah simpan/ubah nilai (InputNilai & RekapNilai). Beranda `context.watch<Sesi>()` dan memuat ulang via post-frame callback saat versi berubah -> kelengkapan/rata-rata otomatis berubah saat nilai diisi.
- `lib/widgets/cincin_progres.dart`: `CincinProgres` (CircularProgressIndicator strokeWidth 6 + teks persen di tengah) sesuai PRD bagian 9.
- Banner pengingat backup (bagian 6.3) sengaja ditunda ke Fase 7 agar menyatu dengan fitur Backup & Restore.

### Keputusan Fase 6
- `laporan_tab.dart` memuat seluruh mekanik xlsx (bangun template/export, simpan, bagikan, import) sebagai fungsi privat + model `_DataLaporan`/`_SiswaLaporan`/`_HasilImpor`, agar struktur folder tetap sesuai PRD (tidak menambah file baru).
- API paket diverifikasi dari source/pub.dev (versi terpasang), bukan tebakan:
  - `excel` 4.0.6: `Excel.createExcel()`, `rename('Sheet1','Nilai')`, `sheet.updateCell(CellIndex.indexByString(...), CellValue)`, subtype `TextCellValue/IntCellValue/DoubleCellValue/FormulaCellValue` (semua konstruktor positional), `encode()` -> `List<int>?`, baca via `Excel.decodeBytes` + `excel.tables.values.first.rows` + `cell.rowIndex/columnIndex/value`. `TextCellValue.value` adalah `TextSpan` (teks dibaca via `.value.text`).
  - `file_picker` 13.6.3 (API baru): `FilePicker.saveFile(dialogTitle, fileName, bytes)` -> `Uri?`; `FilePicker.pickFiles(type, allowedExtensions)` -> `List<PlatformFile>`; bytes via `file.readAsBytes()`.
  - `share_plus` 13.3.1 (API baru): `SharePlus.instance.share(ShareParams(files: [XFile...], fileNameOverrides: [...], text: ...))`; tipe `XFile` sudah diekspor share_plus (tidak perlu dependensi `cross_file` terpisah).
- Kolom RATA_UH/NILAI_AKHIR/STATUS ditulis sebagai RUMUS Excel (`FormulaCellValue`, awalan `=` sesuai contoh `setFormula` paket): `=IFERROR(AVERAGE(Dr:Mr),"")`, `=IF(OR(Or="",Nr=""),"",ROUND($B$5/100*Or+$B$6/100*Nr,2))`, `=IF(Pr="","Belum lengkap",IF(Pr>=$B$7,"Tuntas","Remedial"))`.
- Import: sheet pertama, cari baris header dengan kolom B = `NIS`; kelas/mapel/periode dari pilihan layar; NIS tak dikenal -> baris gagal; sel bukan angka 0-100 -> sel gagal; sel kosong -> dilewati (nilai lama tidak dihapus); kolom RATA/NILAI/STATUS diabaikan; ringkasan maksimal 20 alasan.
- Nama berkas: `Template_...`/`Nilai_<kelas>_<mapel>_S<semester>_<tahun-dengan-strip>.xlsx`; karakter non-alfanumerik pada nama kelas/mapel diganti `_` agar aman sebagai nama berkas.
- Import yang berhasil memanggil `Sesi.tingkatkanData()` agar Beranda/Rekap memuat ulang.

### Keputusan Fase 7
- `lib/screens/backup_restore.dart`: layar penuh (push dari Pengaturan) dengan dua kartu — Cadangkan & Pulihkan.
- Backup: `Db.tutup()` → baca berkas `nilai_siswa.db` → `Db.buka()` (dibungkus `try/finally` agar koneksi selalu terbuka kembali) → tulis berkas sementara `backup_nilai_YYYY-MM-DD_HHmm.db` di folder temporary → catat `backup_terakhir` → tawarkan Simpan (`FilePicker.saveFile` bytes) / Bagikan (`XFile(tempPath)`).
- Restore: `FilePicker.pickFiles(FileType.any)` → validasi pada salinan sementara read-only (`openDatabase(readOnly:true)`: wajib ada tabel tahun_ajaran/siswa/kelas/nilai dan `PRAGMA user_version` ≤ versi aplikasi; gagal → 'Berkas ini bukan backup aplikasi Nilai Siswa') → dialog konfirmasi → salinan pengaman `pengaman_sebelum_restore.db` di folder dokumen → `Db.tutup()` → timpa berkas → `Db.buka()` → `Sesi.reset()` → `pushAndRemoveUntil` ke Layar A.
- `RepoTahun.bacaPengaturan/tulisPengaturan` (generik) dipakai untuk `backup_terakhir`; `setTahunTerakhirDibuka` kini memakainya.
- Banner pengingat di Beranda tampil bila `backup_terakhir` kosong atau > 7 hari; tombolnya membuka layar Backup & Restore.
- Logika simpan/bagikan xlsx (laporan) dan db (backup) sengaja tidak digabung ke satu helper agar struktur folder tetap sesuai PRD; keduanya memakai pola `FilePicker.saveFile` + `SharePlus.instance.share(ShareParams(...))`.

### Keputusan Fase 8
- Ikon aplikasi diganti (mipmap semua densitas) dengan ikon sederhana buatan sendiri (latar ungu #5F33E1, simbol topi wisuda putih) memakai ImageMagick; tanpa aset pihak ketiga.
- `kelola_tahun_ajaran.dart`: daftar tahun ajaran dengan aksi Ubah bobot (slider 0-100, sumatif otomatis) dan Hapus (ketik nama tahun untuk konfirmasi). Ubah bobot menampilkan peringatan bila tahun sudah berisi nilai (`RepoNilai.tahunPunyaNilai`). Hapus tahun yang sedang aktif akan mereset sesi dan kembali ke Layar A.
- `RepoNilai.tahunPunyaNilai` ditambah (cek keberadaan nilai via join anggota_kelas→kelas berdasarkan tahun_ajaran_id).
- Pengaturan: "Kelola Tahun Ajaran" dihubungkan ke layar baru; "Tentang" menampilkan dialog nama aplikasi + versi 1.0.0 + deskripsi singkat (offline).
- Rapikan kecil: rename variabel `_sedatMuat` -> `_sedangMuat` (Beranda), komentar tab diperbarui, empty state/pesan error sudah berbahasa Indonesia dipertahankan.

### Keputusan Fitur Import Data Siswa (Fase 9 - tambahan user)
- `lib/screens/detail_kelas.dart` ditambahi menu **Unduh template siswa (.xlsx)** dan **Import siswa dari Excel** (di popup menu kelas), tanpa menambah file baru.
- Template: sheet `Siswa`, header baris 1 = `No | NIS | Nama`, 20 baris bernomor kosong; NIS/Nama diisi pengguna. Tawarkan Simpan (`FilePicker.saveFile` bytes) / Bagikan (`SharePlus.instance.share`, `XFile.fromData`).
- Import: `.xlsx` → sheet pertama → grid sel; cari baris header kolom B = `NIS` (fallback baris pertama bila tidak ada); kolom B=NIS, C=Nama; baris kosong dilewati; NIS/Nama kosong → gagal; NIS sudah ada di tabel `siswa` → pakai siswa itu; belum ada → `RepoSiswa.tambahSiswa`; `sudahAnggota` → dilewati (tidak duplikat), selain itu `tambahKeKelas`. Ringkasan dialog: baris diproses / ditambah / sudah ada / gagal (maks 20 rincian).
- Setelah import: `_muat()` daftar anggota + `Sesi.tingkatkanData()` agar Beranda (jumlah siswa/kelengkapan) ikut segar.
- Nama/NIS tidak diubah bila NIS sudah terdaftar (konsisten dengan alur tambah siswa manual yang minta konfirmasi); import mengikuti aturan "pakai siswa yang sudah ada" tanpa prompt per baris.

### Keputusan Sistem Pembaruan Otomatis (Fase 10 - tambahan user)
- `lib/core/pembaruan.dart`: cek rilis terbaru lewat GitHub REST API (`/repos/akunnft-ux/jurnalNilai/releases/latest`, tanpa token, User-Agent tetap diset), bandingkan tag `v<nomor>` dengan versi aplikasi dari `int.fromEnvironment('APP_VERSION')`, unduh asset `.apk` ke folder temporary dengan progres, lalu panggil MethodChannel `pasangApk`.
- Versi aplikasi tidak disimpan manual: workflow menyuntik `--dart-define=APP_VERSION=${{ github.run_number }}`, dan tag rilis memakai pola `v${{ github.run_number }}`. Build lokal (tanpa dart-define) dilaporkan sebagai 'lokal'/0.
- `lib/screens/pembaruan_tab.dart` (layar baru): cek versi, tampilkan catatan rilis, tombol "Unduh & Pasang" dengan progress bar, tombol "Periksa Ulang". Diakses dari Pengaturan → Pembaruan Aplikasi; Tentang menampilkan versi hasil dart-define.
- Android: `MainActivity.kt` menangani `pasangApk` dengan `FileProvider.getUriForFile` + `ACTION_VIEW` + `FLAG_GRANT_READ_URI_PERMISSION`; subclass `UpdateFileProvider` dipakai (bukan FileProvider langsung, sesuai rekomendasi docs Android). Manifest tambah `INTERNET`, `REQUEST_INSTALL_PACKAGES`, provider `${applicationId}.fileprovider` dengan `@xml/update_file_paths` (`cache-path` + `files-path`). Dependensi `androidx.core:core-ktx:1.13.1` ditambahkan di `android/app/build.gradle.kts` untuk FileProvider.
- Workflow Build: izin `contents: write`, upload APK ke artifact **dan** ke GitHub Releases (buat tag baru bila belum ada, `--clobber` bila re-run). Jadi setiap push/feature menghasilkan rilis yang bisa diunduh aplikasi.
- Pemasangan tetap butuh konfirmasi "Instal aplikasi tidak dikenal" dari Android (tidak bisa silent install untuk APK sideload). Karena tanda tangan APK sama (keystore sama), data aplikasi aman dan tidak perlu uninstall.

### Koreksi pembaruan otomatis (Fase 11 - Play Protect "harmful")
- Izin `REQUEST_INSTALL_PACKAGES` dan FileProvider/custom installer dicabut karena Play Protect menandai aplikasi sebagai harmful (kemampuan aplikasi memasang APK lain dianggap berisiko).
- `lib/core/pembaruan.dart`: hanya tetap melakukan cek versi lewat GitHub API (butuh `INTERNET`); tidak ada lagi `MethodChannel`, unduhan APK, atau `pasangApk`. `Pembaruan.halamanRilis` dibentuk dari tag (`https://github.com/akunnft-ux/jurnalNilai/releases/tag/v<N>`).
- `lib/screens/pembaruan_tab.dart`: tombol diubah jadi **Buka Halaman Rilis** memakai `url_launcher: ^6.3.3` (`launchUrl(uri, mode: LaunchMode.externalApplication)`). Unduh & install dilakukan pengguna lewat browser. Tidak ada progress bar/unduhan dalam aplikasi.
- Android: `MainActivity.kt` kembali ke `FlutterActivity` polos; hapus `UpdateFileProvider.kt`, `res/xml/update_file_paths.xml`, provider di manifest, dependensi `androidx.core:core-ktx`. Manifest masih menyimpan `INTERNET` + `<queries>` untuk skema `https` agar browser bisa dibuka di Android 11+.
- Memasang APK versi ini menimpa versi lama (keystore sama) → peringatan harmful hilang, data aman, tidak perlu uninstall. Bila Play Protect sempat memblokir pemasangan, matikan sementara "Scan apps with Play Protect", pasang, lalu aktifkan lagi.

### Perbaikan bug import siswa antar kelas (Fase 12)
- Gejala: import ke kelas kedua menampilkan 22 nama dari kelas pertama + 1 siswa baru, padahal file Excel dianggap sudah beda.
- Penyebab 1: `cariByNis` menemukan siswa lama dan **nama dari Excel diabaikan**, jadi perubahan nama tidak tersimpan. Sekarang bila NIS sudah ada tetapi namanya beda, `RepoSiswa.ubahSiswa` dipanggil dan dihitung sebagai `Nama diperbarui dari Excel` (NIS unik global → perubahan nama berlaku juga di kelas lain yang memakai NIS sama; hal ini dijelaskan di dialog ringkasan).
- Penyebab 2: nama berkas template hanya memakai nama kelas yang tersanitasi, sehingga dua kelas bisa menghasilkan nama file sama dan file lama terpakai ulang. Sekarang nama file menyertakan `id` kelas: `Template_Siswa_<nama>_<id>.xlsx`.
- Penjaga tambahan: template menulis penanda `Kelas: <nama> (id <id>)` di D1. Saat import, bila penanda ada tetapi id-nya bukan kelas saat ini, import ditolak dengan pesan jelas. File Excel buatan manual tanpa penanda tetap diterima (kompatibel mundur).

### NIS opsional (permintaan lanjutan)
- Import siswa: baris dengan NIS kosong tetap diproses selama **Nama terisi**. Karena `siswa.nis` bertipe UNIQUE, NIS kosong diberi penanda internal `AUTO-<idKelas>-r<nomorBaris>`; import ulang file yang sama memakai siswa yang sama (tidak duplikat). Jumlah baris tanpa NIS ditampilkan di dialog ringkasan.
- Tambah/edit siswa manual: NIS juga tidak lagi wajib. Bila dikosongkan saat tambah, dibuat penanda `AUTO-<idKelas>-<mikrodetik>`; bila dikosongkan saat edit, penanda lama dipertahankan (atau dibuat baru bawa NIS asli dihapus).
- Tampilan daftar/detail siswa menampilkan `—` untuk NIS berawalan `AUTO-`, agar pengguna tidak melihat kode internal. Pencarian tetap memakai nilai tersimpan.
- Template xlsx: header E1 ditambah catatan "NIS boleh dikosongkan; Nama wajib diisi"; kolom B tetap bernilai `NIS` agar deteksi header tidak berubah.
