import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:ota_update/ota_update.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

/// Versi aplikasi saat ini (dapat di-override saat build via `--dart-define`).
const String kAppVersion = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: '1.1.1',
);
const int kAppVersionCode = int.fromEnvironment(
  'APP_VERSION_CODE',
  defaultValue: 9,
);

/// Host yang diizinkan untuk distribusi APK in-app OTA.
const Set<String> kAllowedOtaHosts = {
  'github.com',
  'firebasestorage.googleapis.com',
  'cycleapps-nata.web.app',
  'cycleapps-nata.firebaseapp.com',
};

const String _kAllowedGithubReleasePrefix = '/m3n54/cycleapps/releases/download/';
const String _kAllowedFirebaseStoragePrefix =
    '/v0/b/cycleapps-nata.firebasestorage.app/o/';

final RegExp _kSha256HexPattern = RegExp(r'^[a-fA-F0-9]{64}$');

/// Fungsi abstraksi unduhan OTA agar `CombinedAppUpdaterService` dapat diuji unit.
typedef OtaDownloadStreamFactory = Stream<OtaEvent> Function(
  String url, {
  required String destinationFilename,
  required String sha256checksum,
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

  bool get hasTrustedDownloadUrl => isTrustedOtaUrl(downloadUrl);

  bool get hasValidSha256 => _kSha256HexPattern.hasMatch(sha256.trim());

  bool get isValidForInstall => hasTrustedDownloadUrl && hasValidSha256;

  static bool isTrustedOtaUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return false;
    final lowerRaw = trimmed.toLowerCase();
    if (lowerRaw.contains('..') || lowerRaw.contains('%2e%2e')) {
      return false;
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        (uri.hasPort && uri.port != 443) ||
        uri.pathSegments.contains('..')) {
      return false;
    }
    final host = uri.host.toLowerCase();
    if (!kAllowedOtaHosts.contains(host)) return false;
    final pathLower = uri.path.toLowerCase();
    if (host == 'github.com') {
      return pathLower.startsWith(_kAllowedGithubReleasePrefix) &&
          pathLower.endsWith('.apk');
    }
    if (host == 'firebasestorage.googleapis.com') {
      return pathLower.startsWith(_kAllowedFirebaseStoragePrefix);
    }
    return true;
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

  /// Membaca nomor patch aktif saat ini (null jika belum ada patch / rilis dasar).
  Future<int?> readCurrentPatchNumber();

  /// Membaca nomor patch berikutnya yang sudah terunduh dan menunggu restart.
  Future<int?> readNextPatchNumber();

  /// Mengecek apakah ada versi baru di Firestore atau server Shorebird.
  Future<UpdateStatus> checkForUpdate({bool forceServer = false});

  /// Mengunduh update terbaru secara in-app dengan pelaporan progress.
  Future<void> downloadUpdate({void Function(int progress)? onProgress});
}

Stream<OtaEvent> _defaultOtaDownloader(
  String url, {
  required String destinationFilename,
  required String sha256checksum,
}) {
  return OtaUpdate().execute(
    url,
    destinationFilename: destinationFilename,
    sha256checksum: sha256checksum,
  );
}

class CombinedAppUpdaterService implements AppUpdaterService {
  CombinedAppUpdaterService({
    this.firestore,
    ShorebirdUpdater? updater,
    OtaDownloadStreamFactory? otaDownloader,
    this.currentVersionCode = kAppVersionCode,
    this.platformIsAvailableOverride,
  })  : _updater = updater ?? ShorebirdUpdater(),
        _otaDownloader = otaDownloader ?? _defaultOtaDownloader;

  final FirebaseFirestore? firestore;
  final ShorebirdUpdater _updater;
  final OtaDownloadStreamFactory _otaDownloader;
  final int currentVersionCode;
  final bool? platformIsAvailableOverride;
  AppReleaseInfo? _latestReleaseInfo;

  @override
  AppReleaseInfo? get latestReleaseInfo => _latestReleaseInfo;

  @override
  bool get isAvailable {
    if (platformIsAvailableOverride != null) {
      return platformIsAvailableOverride!;
    }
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
    } catch (_) {}
    return null;
  }

  @override
  Future<int?> readNextPatchNumber() async {
    try {
      if (_updater.isAvailable) {
        final patch = await _updater.readNextPatch();
        return patch?.number;
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<UpdateStatus> checkForUpdate({bool forceServer = false}) async {
    _latestReleaseInfo = null;
    if (!isAvailable) return UpdateStatus.unavailable;

    // 1. Cek Firestore remote version config (In-App Direct APK Downloader)
    try {
      final db = firestore;
      if (db != null) {
        final doc = await db.collection('app_config').doc('version').get(
              forceServer ? const GetOptions(source: Source.server) : null,
            );
        if (doc.exists && doc.data() != null) {
          final release = AppReleaseInfo.fromMap(doc.data()!);
          if (release.versionCode > currentVersionCode &&
              release.isValidForInstall) {
            _latestReleaseInfo = release;
            return UpdateStatus.outdated;
          } else if (release.versionCode > currentVersionCode &&
              release.downloadUrl.isNotEmpty) {
            if (kDebugMode) {
              debugPrint(
                'Mengabaikan rilis OTA tidak valid: URL harus HTTPS pada repositori/host resmi '
                'dan menyertakan checksum SHA-256 64-hex.',
              );
            }
          }
        }
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Firestore update check error: $e');
      if (forceServer && !_updater.isAvailable) {
        rethrow;
      }
    }

    // 2. Cek Shorebird jika engine tersedia
    try {
      if (_updater.isAvailable) {
        return await _updater.checkForUpdate();
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Shorebird update check error: $e');
    }

    return UpdateStatus.upToDate;
  }

  @override
  Future<void> downloadUpdate({void Function(int progress)? onProgress}) async {
    if (!isAvailable) return;

    final release = _latestReleaseInfo;
    if (release != null) {
      if (!release.isValidForInstall) {
        throw StateError(
          'Rilis pembaruan tidak memenuhi syarat keamanan (HTTPS host tepercaya & SHA-256).',
        );
      }

      final completer = Completer<void>();
      StreamSubscription<OtaEvent>? subscription;
      try {
        subscription = _otaDownloader(
          release.downloadUrl,
          destinationFilename: 'siklus-release.apk',
          sha256checksum: release.sha256.trim(),
        ).listen(
          (OtaEvent event) {
            switch (event.status) {
              case OtaStatus.DOWNLOADING:
                final progress = (int.tryParse(event.value ?? '0') ?? 0)
                    .clamp(0, 100);
                onProgress?.call(progress);
              case OtaStatus.INSTALLING:
              case OtaStatus.INSTALLATION_DONE:
                onProgress?.call(100);
                if (!completer.isCompleted) completer.complete();
              default:
                if (!completer.isCompleted) {
                  completer.completeError(
                    Exception(
                      'Gagal mengunduh pembaruan (${event.status}): ${event.value}',
                    ),
                  );
                }
            }
          },
          onError: (Object err, StackTrace st) {
            if (!completer.isCompleted) completer.completeError(err, st);
          },
          onDone: () {
            if (!completer.isCompleted) {
              completer.completeError(
                Exception('Stream unduhan pembaruan berakhir sebelum selesai.'),
              );
            }
          },
          cancelOnError: true,
        );
        await completer.future;
      } catch (e) {
        if (kDebugMode) debugPrint('In-app OTA download error: $e');
        rethrow;
      } finally {
        await subscription?.cancel();
      }
      return;
    }

    // Fallback Shorebird updater — biarkan error diteruskan ke controller
    if (_updater.isAvailable) {
      await _updater.update();
      return;
    }

    throw StateError('Tidak ada paket pembaruan yang tersedia untuk diunduh.');
  }
}
