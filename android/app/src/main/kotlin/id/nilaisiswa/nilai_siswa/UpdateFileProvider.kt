package id.nilaisiswa.nilai_siswa

import androidx.core.content.FileProvider

/// FileProvider khusus untuk berkas APK hasil unduhan pembaruan.
/// Mendefinisikan subclass (bukan memakai FileProvider langsung) sesuai
/// rekomendasi dokumentasi Android untuk menghindari crash di beberapa perangkat.
class UpdateFileProvider : FileProvider()
