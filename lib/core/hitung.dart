/// Logika hitung nilai — fungsi murni (PRD bagian 5).
///
/// Semua fungsi di sini tidak punya efek samping dan tidak menyentuh
/// database atau UI, sehingga mudah diuji di [test/hitung_test.dart].

/// Membulatkan [x] ke 2 desimal (0.5 dibulatkan ke atas).
double round2(double x) => (x * 100).round() / 100;

/// Rata-rata UH dari daftar skor yang sudah terisi.
/// Daftar kosong menghasilkan `null` (belum ada nilai, bukan 0).
double? rataUH(List<double> skorTerisi) {
  if (skorTerisi.isEmpty) return null;
  double total = 0;
  for (final double s in skorTerisi) {
    total += s;
  }
  return total / skorTerisi.length;
}

/// Nilai akhir = bobotUH% * rataUH + bobotSumatif% * sumatif, dibulatkan 2 desimal.
/// Jika [rataUH] atau [sumatif] `null`, hasilnya `null` (belum lengkap).
double? nilaiAkhir(
  double? rataUH,
  double? sumatif,
  int bobotUH,
  int bobotSumatif,
) {
  if (rataUH == null || sumatif == null) return null;
  return round2(bobotUH / 100 * rataUH + bobotSumatif / 100 * sumatif);
}

/// Status kelulusan terhadap [kkm]:
/// - `null` -> 'Belum lengkap'
/// - `>= kkm` -> 'Tuntas'
/// - selain itu -> 'Remedial'
String status(double? nilaiAkhir, int kkm) {
  if (nilaiAkhir == null) return 'Belum lengkap';
  return nilaiAkhir >= kkm ? 'Tuntas' : 'Remedial';
}

/// Semester ke-N dalam jenjang (PRD bagian 3):
/// `semesterKe = (tingkat - 1) * periodePerTahun + periodeKe`.
int semesterKe(int tingkat, int periodeKe, int periodePerTahun) {
  return (tingkat - 1) * periodePerTahun + periodeKe;
}
