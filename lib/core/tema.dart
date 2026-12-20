import 'package:flutter/material.dart';

/// Tema aplikasi Nilai Siswa — cerah, modern, ungu.
/// Semua warna dan gaya terpusat di sini sesuai PRD bagian 9.
class Tema {
  Tema._();

  // Warna utama
  static const Color unguUtama = Color(0xFF5F33E1);
  static const Color unguMuda = Color(0xFFEDE7FF);
  static const Color latar = Color(0xFFF7F5FF);
  static const Color kartu = Colors.white;

  // Teks
  static const Color teks = Color(0xFF24252C);
  static const Color teksSekunder = Color(0xFF6E6A7C);

  // Status
  static const Color sukses = Color(0xFF22C55E);
  static const Color suksesLatar = Color(0xFFD5F5E3);
  static const Color bahaya = Color(0xFFEF4444);
  static const Color bahayaLatar = Color(0xFFFFE4E4);
  static const Color info = Color(0xFF3B82F6);
  static const Color infoLatar = Color(0xFFE3F2FF);

  // Aksen
  static const Color oranye = Color(0xFFFF9F43);
  static const Color pinkPastel = Color(0xFFFFE4F2);

  // Warna sudut latar (RadialGradient samar)
  static const Color mint = Color(0xFFE9FBF3);
  static const Color kuning = Color(0xFFFFF9E0);
  static const Color lilac = Color(0xFFECE6FF);

  // 8 warna preset untuk mapel
  static const List<Color> warnaMapelPreset = [
    unguUtama,
    info,
    sukses,
    oranye,
    Color(0xFFEC4899),
    Color(0xFF14B8A6),
    Color(0xFF8B5CF6),
    Color(0xFFF59E0B),
  ];

  /// ThemeData utama aplikasi.
  static ThemeData get terang {
    final base = ColorScheme.fromSeed(
      seedColor: unguUtama,
      brightness: Brightness.light,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: base.copyWith(
        primary: unguUtama,
        onPrimary: Colors.white,
        secondary: unguUtama,
        surface: kartu,
        error: bahaya,
      ),
      scaffoldBackgroundColor: latar,
      fontFamily: 'Poppins',
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        backgroundColor: Color(0x00F7F5FF),
        foregroundColor: teks,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: teks,
        ),
      ),
      cardTheme: CardThemeData(
        color: kartu,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: unguUtama,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: unguUtama,
          minimumSize: const Size.fromHeight(52),
          side: const BorderSide(color: unguUtama, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE5E1F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE5E1F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: unguUtama, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: bahaya),
        ),
        labelStyle: const TextStyle(color: teksSekunder),
        hintStyle: const TextStyle(color: teksSekunder),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        side: const BorderSide(color: Color(0xFFE5E1F0)),
        labelStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 13,
          color: teks,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      bottomAppBarTheme: const BottomAppBarThemeData(
        color: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: unguUtama,
        foregroundColor: Colors.white,
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFEDE9F7),
        thickness: 1,
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.bold,
          color: teks,
        ),
        headlineMedium: TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.bold,
          color: teks,
        ),
        titleLarge: TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w600,
          color: teks,
        ),
        titleMedium: TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w600,
          color: teks,
        ),
        bodyLarge: TextStyle(fontFamily: 'Poppins', color: teks),
        bodyMedium: TextStyle(fontFamily: 'Poppins', color: teks),
        bodySmall: TextStyle(fontFamily: 'Poppins', color: teksSekunder),
        labelLarge: TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w600,
          color: teks,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: teks,
        contentTextStyle: const TextStyle(fontFamily: 'Poppins', color: Colors.white),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        backgroundColor: Colors.white,
      ),
    );
  }
}

/// Latar layar dengan RadialGradient samar di pojok (PRD bagian 9).
class LatarLayar extends StatelessWidget {
  final Widget child;
  const LatarLayar({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Tema.latar,
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.topLeft,
          radius: 1.2,
          colors: [Tema.mint, Tema.latar],
          stops: [0.0, 0.5],
        ),
      ),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topRight,
            radius: 1.0,
            colors: [Tema.kuning, Colors.transparent],
            stops: [0.0, 0.4],
          ),
        ),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.bottomCenter,
              radius: 1.1,
              colors: [Tema.lilac, Colors.transparent],
              stops: [0.0, 0.45],
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Kartu putih dengan radius 20 dan bayangan sangat lembut (PRD bagian 9).
class KartuLembut extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  const KartuLembut({
    super.key,
    required this.child,
    this.margin,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Tema.kartu,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000), // opasitas ~0.06
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: onTap != null
          ? Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(20),
                child: child,
              ),
            )
          : child,
    );
  }
}
