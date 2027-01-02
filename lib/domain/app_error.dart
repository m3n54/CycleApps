import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import '../data/auth_repository.dart';
import '../data/profile_repository.dart';

/// Mengubah error/exception mentah menjadi pesan aman berbahasa Indonesia
/// tanpa membocorkan path internal Firestore atau detail SDK ke UI.
String appErrorMessage(
  Object error, {
  String fallback =
      'Terjadi kesalahan. Pastikan koneksi internet aktif dan coba lagi.',
}) {
  if (error is JoinException) {
    return error.message;
  }
  if (error is TimeoutException) {
    return 'Permintaan melebihi batas waktu. Periksa koneksi internet Anda.';
  }
  if (error is FirebaseAuthException) {
    return authErrorMessage(error);
  }
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return 'Anda tidak memiliki izin untuk melakukan tindakan ini.';
      case 'unauthenticated':
        return 'Sesi masuk Anda telah berakhir. Silakan masuk kembali.';
      case 'unavailable':
        return 'Layanan sedang tidak dapat dijangkau. Coba lagi beberapa saat.';
      case 'deadline-exceeded':
        return 'Koneksi terlalu lambat. Coba lagi.';
      case 'not-found':
        return 'Data tidak ditemukan.';
      case 'aborted':
      case 'cancelled':
        return 'Operasi dibatalkan sementara. Silakan coba lagi.';
      case 'failed-precondition':
        return 'Operasi tidak dapat diproses saat ini. Coba muat ulang.';
      case 'resource-exhausted':
        return 'Terlalu banyak permintaan. Coba lagi nanti.';
    }
  }
  return fallback;
}
