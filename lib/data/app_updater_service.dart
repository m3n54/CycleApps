import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:ota_update/ota_update.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Fallback versi aplikasi saat build (runtime dibaca otomatis via `package_info_plus`).
const String kAppVersion = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: '1.1.1',
);
const int kAppVersionCode = int.fromEnvironment(
  'APP_VERSION_CODE',
  defaultValue: 9,
);

/// Status hasil pemeriksaan pembaruan aplikasi.
enum UpdateStatus {
  upToDate,
  outdated,
  restartRequired,
  unavailable,
}

/// Host yang diizinkan untuk distribusi APK in-app OTA.
const Set<String> kAllowedOtaHosts = {
  'github.com',
  'firebasestorage.googleapis.com',
  'cycleapps-nata.web.app',
  'cycleapps-nata.firebaseapp.com',
};

/// Regex ketat untuk mencegah traversal (`..`, `.%2e%2f`, `%252e`) dan path liar.
final RegExp _kAllowedGithubReleasePathPattern = RegExp(
  r'^/m3n54/cycleapps/releases/download/[a-z0-9._-]+/[a-z0-9._-]+\.apk$',
);
final RegExp _kAllowedFirebaseStoragePathPattern = RegExp(
  r'^/v0/b/cycleapps-nata\.firebasestorage\.app/o/releases%2f[a-z0-9._-]+\.apk$',
);
final RegExp _kAllowedHostingPathPattern = RegExp(
  r'^/releases/[a-z0-9._-]+\.apk$',
);

final RegExp _kSha256HexPattern = RegExp(r'^[a-fA-F0-9]{64}$');

const MethodChannel _kSecurityChannel =
    MethodChannel('com.menza.siklus/security');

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
    // Tolak segala indikasi traversal baik mentah maupun percent-encoded parsial/ganda.
    if (lowerRaw.contains('..') ||
        lowerRaw.contains('%2e') ||
        lowerRaw.contains('%25') ||
        lowerRaw.contains('\\')) {
      return false;
    }

    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        (uri.hasPort && uri.port != 443) ||
        uri.hasFragment) {
      return false;
    }

    final host = uri.host.toLowerCase();
    if (!kAllowedOtaHosts.contains(host)) return false;

    // Gunakan raw path (bukan uri.path yang men-decode) agar `%2f` / `.%2e%2f`
    // tidak pernah lolos pada GitHub atau Hosting.
    final rawPath = _extractRawPath(trimmed).toLowerCase();
    if (host == 'github.com') {
      if (uri.hasQuery || rawPath.contains('%')) return false;
      return _kAllowedGithubReleasePathPattern.hasMatch(rawPath);
    }
    if (host == 'firebasestorage.googleapis.com') {
      // Hanya izinkan query `alt=media` dan opsional `token` dari Firebase Storage.
      final allowedQueryKeys = const {'alt', 'token'};
      if (uri.queryParameters.keys.any((k) => !allowedQueryKeys.contains(k))) {
        return false;
      }
      return _kAllowedFirebaseStoragePathPattern.hasMatch(rawPath);
    }
    // Hosting resmi (`cycleapps-nata.web.app` / `cycleapps-nata.firebaseapp.com`)
    if (uri.hasQuery || rawPath.contains('%')) return false;
    return _kAllowedHostingPathPattern.hasMatch(rawPath);
  }

  static String _extractRawPath(String url) {
    final schemeEnd = url.indexOf('://');
    if (schemeEnd < 0) return '';
    final pathStart = url.indexOf('/', schemeEnd + 3);
    if (pathStart < 0) return '';
    var pathEnd = url.length;
    final queryIdx = url.indexOf('?', pathStart);
    if (queryIdx >= 0 && queryIdx < pathEnd) pathEnd = queryIdx;
    final fragIdx = url.indexOf('#', pathStart);
    if (fragIdx >= 0 && fragIdx < pathEnd) pathEnd = fragIdx;
    return url.substring(pathStart, pathEnd);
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

/// Abstraksi layanan OTA Update (In-App Direct APK via Firestore & GitHub Releases).
abstract class AppUpdaterService {
  /// Apakah engine OTA aktif pada build saat ini.
  bool get isAvailable;

  /// Informasi rilis terbaru yang ditemukan saat pengecekan (null jika belum ada / up to date).
  AppReleaseInfo? get latestReleaseInfo;

  /// Versi aplikasi saat ini (fallback ke [kAppVersion]).
  Future<String> readCurrentVersion() async => kAppVersion;

  /// Membaca nomor patch aktif saat ini (null jika tidak memakai patch engine).
  Future<int?> readCurrentPatchNumber();

  /// Membaca nomor patch berikutnya yang sudah terunduh dan menunggu restart.
  Future<int?> readNextPatchNumber();

  /// Mengecek apakah ada versi baru di Firestore.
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

/// Bersihkan file APK sementara yang gagal/tersisa di internal `files/ota_update/`.
Future<void> cleanupStaleOtaApks() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await _kSecurityChannel.invokeMethod<void>('cleanupOtaApks');
  } catch (_) {
    // Best-effort: abaikan di unit test atau platform tanpa channel native.
  }
}

class CombinedAppUpdaterService implements AppUpdaterService {
  CombinedAppUpdaterService({
    this.firestore,
    OtaDownloadStreamFactory? otaDownloader,
    int? currentVersionCode,
    this.platformIsAvailableOverride,
  })  : _explicitVersionCode = currentVersionCode,
        _otaDownloader = otaDownloader ?? _defaultOtaDownloader;

  final FirebaseFirestore? firestore;
  final OtaDownloadStreamFactory _otaDownloader;
  final int? _explicitVersionCode;
  final bool? platformIsAvailableOverride;
  AppReleaseInfo? _latestReleaseInfo;
  String? _cachedVersionName;
  int? _cachedVersionCode;

  Future<void> _ensurePackageInfoLoaded() async {
    if (_cachedVersionCode != null && _cachedVersionName != null) return;
    if (_explicitVersionCode != null) {
      _cachedVersionCode = _explicitVersionCode;
      _cachedVersionName = kAppVersion;
      return;
    }
    try {
      final info = await PackageInfo.fromPlatform();
      final parsedCode = int.tryParse(info.buildNumber.trim());
      _cachedVersionCode =
          (parsedCode != null && parsedCode > 0) ? parsedCode : kAppVersionCode;
      _cachedVersionName =
          info.version.trim().isNotEmpty ? info.version.trim() : kAppVersion;
    } catch (_) {
      _cachedVersionCode = kAppVersionCode;
      _cachedVersionName = kAppVersion;
    }
  }

  @override
  AppReleaseInfo? get latestReleaseInfo => _latestReleaseInfo;

  @override
  bool get isAvailable {
    if (platformIsAvailableOverride != null) {
      return platformIsAvailableOverride!;
    }
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android;
  }

  @override
  Future<String> readCurrentVersion() async {
    await _ensurePackageInfoLoaded();
    return _cachedVersionName ?? kAppVersion;
  }

  @override
  Future<int?> readCurrentPatchNumber() async => null;

  @override
  Future<int?> readNextPatchNumber() async => null;

  @override
  Future<UpdateStatus> checkForUpdate({bool forceServer = false}) async {
    _latestReleaseInfo = null;
    if (!isAvailable) return UpdateStatus.unavailable;

    await _ensurePackageInfoLoaded();
    final effectiveVersionCode = _cachedVersionCode ?? kAppVersionCode;

    try {
      final db = firestore;
      if (db != null) {
        final doc = await db.collection('app_config').doc('version').get(
              forceServer ? const GetOptions(source: Source.server) : null,
            );
        if (doc.exists && doc.data() != null) {
          final release = AppReleaseInfo.fromMap(doc.data()!);
          if (release.versionCode > effectiveVersionCode &&
              release.isValidForInstall) {
            _latestReleaseInfo = release;
            return UpdateStatus.outdated;
          } else if (release.versionCode > effectiveVersionCode &&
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
      if (forceServer) {
        rethrow;
      }
    }

    return UpdateStatus.upToDate;
  }

  @override
  Future<void> downloadUpdate({void Function(int progress)? onProgress}) async {
    if (!isAvailable) return;

    final release = _latestReleaseInfo;
    if (release == null) {
      throw StateError('Tidak ada paket pembaruan yang tersedia untuk diunduh.');
    }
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
      unawaited(cleanupStaleOtaApks());
      rethrow;
    } finally {
      await subscription?.cancel();
    }
  }
}
