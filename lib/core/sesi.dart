import 'package:flutter/foundation.dart';

/// Sesi kerja pengguna (PRD bagian 3): tahun ajaran, program, dan periode
/// yang dipilih sebelum masuk aplikasi. Diubah melalui [Provider] sehingga
/// semua layar utama membaca context yang sama.
class Sesi extends ChangeNotifier {
  int? _tahunAjaranId;
  int? _programId;
  int _periodeKe = 1;

  String _tahunAjaranNama = '';
  String _programNama = '';
  int _periodePerTahun = 2;
  int _programLamaStudi = 3;
  int _versiData = 0;

  /// Versi data nilai. Naik setiap kali nilai disimpan/dihapus, sehingga
  /// layar yang bergantung padanya (mis. Beranda) dapat memuat ulang.
  int get versiData => _versiData;

  /// Memacu pemuat ulang data di layar yang watching [versiData].
  void tingkatkanData() {
    _versiData++;
    notifyListeners();
  }

  int? get tahunAjaranId => _tahunAjaranId;
  int? get programId => _programId;
  int get periodeKe => _periodeKe;
  String get tahunAjaranNama => _tahunAjaranNama;
  String get programNama => _programNama;
  int get periodePerTahun => _periodePerTahun;

  /// Lama studi program sesi (2 atau 3), dipakai untuk batas tingkat kelas.
  int get programLamaStudi => _programLamaStudi;

  /// Sesi dianggap aktif bila tahun ajaran dan program sudah dipilih.
  bool get aktif => _tahunAjaranId != null && _programId != null;

  /// Label ringkas untuk chip sesi, contoh `2026/2027 · 3 Tahun · Ganjil`.
  String get labelSesi {
    if (!aktif) return '';
    final programPendek = _programNama.replaceFirst('Program ', '');
    return '$_tahunAjaranNama · $programPendek · ${labelPeriode(_periodeKe)}';
  }

  /// Label periode sesuai aturan PRD bagian 3.
  String labelPeriode(int periodeKe) {
    if (_periodePerTahun == 2) {
      return periodeKe == 1 ? 'Ganjil' : 'Genap';
    }
    return 'Periode $periodeKe';
  }

  /// Menyusun sesi baru (dipanggil dari Layar B).
  void atur({
    required int tahunAjaranId,
    required String tahunAjaranNama,
    required int programId,
    required String programNama,
    required int periodePerTahun,
    required int programLamaStudi,
    required int periodeKe,
  }) {
    _tahunAjaranId = tahunAjaranId;
    _tahunAjaranNama = tahunAjaranNama;
    _programId = programId;
    _programNama = programNama;
    _periodePerTahun = periodePerTahun;
    _programLamaStudi = programLamaStudi;
    _periodeKe = periodeKe;
    notifyListeners();
  }

  /// Mengosongkan sesi (dipakai setelah restore, PRD bagian 8).
  void reset() {
    _tahunAjaranId = null;
    _programId = null;
    _periodeKe = 1;
    _tahunAjaranNama = '';
    _programNama = '';
    _periodePerTahun = 2;
    _programLamaStudi = 3;
    notifyListeners();
  }
}
