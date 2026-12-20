// Formatting dan parsing angka (PRD bagian 5 dan 6.5).

// Format tampilan: maksimal 2 desimal, tanpa nol di belakang (78.4, 67).
// null ditampilkan sebagai '-'.
String formatAngka(double? x) {
  if (x == null) return '-';
  final r = (x * 100).round() / 100;
  if (r == r.roundToDouble()) return r.toInt().toString();
  var s = r.toStringAsFixed(2);
  s = s.replaceFirst(RegExp(r'0+$'), '');
  s = s.replaceFirst(RegExp(r'\.$'), '');
  return s;
}

// Parse desimal yang menerima titik maupun koma (contoh "78,4" atau "78.4").
// Mengembalikan null bila kosong atau bukan angka valid.
double? parseDesimal(String input) {
  final normalized = input.trim().replaceAll(',', '.');
  if (normalized.isEmpty) return null;
  return double.tryParse(normalized);
}
