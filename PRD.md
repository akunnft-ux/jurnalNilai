# PRD — Aplikasi Nilai Siswa (Android)

*Untuk agent OpenCode · Versi 1.1 · Tanpa Flutter lokal · Semua teks di layar: Bahasa Indonesia*

## 0. Aturan untuk agent (wajib dibaca)

1. Kerjakan **fase secara berurutan** (Fase 0 sampai 8, lihat bagian 10). Jangan lompat. Jangan mulai fase berikutnya sebelum kriteria selesai fase sekarang terpenuhi.
2. **Flutter dan Dart TIDAK terpasang di laptop. Jangan memasangnya dan jangan menjalankan perintah `flutter` atau `dart` secara lokal.** Semua perintah Flutter (create, pub add, analyze, test, build) dijalankan oleh GitHub Actions (bagian 11).
3. Kamu menulis kode di `lib/` dan `test/`, dan mengubah berkas konfigurasi seperlunya. Jangan membuat `pubspec.yaml` atau folder `android/` dari nol: keduanya dibuat oleh workflow Init.
4. Setelah tiap fase: `git add -A`, `git commit -m 'Fase N: ...'`, `git push`, lalu tunggu workflow **Build** dengan `gh run watch`. Jika gagal: `gh run view --log-failed`, perbaiki, push lagi. Fase hanya selesai jika Build **hijau** (analyze dan test lulus). Setelah itu beri tahu pemilik apa yang perlu diuji di HP dengan APK dari Artifacts, dan tunggu konfirmasi sebelum fase berikutnya.
5. **Jangan mengganti stack, nama tabel, atau nama kolom.** Pakai persis seperti dokumen ini.
6. **Tanpa code generation**: dilarang memakai `build_runner`, `drift`, `freezed`, `json_serializable`. Pakai `sqflite` dengan SQL biasa.
7. Karena kode tidak bisa dijalankan lokal, tulis kode yang **sederhana dan eksplisit**. Jika ragu soal API sebuah paket, baca contoh di halaman paket pub.dev. Jangan menebak nama fungsi.
8. Jika ada pilihan, ambil yang **paling sederhana** dan catat keputusannya di `CATATAN.md`. Jangan menambah fitur di luar dokumen ini.
9. Satu layar = satu file di `lib/screens/`. Logika hitung hanya di `lib/core/hitung.dart`.

## 1. Tujuan

Aplikasi Android offline untuk guru: mencatat nilai ulangan harian (UH) dan sumatif per semester, menghitung nilai akhir, import/export xlsx, dan backup/restore data. Data disimpan di SQLite lokal. Tanpa login, tanpa internet.

## 2. Stack (tetap)

- Flutter stable, Dart, Material 3, target Android saja. **Tidak terpasang di laptop**; hanya berjalan di GitHub Actions
- Paket (sudah ditambahkan otomatis oleh workflow Init, jangan diubah versinya): `sqflite`, `path`, `path_provider`, `provider`, `excel`, `file_picker`, `share_plus`, `intl`. Jika butuh paket tambahan, tulis di `pubspec.yaml` dengan versi `any`
- State: `provider` (ChangeNotifier), tidak ada paket state lain
- ID paket Android `id.nilaisiswa.nilai_siswa` (dibuat oleh Init), nama aplikasi `Nilai Siswa`
- Struktur folder:

```
lib/
  main.dart
  core/     db.dart  hitung.dart  tema.dart  format.dart  sesi.dart
  data/     repo_tahun.dart  repo_kelas.dart  repo_siswa.dart  repo_mapel.dart  repo_nilai.dart
  screens/  satu file per layar
  widgets/  komponen bersama (kartu, badge, cincin progres)
test/hitung_test.dart
.github/workflows/build.yml
CATATAN.md
```

## 3. Konsep inti

- **Tahun ajaran** (contoh `2026/2027`) menyimpan bobot nilai sendiri.
- **Program** ada dua dan tetap (data awal): Program 3 Tahun (`lama_studi` 3) dan Program 2 Tahun (`lama_studi` 2). Keduanya menempuh **6 semester**. Rumus: `periode_per_tahun = total_semester / lama_studi`. Jadi program 3 tahun = 2 periode per tahun, program 2 tahun = 3 periode per tahun. Tidak ada layar edit program di versi 1.
- **Periode** = urutan dalam satu tahun ajaran (1 sampai `periode_per_tahun`). Label: jika 2 periode, 1 = Ganjil dan 2 = Genap; jika 3 periode, Periode 1, Periode 2, Periode 3.
- **Semester ke-N** (1 sampai 6) dihitung otomatis: `semester_ke = (tingkat - 1) * periode_per_tahun + periode_ke`
- **Sesi** = pilihan pengguna sebelum masuk: `tahunAjaranId`, `programId`, `periodeKe` (disimpan di `lib/core/sesi.dart` sebagai ChangeNotifier). Semua layar utama hanya menampilkan kelas milik tahun ajaran + program sesi.
- Jenis nilai: **UH** (maksimal 10 per semester, urutan 1 sampai 10) dan **SUMATIF** (hanya 1 per semester, urutan 1).

## 4. Database

File `nilai_siswa.db`. Pada setiap koneksi aktifkan `PRAGMA foreign_keys = ON` (di `onConfigure`). Versi database 1. Buat semua tabel di `onCreate` persis seperti berikut:

```sql
CREATE TABLE tahun_ajaran (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  nama TEXT NOT NULL UNIQUE,            -- format 2026/2027
  bobot_uh INTEGER NOT NULL DEFAULT 60,
  bobot_sumatif INTEGER NOT NULL DEFAULT 40,
  dibuat_pada TEXT NOT NULL
);
CREATE TABLE program (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  nama TEXT NOT NULL UNIQUE,
  lama_studi INTEGER NOT NULL,
  total_semester INTEGER NOT NULL DEFAULT 6
);
CREATE TABLE siswa (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  nis TEXT NOT NULL UNIQUE,
  nama TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'aktif'  -- aktif | lulus
);
CREATE TABLE kelas (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  tahun_ajaran_id INTEGER NOT NULL REFERENCES tahun_ajaran(id) ON DELETE CASCADE,
  program_id INTEGER NOT NULL REFERENCES program(id),
  tingkat INTEGER NOT NULL,
  nama TEXT NOT NULL,
  UNIQUE (tahun_ajaran_id, program_id, nama)
);
CREATE TABLE anggota_kelas (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  siswa_id INTEGER NOT NULL REFERENCES siswa(id) ON DELETE CASCADE,
  kelas_id INTEGER NOT NULL REFERENCES kelas(id) ON DELETE CASCADE,
  UNIQUE (siswa_id, kelas_id)
);
CREATE TABLE mapel (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  nama TEXT NOT NULL UNIQUE,
  kode TEXT NOT NULL,
  warna INTEGER NOT NULL,
  keterangan TEXT,
  diarsipkan INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE kkm_mapel (
  tahun_ajaran_id INTEGER NOT NULL REFERENCES tahun_ajaran(id) ON DELETE CASCADE,
  mapel_id INTEGER NOT NULL REFERENCES mapel(id),
  kkm INTEGER NOT NULL DEFAULT 75,
  PRIMARY KEY (tahun_ajaran_id, mapel_id)
);
CREATE TABLE nilai (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  anggota_kelas_id INTEGER NOT NULL REFERENCES anggota_kelas(id) ON DELETE CASCADE,
  mapel_id INTEGER NOT NULL REFERENCES mapel(id),
  periode_ke INTEGER NOT NULL,
  jenis TEXT NOT NULL,                  -- UH | SUMATIF
  urutan INTEGER NOT NULL,
  skor REAL,                            -- NULL = belum dinilai
  tanggal TEXT,
  materi TEXT,
  CHECK ((jenis = 'UH' AND urutan BETWEEN 1 AND 10) OR (jenis = 'SUMATIF' AND urutan = 1)),
  CHECK (skor IS NULL OR (skor >= 0 AND skor <= 100)),
  UNIQUE (anggota_kelas_id, mapel_id, periode_ke, jenis, urutan)
);
CREATE TABLE pengaturan (kunci TEXT PRIMARY KEY, nilai TEXT);

INSERT INTO program (nama, lama_studi, total_semester)
VALUES ('Program 3 Tahun', 3, 6), ('Program 2 Tahun', 2, 6);
```

Kunci tabel `pengaturan` yang dipakai: `tahun_ajaran_terakhir`, `backup_terakhir` (tanggal ISO). `nilai.skor` kosong (NULL) berarti **belum dinilai**, bukan 0.

## 5. Rumus (`core/hitung.dart`, fungsi murni)

- `rataUH(List<double> skorTerisi)`: rata-rata; daftar kosong menghasilkan `null`
- `nilaiAkhir(rataUH, sumatif, bobotUH, bobotSumatif)`: jika salah satu `null` hasilnya `null`; selain itu `round2(bobotUH/100*rataUH + bobotSumatif/100*sumatif)`
- `status(nilaiAkhir, kkm)`: `null` menjadi `Belum lengkap`; `>= kkm` menjadi `Tuntas`; selain itu `Remedial`
- `semesterKe(tingkat, periodeKe, periodePerTahun)` sesuai rumus bagian 3
- Tampilan angka: maksimal 2 desimal, tanpa nol di belakang (78.4, 67)

Tes wajib di `test/hitung_test.dart`:

- Rata UH 80, sumatif 76, bobot 60/40 → nilai akhir **78.4**
- Rata UH 65, sumatif 70, bobot 60/40 → **67**
- UH \[60, 70\] → rata-rata 65; daftar kosong → null
- `semesterKe(2,1,2)` = 3; `semesterKe(1,1,2)` = 1; `semesterKe(3,2,2)` = 6; `semesterKe(2,3,3)` = 6
- Status: 78.4 dengan KKM 75 → Tuntas; 67 → Remedial; null → Belum lengkap

## 6. Layar dan alur

### 6.1 Sebelum masuk aplikasi (2 layar)

**Layar A: Pilih Tahun Ajaran** (layar pertama setiap aplikasi dibuka)

- Daftar kartu tahun ajaran; yang tersimpan di `tahun_ajaran_terakhir` diberi label 'Terakhir dibuka'. Ketuk kartu → Layar B.
- Tombol **+ Tambah Tahun Ajaran**. Jika daftar kosong, tampilkan teks ajakan dan tombol itu.
- Form tambah: `nama` (terisi otomatis tahun berikutnya dari yang terakhir; validasi `^\d{4}/\d{4}$`, tahun kedua = tahun pertama + 1, tidak boleh duplikat); `bobot_uh` (awal: salin dari tahun terakhir, bila belum ada 60); `bobot_sumatif` otomatis = 100 - bobot\_uh (hanya tampil); saklar **Salin kelas dan siswa dari tahun sebelumnya** (aktif jika ada tahun sebelumnya).
- Saat simpan (satu transaksi): insert tahun; salin baris `kkm_mapel` dari tahun sebelumnya; jika saklar aktif jalankan **aturan Salin**.
- **Aturan Salin**: untuk tiap kelas di tahun sebelumnya: jika `tingkat` < `lama_studi` programnya, buat kelas baru (tahun baru, program sama, `tingkat + 1`; nama: bila diawali angka yang sama dengan tingkat lama, ganti angka itu dengan tingkat baru, selain itu nama tetap) lalu salin anggotanya yang `status = 'aktif'`. Jika `tingkat` = `lama_studi`, ubah `siswa.status` anggotanya menjadi `lulus` dan **jangan** disalin. Kelas tingkat 1 untuk siswa baru dibuat manual oleh pengguna.

**Layar B: Pilih Semester**

- Untuk setiap baris tabel `program`: satu kartu berjudul nama program, berisi chip periode (1 sampai `periode_per_tahun`, berlabel seperti bagian 3). Ketuk chip → simpan sesi → masuk Shell utama.
- Tombol kembali ke Layar A.

### 6.2 Shell utama

- Bottom navigation 5 posisi: **Beranda, Siswa, + (Input Nilai, tombol bulat di tengah), Laporan, Pengaturan**.
- Header menampilkan chip sesi, contoh `2026/2027 · 3 Tahun · Ganjil`. Ketuk chip → bottom sheet: Ganti Tahun Ajaran (ke Layar A), Ganti Semester (ke Layar B).

### 6.3 Beranda

- Banner pengingat backup jika `backup_terakhir` kosong atau lebih dari 7 hari (tombol ke Backup).
- Kartu ungu **Kelengkapan nilai** dengan cincin persen. Definisi: dari semua pasangan (anggota kelas pada sesi × mapel tidak diarsipkan), persentase yang `nilaiAkhir`-nya tidak null. Tombol 'Lihat' → Rekap.
- Daftar horizontal **Kelas**: nama kelas, jumlah siswa, 'Semester ke-N', progress bar kelengkapan. Ketuk → Rekap kelas itu.
- Daftar **Mapel**: ikon berwarna, nama, cincin rata-rata nilai akhir. Ketuk → Rekap mapel itu.

### 6.4 Siswa

- Daftar kelas sesi (kartu) + tombol Tambah Kelas (nama, tingkat dropdown 1 sampai `lama_studi`). Hapus kelas dengan konfirmasi (nilai ikut terhapus).
- Ketuk kelas → daftar anggota + kolom cari. Tambah siswa: `nama` + `nis`; jika NIS sudah ada di tabel `siswa`, pakai siswa itu (tampilkan namanya untuk konfirmasi), jika belum buat baru; lalu tambahkan ke `anggota_kelas`. Edit nama/NIS. Keluarkan dari kelas dengan konfirmasi (nilai ikut terhapus).

### 6.5 Input Nilai (tombol + di tengah)

1. Pilih Kelas, lalu Mapel (dropdown, ada pilihan **+ Tambah Mapel** di bawah), lalu Jenis: `UH ke-1` sampai `UH ke-10`, atau `Sumatif` (UH berikutnya yang belum dipakai dipilih otomatis).
2. Isi `tanggal` (awal: hari ini) dan `materi` (opsional).
3. Daftar siswa dengan kolom angka (keyboard numerik, boleh desimal, terima titik dan koma). Nilai yang sudah ada terisi otomatis.
4. Tombol **Simpan**: sel terisi → upsert ke `nilai` (dengan `periode_ke` dari sesi); sel dikosongkan → hapus baris nilainya. Skor di luar 0 sampai 100 ditolak dengan pesan di bawah kolom.

### 6.6 Rekap Nilai

- Dropdown Kelas dan Mapel di atas; info `Semester ke-N · Bobot 60/40 · KKM 75` (angka dari data).
- Tabel yang bisa digeser horizontal: No, Nama, UH1 sampai UHn (n = urutan UH tertinggi yang terpakai, minimal 1), Sumatif, Rata UH, Nilai Akhir, Status (badge: Tuntas hijau, Remedial merah, Belum lengkap biru).
- Ketuk sel UH atau Sumatif → dialog ubah angka. Tombol **+ UH** membuka Input Nilai untuk UH berikutnya (maksimal 10, setelah itu tombol nonaktif).

### 6.7 Laporan

Tiga kartu: **Unduh Template**, **Import Nilai (xlsx)**, **Export Nilai (xlsx)**. Masing-masing meminta pilih Kelas dan Mapel (periode = sesi). Detail di bagian 7.

### 6.8 Pengaturan

- **Kelola Mapel**: daftar kartu; form: `nama` (unik), `kode`, `warna` (pilih dari 8 warna preset), `keterangan`, `KKM` (disimpan di `kkm_mapel` untuk tahun ajaran sesi; bila tidak ada baris, pakai 75). Mapel yang sudah punya nilai tidak boleh dihapus, hanya **Arsipkan** (hilang dari pilihan baru, nilai tetap aman).
- **Kelola Tahun Ajaran**: ubah `bobot_uh` (sumatif = 100 - UH; beri peringatan jika tahun itu sudah berisi nilai) dan hapus tahun (konfirmasi dengan mengetik nama tahun ajaran; semua kelas dan nilai tahun itu ikut terhapus).
- **Backup dan Restore** (bagian 8) dan **Tentang** (nama, versi).

## 7. Import dan export xlsx

Format sheet `Nilai` (sama untuk template dan export):

- Label di kolom A, isi di kolom B: B1 tahun ajaran, B2 kelas, B3 mapel, B4 periode (angka), B5 bobot UH (%), B6 bobot sumatif (%), B7 KKM.
- Baris 8 header: `No | NIS | Nama | UH1 … UH10 | SUMATIF | RATA_UH | NILAI_AKHIR | STATUS`. Posisi kolom: A No, B NIS, C Nama, D sampai M = UH1 sampai UH10, N = SUMATIF, O = RATA\_UH, P = NILAI\_AKHIR, Q = STATUS.
- Data mulai baris 9, satu siswa per baris (urut nama).
- Rumus untuk baris `{r}`: O = `=IFERROR(AVERAGE(D{r}:M{r}),"")`; P = `=IF(OR(O{r}="",N{r}=""),"",ROUND($B$5/100*O{r}+$B$6/100*N{r},2))`; Q = `=IF(P{r}="","Belum lengkap",IF(P{r}>=$B$7,"Tuntas","Remedial"))`. Jika paket `excel` tidak bisa menulis rumus, tulis angka hasil hitung dari `hitung.dart`.
- **Template**: sama dengan export tetapi sel nilai kosong; NIS dan Nama sudah terisi dari anggota kelas.
- **Export**: sel nilai terisi dari database. Nama file `Nilai_<kelas>_<mapel>_S<semester_ke>_<tahun-ajaran>.xlsx` (ganti `/` dengan `-`). Setelah dibuat tawarkan **Simpan ke perangkat** (`FilePicker.platform.saveFile` dengan `bytes`) dan **Bagikan** (`share_plus`).
- **Import**: pilih file `.xlsx`, baca sheet pertama, cari baris yang kolom B-nya `NIS`. Kelas, mapel, dan periode memakai **pilihan di layar**, bukan isi file. Aturan per baris: NIS tidak ada di kelas → baris gagal; sel UH/SUMATIF bukan angka atau di luar 0 sampai 100 → sel itu gagal; sel kosong → dilewati (nilai lama tidak dihapus); selain itu upsert. Kolom RATA\_UH, NILAI\_AKHIR, STATUS diabaikan. Akhiri dengan dialog ringkasan: jumlah baris diproses, nilai tersimpan, gagal, dan daftar `Baris n: alasan` (maksimal 20).

## 8. Backup dan Restore

Android menghapus semua data aplikasi saat di-uninstall, jadi backup harus keluar dari folder aplikasi.

- **Backup**: tutup koneksi DB, salin `nilai_siswa.db` ke berkas sementara `backup_nilai_YYYY-MM-DD_HHmm.db`, buka koneksi lagi. Tawarkan Simpan ke perangkat dan Bagikan. Catat `backup_terakhir`.
- **Restore**: pilih berkas (`FileType.any`). Validasi pada salinan sementara yang dibuka read-only: harus ada tabel `tahun_ajaran`, `siswa`, `kelas`, `nilai`, dan `user_version` tidak lebih besar dari versi aplikasi. Jika gagal, tampilkan 'Berkas ini bukan backup aplikasi Nilai Siswa'. Lalu dialog konfirmasi 'Data saat ini akan diganti'. Jika setuju: buat salinan pengaman `pengaman_sebelum_restore.db` di folder dokumen aplikasi, tutup DB, timpa berkas, buka lagi, reset sesi, kembali ke Layar A.
- Tidak perlu izin penyimpanan khusus (file\_picker memakai pemilih sistem).

## 9. Desain (cerah, modern, ungu)

- `ColorScheme.fromSeed(seedColor: Color(0xFF5F33E1))`, `useMaterial3: true`, lalu atur warna di `core/tema.dart`:
  - ungu utama `#5F33E1`, ungu muda `#EDE7FF`, latar `#F7F5FF`, kartu putih
  - teks `#24252C`, teks sekunder `#6E6A7C`
  - sukses `#22C55E` (latar `#D5F5E3`), bahaya `#EF4444` (latar `#FFE4E4`), info `#3B82F6` (latar `#E3F2FF`), aksen oranye `#FF9F43`, pink pastel `#FFE4F2`
- Kartu: radius 20, bayangan sangat lembut (blur 16, opasitas 0.06). Tombol utama: lebar penuh, tinggi 52, radius 16, ungu, teks putih tebal. Chip aktif: ungu penuh teks putih; chip lain putih abu. Badge status: pil kecil dengan latar warna muda.
- Latar layar: `Container` dengan `RadialGradient` samar di pojok (mint `#E9FBF3`, kuning `#FFF9E0`, lilac `#ECE6FF`) di atas warna latar.
- Bottom nav: `BottomAppBar` berlekuk + `FloatingActionButton` bulat ungu berikon plus, `centerDocked`.
- Cincin progres: `Stack` berisi `CircularProgressIndicator` (strokeWidth 6, value 0 sampai 1) dan teks persen di tengah.
- App bar: judul di tengah. Font Poppins di `assets/fonts` bila bisa diunduh dari repositori resmi Google Fonts; jika tidak bisa, pakai font bawaan.
- Ilustrasi Layar A: ikon besar Material (`Icons.school_rounded`) di dalam lingkaran ungu muda. Jangan memakai gambar karya orang lain.
- Setiap daftar punya tampilan kosong (empty state) berisi teks ajakan.

## 10. Fase kerja dan kriteria selesai

- **Fase 0: Setup.** (1) Agent membuat isi repo: `PRD.md`, `CATATAN.md`, dan **hanya** `.github/workflows/init.yml` (bagian 11), lalu push. (2) Pemilik menjalankan workflow **Init Proyek** sekali dari tab Actions. (3) Agent `git pull`, lalu menambahkan `build.yml`, `tema.dart`, dan shell kosong, lalu push. *Selesai:* Init sukses, Build hijau, dan APK muncul di Artifacts.
- **Fase 1: Database dan rumus.** `db.dart` (skema + data awal program), `hitung.dart`, `hitung_test.dart`. *Selesai:* Build hijau dengan semua kasus tes bagian 5 lulus.
- **Fase 2: Alur awal.** Layar A, B, form tambah tahun ajaran, aturan Salin, `sesi.dart`, shell + chip sesi. *Selesai:* Build hijau; di HP: tambah tahun, pilih semester, masuk shell; tutup dan buka lagi, data tetap ada.
- **Fase 3: Kelas, siswa, mapel.** Bagian 6.4 dan Kelola Mapel (termasuk KKM dan arsip). *Selesai:* semua CRUD jalan dan validasi unik bekerja.
- **Fase 4: Input nilai dan rekap.** Bagian 6.5 dan 6.6. *Selesai:* contoh bagian 5 menghasilkan 78.4 dan 67 di tabel rekap dengan status yang benar.
- **Fase 5: Beranda.** Bagian 6.3. *Selesai:* kelengkapan dan rata-rata tampil dan berubah saat nilai diisi.
- **Fase 6: Laporan.** Template, export, import (bagian 7). *Selesai:* file hasil export terbuka di Excel atau Google Sheets dengan rumus benar; import ulang file yang sama tidak menimbulkan duplikat.
- **Fase 7: Backup dan restore.** Bagian 8 dan banner pengingat. *Selesai:* backup, hapus data aplikasi, restore → semua data kembali.
- **Fase 8: Rapikan.** Empty state, pesan error berbahasa Indonesia, ikon aplikasi, nomor versi di Tentang. *Selesai:* semua uji manual di bawah lolos.

Uji manual akhir:

1. Buat tahun 2026/2027 dengan bobot 60/40.
2. Buat kelas di kedua program.
3. Isi 3 UH dan sumatif untuk 2 siswa, cek nilai akhir.
4. Pastikan 'Semester ke-N' di rekap sesuai rumus.
5. Export, lalu import ulang file yang sama.
6. Backup, hapus data, restore.
7. Buat tahun 2027/2028 dengan Salin: siswa di tingkat terakhir menjadi `lulus`, lainnya naik tingkat.

## 11. Build APK (GitHub Actions)

Ada dua workflow. Flutter hanya berjalan di sini, bukan di laptop.

**1. `.github/workflows/init.yml`**: dijalankan pemilik **sekali** (tab Actions, Init Proyek, Run workflow). Membuat kerangka proyek dan meng-commit-nya ke repo. Push berkas ini **sendirian** lebih dulu.

```yaml
name: Init Proyek
on: workflow_dispatch
permissions:
  contents: write
jobs:
  init:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          channel: stable
          cache: true
      - name: Buat kerangka Flutter
        run: |
          flutter create --org id.nilaisiswa --project-name nilai_siswa --platforms=android .
          flutter pub add sqflite path path_provider provider excel file_picker share_plus intl
          rm -f test/widget_test.dart
          cat > test/dasar_test.dart <<'EOF'
          import 'package:flutter_test/flutter_test.dart';
          void main() {
            test('dasar', () => expect(1 + 1, 2));
          }
          EOF
      - name: Commit
        run: |
          git config user.name github-actions
          git config user.email github-actions@users.noreply.github.com
          git add -A
          git commit -m 'Init kerangka Flutter'
          git push
```

**2. `.github/workflows/build.yml`**: jalan otomatis di setiap push ke `main`. Tambahkan **setelah** Init sukses dan kamu sudah `git pull` (sebelum itu belum ada `pubspec.yaml`, jadi Build pasti gagal):

```yaml
name: Build
on:
  push:
    branches: [main]
  workflow_dispatch:
concurrency:
  group: build-${{ github.ref }}
  cancel-in-progress: true
jobs:
  build:
    runs-on: ubuntu-latest
    env:
      KEYSTORE_B64: ${{ secrets.KEYSTORE_BASE64 }}
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: '17'
      - uses: subosito/flutter-action@v2
        with:
          channel: stable
          cache: true
      - run: flutter pub get
      - run: flutter analyze --no-fatal-infos
      - run: flutter test
      - name: Siapkan keystore
        if: env.KEYSTORE_B64 != ''
        run: |
          echo $KEYSTORE_B64 | base64 -d > android/app/release.jks
          echo storePassword=${{ secrets.KEYSTORE_PASSWORD }} > android/key.properties
          echo keyPassword=${{ secrets.KEY_PASSWORD }} >> android/key.properties
          echo keyAlias=${{ secrets.KEY_ALIAS }} >> android/key.properties
          echo storeFile=release.jks >> android/key.properties
      - run: flutter build apk --release
      - uses: actions/upload-artifact@v4
        with:
          name: nilai-siswa-apk
          path: build/app/outputs/flutter-apk/app-release.apk
```

Di `android/app/build.gradle(.kts)` (dibuat oleh Init): tambahkan `signingConfigs.release` yang membaca `android/key.properties`; jika berkas itu tidak ada (secrets belum diisi), pakai konfigurasi debug. Pastikan `key.properties` dan `*.jks` ada di `.gitignore`. **Jangan pernah** meng-commit keystore.

**Membaca hasil Build:** `gh run watch` (tunggu selesai), `gh run list --limit 3`, dan `gh run view --log-failed` untuk melihat log error. Satu putaran push dan Build memakan sekitar 3 sampai 6 menit, jadi buat commit kecil dan kerjakan satu hal per push. Jika `gh` tidak tersedia, minta pemilik menyalin log error dari tab Actions.

## 12. Langkah manual pemilik (bukan tugas agent)

1. Buat repositori GitHub (repo publik gratis tanpa batas menit; repo privat sekitar 2.000 menit per bulan), clone ke laptop, taruh `PRD.md` di dalamnya. Pasang GitHub CLI `gh` lalu `gh auth login`. Yang dibutuhkan di laptop hanya `git` dan `gh`; tidak perlu Flutter atau Android Studio.
2. **Sebelum memasang APK pertama di HP**, buat keystore sekali saja (butuh Java: `sudo apt install default-jre-headless`): `keytool -genkey -v -keystore release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias nilai`. APK yang ditandatangani kunci berbeda tidak bisa menimpa versi lama di HP, jadi kunci ini harus sudah dipakai sejak APK pertama.
3. Ubah ke base64 dengan `base64 -w0 release.jks`, lalu isi GitHub Secrets repositori: `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_PASSWORD`, `KEY_ALIAS` (isi `nilai`).
4. Simpan `release.jks` dan passwordnya di dua tempat aman. Jika hilang, update aplikasi di HP mengharuskan uninstall dan data lokal hilang (selamatkan dengan backup).
5. Setelah agent mem-push `init.yml`: buka tab Actions, pilih **Init Proyek**, klik Run workflow, tunggu hijau, lalu minta agent `git pull`.
6. Untuk menguji: setelah Build hijau, buka run tersebut, bagian Artifacts, unduh `nilai-siswa-apk`, ekstrak zip-nya, kirim APK ke HP, lalu pasang (izinkan instalasi dari sumber tidak dikenal).
