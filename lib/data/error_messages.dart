import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'profile_repository.dart';

/// Maps arbitrary exceptions into safe, user-facing Indonesian messages.
/// Technical details are logged only when [kDebugMode] is true.
String friendlyErrorMessage(
  Object error, {
  String fallback = 'Terjadi kesalahan. Silakan coba lagi.',
}) {
  if (error is JoinException) {
    return error.message;
  }
  if (kDebugMode) {
    debugPrint('Error: $error');
  }
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return 'Anda tidak memiliki izin untuk melakukan tindakan ini.';
      case 'unavailable':
      case 'network-request-failed':
        return 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';
      case 'deadline-exceeded':
        return 'Koneksi terlalu lama. Silakan coba lagi.';
      case 'not-found':
        return 'Data tidak ditemukan.';
    }
  }
  return fallback;
}
