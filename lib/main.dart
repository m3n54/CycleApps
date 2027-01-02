import 'dart:async';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'data/app_updater_service.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Aktifkan edge-to-edge eksplisit untuk Android 15/16 (API 35/36).
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));

  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    if (kDebugMode) {
      debugPrint('Uncaught platform error: $error\n$stack');
      return true;
    }
    // Biarkan fatal error di release tercatat oleh crash reporter sistem/OS
    // tanpa mencetak PII kesehatan reproduksi ke log.
    return false;
  };

  if (kReleaseMode) {
    ErrorWidget.builder = (FlutterErrorDetails details) {
      return const Material(
        color: Color(0xFFFDF8FA),
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.spa_outlined,
                  size: 40,
                  color: Color(0xFFBE185D),
                ),
                SizedBox(height: 12),
                Text(
                  'Tampilan sementara bermasalah',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Silakan kembali atau buka ulang aplikasi Siklus.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    };
  }

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  if (kIsWeb) {
    // Batasi sesi Web ke tab/sesi browser aktif agar komputer bersama tidak
    // menyimpan sesi login maupun cache IndexedDB data kesehatan secara permanen.
    try {
      await FirebaseAuth.instance.setPersistence(Persistence.SESSION);
    } catch (_) {}
  }

  FirebaseFirestore.instance.settings = Settings(
    persistenceEnabled: !kIsWeb,
    cacheSizeBytes: 50 * 1024 * 1024, // 50 MB LRU cap (mobile only)
  );

  // Bersihkan cache lokal Firestore saat belum ada akun aktif agar data
  // kesehatan reproduksi pengguna sebelumnya tidak tertinggal di disk.
  if (!kIsWeb && FirebaseAuth.instance.currentUser == null) {
    try {
      await FirebaseFirestore.instance.clearPersistence();
    } catch (_) {
      // Best-effort: abaikan bila persistence belum aktif atau tidak didukung platform.
    }
  }

  // Bersihkan file APK sementara OTA yang mungkin tersisa dari unduhan gagal.
  unawaited(cleanupStaleOtaApks());

  await initializeDateFormatting('id_ID');
  runApp(const ProviderScope(child: SiklusApp()));
}
