import 'package:flutter/material.dart';

import '../core/tema.dart';

/// Cincin progres dengan teks persen di tengah (PRD bagian 9).
class CincinProgres extends StatelessWidget {
  /// Nilai 0 sampai 1.
  final double nilai;

  /// Teks di tengah cincin, misalnya `75%`.
  final String label;
  final double ukuran;
  final Color warna;
  final Color warnaLatar;

  const CincinProgres({
    super.key,
    required this.nilai,
    required this.label,
    this.ukuran = 64,
    this.warna = Tema.unguUtama,
    this.warnaLatar = Tema.unguMuda,
  });

  @override
  Widget build(BuildContext context) {
    final v = (nilai.isNaN ? 0.0 : nilai).clamp(0.0, 1.0).toDouble();
    return SizedBox(
      width: ukuran,
      height: ukuran,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: v,
            strokeWidth: 6,
            color: warna,
            backgroundColor: warnaLatar,
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: ukuran * 0.24,
              fontWeight: FontWeight.bold,
              color: Tema.teks,
            ),
          ),
        ],
      ),
    );
  }
}
