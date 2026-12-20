import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Pengecekan dan pemasangan pembaruan APK dari GitHub Releases.
///
/// Versi aplikasi diambil dari `--dart-define=APP_VERSION=<nomor run>` yang
/// disuntikkan workflow Build. Tag rilis dibuat dengan pola `v<nomor>`.
/// Tanpa dart-define (build lokal), nilai 0 dipakai sehingga selalu dianggap
/// perlu pembaruan bila ada rilis.
class Pembaruan {
  final int versi;
  final String urlApk;
  final String namaFile;
  final String catatan;

  const Pembaruan({
    required this.versi,
    required this.urlApk,
    required this.namaFile,
    required this.catatan,
  });

  String get labelVersi => 'v$versi';
}

class PembaruanError implements Exception {
  final String pesan;
  const PembaruanError(this.pesan);

  @override
  String toString() => pesan;
}

int get versiAplikasi =>
    int.tryParse(const String.fromEnvironment('APP_VERSION', defaultValue: '0')) ?? 0;

const _channel = MethodChannel('id.nilaisiswa.nilai_siswa/pembaruan');
const _repo = 'akunnft-ux/jurnalNilai';
const _urlRilisTerbaru = 'https://api.github.com/repos/$_repo/releases/latest';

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

    final assets = (data['assets'] as List<dynamic>? ?? []);
    Map<String, dynamic>? apk;
    for (final a in assets) {
      if (a is Map<String, dynamic>) {
        final nama = (a['name'] as String?) ?? '';
        if (nama.toLowerCase().endsWith('.apk')) {
          apk = a;
          break;
        }
      }
    }
    if (apk == null) {
      throw const PembaruanError('Rilis terbaru belum menyertakan berkas APK');
    }
    return Pembaruan(
      versi: versi,
      urlApk: (apk['browser_download_url'] as String?) ?? '',
      namaFile: (apk['name'] as String?) ?? 'app-release.apk',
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

/// Mengunduh APK ke folder sementara. [onProgres] menerima nilai 0..1.
Future<String> unduhApk(
  Pembaruan info, {
  void Function(double)? onProgres,
}) async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(Uri.parse(info.urlApk));
    request.followRedirects = true;
    request.headers.set('User-Agent', 'nilai-siswa-app');
    final response = await request.close();
    if (response.statusCode != 200) {
      throw PembaruanError('Gagal mengunduh APK (HTTP ${response.statusCode})');
    }
    final total = response.contentLength;
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/pembaruan_${info.versi}.apk');
    final sink = file.openWrite();
    var diterima = 0;
    try {
      await for (final chunk in response) {
        sink.add(chunk);
        diterima += chunk.length;
        if (total > 0) onProgres?.call((diterima / total).clamp(0.0, 1.0).toDouble());
      }
    } finally {
      await sink.close();
    }
    return file.path;
  } on SocketException {
    throw const PembaruanError('Tidak ada koneksi internet');
  } on PembaruanError {
    rethrow;
  } catch (e) {
    throw PembaruanError('Gagal mengunduh APK: $e');
  } finally {
    client.close();
  }
}

/// Meminta Android membuka installer untuk berkas APK yang sudah diunduh.
/// Implementasi native memakai FileProvider + ACTION_VIEW dan memerlukan
/// izin REQUEST_INSTALL_PACKAGES di AndroidManifest.xml.
Future<void> pasangApk(String path) async {
  try {
    await _channel.invokeMethod<void>('pasangApk', <String, dynamic>{'path': path});
  } on PlatformException catch (e) {
    throw PembaruanError(e.message ?? 'Gagal membuka installer');
  }
}
