import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/sesi.dart';
import 'core/tema.dart';
import 'screens/layar_a_tahun.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (_) => Sesi(),
      child: const AplikasiNilaiSiswa(),
    ),
  );
}

/// Aplikasi Nilai Siswa.
/// Fase 2: diawali Layar A (Pilih Tahun Ajaran); setelah sesi tersusun,
/// pengguna masuk ke Shell utama (lihat Layar B).
class AplikasiNilaiSiswa extends StatelessWidget {
  const AplikasiNilaiSiswa({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nilai Siswa',
      debugShowCheckedModeBanner: false,
      theme: Tema.terang,
      home: const LayarATahun(),
    );
  }
}
