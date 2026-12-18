import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:ota_update/ota_update.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

/// Versi aplikasi saat ini (sesuai `pubspec.yaml`).
const String kAppVersion = '1.0.3';
const int kAppVersionCode = 4;

/// Status pemeriksaan pembaruan aplikasi yang independen dari transport OTA.
enum AppUpdateCheckResult {
  unavailable,
  upToDate,
  outdated,
  restartRequired,
}

/// Sumber pembaruan aplikasi yang tersedia.
enum AppUpdateSource {
  none,
  apk,
  shorebird,
}

/// Abstraksi eksekusi `OtaUpdate().execute(...)` agar dapat diuji tanpa platform channel.
typedef OtaExecuteFn = Stream<OtaEvent> Function(
  String url, {
  String? destinationFilename,
  String? sha256checksum,
});

/// Informasi rilis aplikasi terbaru dari remote (Firestore / GitHub).
class AppReleaseInfo {
  const AppReleaseInfo({
    required this.versionCode,
    required this.versionName,
    required this.releaseNotes,
    required this.downloadUrl,
    this.sha256 = '',
    this.forceUpdate = false,
  });

  final int versionCode;
  final String versionName;
  final String releaseNotes;
  final String downloadUrl;
  final String sha256;
  final bool forceUpdate;

  static const Set<String> trustedDownloadHosts = {
    'github.com',
    'objects.githubusercontent.com',
    'release-assets.githubusercontent.com',
    'firebasestorage.googleapis.com',
  };

  static final RegExp _sha256Pattern = RegExp(r'^[0-9a-fA-F]{64}$');

  /// Memastikan URL unduhan APK menggunakan HTTPS tanpa kredensial/port khusus pada host tepercaya.
  static bool isTrustedDownloadUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return false;
    if (uri.scheme.toLowerCase() != 'https') return false;
    if (uri.hasPort || uri.userInfo.isNotEmpty) return false;
    return trustedDownloadHosts.contains(uri.host.toLowerCase());
  }

  /// Memastikan checksum SHA-256 terdiri dari tepat 64 karakter heksadesimal.
  static bool isValidSha256(String value) {
    return _sha256Pattern.hasMatch(value.trim());
  }

  factory AppReleaseInfo.fromMap(Map<String, dynamic> map) {
    return AppReleaseInfo(
      versionCode: (map['versionCode'] as num?)?.toInt() ?? 1,
      versionName: (map['versionName'] as String?) ?? '1.0.0',
      releaseNotes:
          (map['releaseNotes'] as String?) ?? 'Pembaruan aplikasi Siklus.',
      downloadUrl: (map['downloadUrl'] as String?)?.trim() ?? '',
      sha256: (map['sha256'] as String?)?.trim() ?? '',
      forceUpdate: (map['forceUpdate'] as bool?) ?? false,
    );
  }
}

/// Abstraksi layanan OTA Update (In-App Direct APK & Shorebird Code Push).
abstract class AppUpdaterService {
  /// Apakah engine OTA aktif pada build saat ini.
  bool get isAvailable;

  /// Informasi rilis terbaru yang ditemukan saat pengecekan (null jika belum ada / up to date).
  AppReleaseInfo? get latestReleaseInfo;

  /// Sumber pembaruan terakhir yang terdeteksi saat pemeriksaan atau pengunduhan.
  AppUpdateSource get lastUpdateSource;

  /// Membaca nomor patch aktif saat ini (null jika belum ada patch / rilis dasar).
  Future<int?> readCurrentPatchNumber();

  /// Membaca nomor patch berikutnya yang sudah terunduh dan menunggu restart.
  Future<int?> readNextPatchNumber();

  /// Mengecek apakah ada versi baru di Firestore atau server Shorebird.
  Future<AppUpdateCheckResult> checkForUpdate();

  /// Mengunduh update terbaru secara in-app dengan pelaporan progress.
  Future<void> downloadUpdate({void Function(int progress)? onProgress});
}

class CombinedAppUpdaterService implements AppUpdaterService {
  CombinedAppUpdaterService({
    this.firestore,
    ShorebirdUpdater? updater,
    OtaExecuteFn? otaExecute,
  })  : _updater = updater ?? ShorebirdUpdater(),
        _otaExecute = otaExecute ?? _defaultOtaExecute;

  static Stream<OtaEvent> _defaultOtaExecute(
    String url, {
    String? destinationFilename,
    String? sha256checksum,
  }) {
    return OtaUpdate().execute(
      url,
      destinationFilename: destinationFilename,
      sha256checksum: sha256checksum,
    );
  }

  final FirebaseFirestore? firestore;
  final ShorebirdUpdater _updater;
  final OtaExecuteFn _otaExecute;
  AppReleaseInfo? _latestReleaseInfo;
  AppUpdateSource _lastUpdateSource = AppUpdateSource.none;

  @override
  AppReleaseInfo? get latestReleaseInfo => _latestReleaseInfo;

  @override
  AppUpdateSource get lastUpdateSource => _lastUpdateSource;

  @override
  bool get isAvailable {
    if (kIsWeb) return false;
    if (defaultTargetPlatform == TargetPlatform.android) return true;
    try {
      return _updater.isAvailable;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<int?> readCurrentPatchNumber() async {
    try {
      if (_updater.isAvailable) {
        final patch = await _updater.readCurrentPatch();
        return patch?.number;
      }
    } catch (e) {
      debugPrint('Read current patch error: $e');
    }
    return null;
  }

  @override
  Future<int?> readNextPatchNumber() async {
    try {
      if (_updater.isAvailable) {
        final patch = await _updater.readNextPatch();
        return patch?.number;
      }
    } catch (e) {
      debugPrint('Read next patch error: $e');
    }
    return null;
  }

  @override
  Future<AppUpdateCheckResult> checkForUpdate() async {
    _latestReleaseInfo = null;
    _lastUpdateSource = AppUpdateSource.none;

    if (!isAvailable) return AppUpdateCheckResult.unavailable;

    // 1. Cek Firestore remote version config (In-App Direct APK dengan verifikasi host & SHA-256)
    final db = firestore;
    if (db != null) {
      try {
        final doc = await db.collection('app_config').doc('version').get();
        if (doc.exists && doc.data() != null) {
          final release = AppReleaseInfo.fromMap(doc.data()!);
          if (release.versionCode > kAppVersionCode &&
              AppReleaseInfo.isTrustedDownloadUrl(release.downloadUrl) &&
              AppReleaseInfo.isValidSha256(release.sha256)) {
            _latestReleaseInfo = release;
            _lastUpdateSource = AppUpdateSource.apk;
            return AppUpdateCheckResult.outdated;
          }
        }
      } catch (e) {
        debugPrint('Firestore update check error: $e');
      }
    }

    // 2. Cek Shorebird jika engine tersedia
    if (_updater.isAvailable) {
      final status = await _updater.checkForUpdate();
      switch (status) {
        case UpdateStatus.outdated:
          _lastUpdateSource = AppUpdateSource.shorebird;
          return AppUpdateCheckResult.outdated;
        case UpdateStatus.restartRequired:
          _lastUpdateSource = AppUpdateSource.shorebird;
          return AppUpdateCheckResult.restartRequired;
        case UpdateStatus.upToDate:
          _lastUpdateSource = AppUpdateSource.none;
          return AppUpdateCheckResult.upToDate;
        case UpdateStatus.unavailable:
          _lastUpdateSource = AppUpdateSource.none;
          return AppUpdateCheckResult.unavailable;
      }
    }

    return AppUpdateCheckResult.upToDate;
  }

  @override
  Future<void> downloadUpdate({void Function(int progress)? onProgress}) async {
    if (!isAvailable) return;

    final release = _latestReleaseInfo;
    if (release != null) {
      if (!AppReleaseInfo.isTrustedDownloadUrl(release.downloadUrl) ||
          !AppReleaseInfo.isValidSha256(release.sha256)) {
        throw StateError(
          'Metadata pembaruan APK tidak valid atau tidak berasal dari sumber tepercaya.',
        );
      }

      _lastUpdateSource = AppUpdateSource.apk;
      final completer = Completer<void>();
      StreamSubscription<OtaEvent>? sub;
      try {
        sub = _otaExecute(
          release.downloadUrl.trim(),
          destinationFilename: 'siklus-release.apk',
          sha256checksum: release.sha256.trim().toLowerCase(),
        ).listen(
          (OtaEvent event) {
            if (event.status == OtaStatus.DOWNLOADING) {
              final progress = (int.tryParse(event.value ?? '0') ?? 0).clamp(0, 100);
              onProgress?.call(progress);
            } else if (event.status == OtaStatus.INSTALLING ||
                event.status == OtaStatus.INSTALLATION_DONE) {
              onProgress?.call(100);
              if (!completer.isCompleted) {
                completer.complete();
              }
            } else {
              if (!completer.isCompleted) {
                completer.completeError(
                  Exception(
                    'Gagal mengunduh pembaruan (${event.status.name}): ${event.value ?? ''}',
                  ),
                );
              }
            }
          },
          onError: (Object err) {
            if (!completer.isCompleted) {
              completer.completeError(err);
            }
          },
          onDone: () {
            if (!completer.isCompleted) {
              completer.completeError(
                StateError('Aliran unduhan pembaruan berakhir sebelum pemasangan dimulai.'),
              );
            }
          },
        );
        await completer.future;
      } catch (e) {
        debugPrint('In-app OTA download error: $e');
        rethrow;
      } finally {
        await sub?.cancel();
      }
      return;
    }

    // Fallback Shorebird updater: biarkan error merambat ke AppUpdateController
    if (_updater.isAvailable) {
      _lastUpdateSource = AppUpdateSource.shorebird;
      await _updater.update();
    }
  }
}
