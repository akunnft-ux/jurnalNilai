import 'dart:convert';
import 'dart:io';

/// Pengecekan rilis terbaru di GitHub Releases.
///
/// Aplikasi sengaja tidak memasang APK sendiri (tidak meminta izin
/// REQUEST_INSTALL_PACKAGES, karena memicu peringatan "harmful" di Play
/// Protect). Setelah mengetahui versi terbaru, pengguna dibawa ke halaman
/// rilis di browser untuk mengunduh dan memasang secara manual.
class Pembaruan {
  final int versi;
  final String catatan;

  const Pembaruan({required this.versi, required this.catatan});

  String get labelVersi => 'v$versi';

  String get halamanRilis =>
      'https://github.com/akunnft-ux/jurnalNilai/releases/tag/$labelVersi';
}

class PembaruanError implements Exception {
  final String pesan;
  const PembaruanError(this.pesan);

  @override
  String toString() => pesan;
}

int get versiAplikasi =>
    int.tryParse(const String.fromEnvironment('APP_VERSION', defaultValue: '0')) ?? 0;

const _urlRilisTerbaru =
    'https://api.github.com/repos/akunnft-ux/jurnalNilai/releases/latest';

/// Mengambil rilis terbaru. null bila sudah versi terbaru atau belum ada rilis.
Future<Pembaruan?> cekPembaruan() async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(Uri.parse(_urlRilisTerbaru));
    request.headers.set('User-Agent', 'nilai-siswa-app');
    request.headers.set('Accept', 'application/vnd.github+json');
    final response = await request.close();
    final body = await utf8.decoder.bind(response).join();
    if (response.statusCode != 200) {
      throw PembaruanError('Gagal memeriksa pembaruan (HTTP ${response.statusCode})');
    }
    final data = jsonDecode(body) as Map<String, dynamic>;
    final tag = (data['tag_name'] as String?) ?? '';
    final versi = int.tryParse(tag.replaceFirst(RegExp(r'^v'), ''));
    if (versi == null || versi <= versiAplikasi) return null;
    return Pembaruan(
      versi: versi,
      catatan: (data['body'] as String?)?.trim() ?? '',
    );
  } on SocketException {
    throw const PembaruanError('Tidak ada koneksi internet');
  } on PembaruanError {
    rethrow;
  } catch (e) {
    throw PembaruanError('Gagal memeriksa pembaruan: $e');
  } finally {
    client.close();
  }
}
