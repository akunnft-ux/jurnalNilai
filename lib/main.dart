import 'package:flutter/material.dart';

import 'core/tema.dart';
import 'screens/shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AplikasiNilaiSiswa());
}

/// Aplikasi Nilai Siswa — Fase 0: shell kosong langsung tampil.
/// Fase 2: alur Layar A (tahun ajaran) -> Layar B (semester) -> Shell.
class AplikasiNilaiSiswa extends StatelessWidget {
  const AplikasiNilaiSiswa({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nilai Siswa',
      debugShowCheckedModeBanner: false,
      theme: Tema.terang,
      home: const Shell(),
    );
  }
}
