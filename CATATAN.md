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
