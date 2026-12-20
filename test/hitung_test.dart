import 'package:flutter_test/flutter_test.dart';
import 'package:nilai_siswa/core/hitung.dart';

void main() {
  group('rataUH', () {
    test('UH [60, 70] -> rata-rata 65', () {
      expect(rataUH(<double>[60, 70]), 65);
    });

    test('daftar kosong -> null', () {
      expect(rataUH(<double>[]), isNull);
    });

    test('satu elemen -> elemen itu', () {
      expect(rataUH(<double>[80]), 80);
    });
  });

  group('nilaiAkhir', () {
    test('rata 80, sumatif 76, bobot 60/40 -> 78.4', () {
      expect(nilaiAkhir(80, 76, 60, 40), 78.4);
    });

    test('rata 65, sumatif 70, bobot 60/40 -> 67', () {
      expect(nilaiAkhir(65, 70, 60, 40), 67);
    });

    test('rataUH null -> null', () {
      expect(nilaiAkhir(null, 76, 60, 40), isNull);
    });

    test('sumatif null -> null', () {
      expect(nilaiAkhir(80, null, 60, 40), isNull);
    });

    test('keduanya null -> null', () {
      expect(nilaiAkhir(null, null, 60, 40), isNull);
    });
  });

  group('semesterKe', () {
    test('semesterKe(2, 1, 2) = 3', () {
      expect(semesterKe(2, 1, 2), 3);
    });

    test('semesterKe(1, 1, 2) = 1', () {
      expect(semesterKe(1, 1, 2), 1);
    });

    test('semesterKe(3, 2, 2) = 6', () {
      expect(semesterKe(3, 2, 2), 6);
    });

    test('semesterKe(2, 3, 3) = 6', () {
      expect(semesterKe(2, 3, 3), 6);
    });
  });

  group('status', () {
    test('78.4 dengan KKM 75 -> Tuntas', () {
      expect(status(78.4, 75), 'Tuntas');
    });

    test('67 dengan KKM 75 -> Remedial', () {
      expect(status(67, 75), 'Remedial');
    });

    test('null -> Belum lengkap', () {
      expect(status(null, 75), 'Belum lengkap');
    });

    test('tepat sama dengan KKM -> Tuntas', () {
      expect(status(75, 75), 'Tuntas');
    });
  });

  group('round2', () {
    test('78.404 -> 78.4', () {
      expect(round2(78.404), 78.4);
    });

    test('67 -> 67', () {
      expect(round2(67), 67);
    });
  });
}
