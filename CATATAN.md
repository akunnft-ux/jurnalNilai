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
