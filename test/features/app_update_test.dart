import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ota_update/ota_update.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart'
    show Patch, ShorebirdUpdater, UpdateException, UpdateFailureReason, UpdateStatus, UpdateTrack;
import 'package:siklus/data/app_updater_service.dart';
import 'package:siklus/domain/cycle_profile.dart';
import 'package:siklus/domain/day_entry.dart';
import 'package:siklus/features/home/home_screen.dart';
import 'package:siklus/features/home/widgets/update_banner_card.dart';
import 'package:siklus/features/settings/settings_screen.dart';
import 'package:siklus/state/providers.dart';
import 'package:siklus/state/update_controller.dart';
import 'package:siklus/theme/cycle_theme.dart';

const String _validSha256 =
    '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
const String _trustedApkUrl =
    'https://github.com/menza/siklus/releases/download/v1.0.4/siklus.apk';

class FakeAppUpdaterService implements AppUpdaterService {
  FakeAppUpdaterService({
    this.available = true,
    this.currentPatch = 1,
    this.nextPatch,
    this.releaseInfo,
    this.status = AppUpdateCheckResult.upToDate,
    AppUpdateSource? source,
    this.downloadError,
    this.onDownloadCompleter,
  }) : _source = source ??
            (releaseInfo != null ? AppUpdateSource.apk : AppUpdateSource.none);

  bool available;
  int? currentPatch;
  int? nextPatch;
  AppReleaseInfo? releaseInfo;
  AppUpdateCheckResult status;
  AppUpdateSource _source;
  Object? downloadError;
  Completer<void>? onDownloadCompleter;
  int checkCalls = 0;
  int downloadCalls = 0;

  @override
  bool get isAvailable => available;

  @override
  AppReleaseInfo? get latestReleaseInfo => releaseInfo;

  @override
  AppUpdateSource get lastUpdateSource => _source;

  @override
  Future<int?> readCurrentPatchNumber() async => currentPatch;

  @override
  Future<int?> readNextPatchNumber() async => nextPatch;

  @override
  Future<AppUpdateCheckResult> checkForUpdate() async {
    checkCalls++;
    return status;
  }

  @override
  Future<void> downloadUpdate({void Function(int progress)? onProgress}) async {
    downloadCalls++;
    if (downloadError != null) {
      throw downloadError!;
    }
    onProgress?.call(50);
    if (onDownloadCompleter != null) {
      await onDownloadCompleter!.future;
    }
    onProgress?.call(100);
    if (releaseInfo != null) {
      _source = AppUpdateSource.apk;
    } else {
      _source = AppUpdateSource.shorebird;
      nextPatch = (currentPatch ?? 0) + 1;
      status = AppUpdateCheckResult.restartRequired;
    }
  }
}

class _FakeShorebirdUpdater implements ShorebirdUpdater {
  _FakeShorebirdUpdater({
    this.available = false,
    this.currentPatch,
    this.nextPatch,
    this.checkStatus = UpdateStatus.upToDate,
    this.updateError,
  });

  bool available;
  Patch? currentPatch;
  Patch? nextPatch;
  UpdateStatus checkStatus;
  Object? updateError;
  int updateCalls = 0;

  @override
  bool get isAvailable => available;

  @override
  Future<Patch?> readCurrentPatch() async => currentPatch;

  @override
  Future<Patch?> readNextPatch() async => nextPatch;

  @override
  Future<UpdateStatus> checkForUpdate({UpdateTrack? track}) async => checkStatus;

  @override
  Future<void> update({UpdateTrack? track}) async {
    updateCalls++;
    if (updateError != null) {
      throw updateError!;
    }
  }
}

void main() {
  group('AppReleaseInfo validation & parsing', () {
    test('fromMap trims URL/SHA-256 and provides safe defaults', () {
      final parsed = AppReleaseInfo.fromMap({
        'versionCode': 5,
        'versionName': '1.0.4',
        'releaseNotes': 'Perbaikan keamanan OTA.',
        'downloadUrl': '  $_trustedApkUrl  ',
        'sha256': '  ${_validSha256.toUpperCase()}  ',
        'forceUpdate': true,
      });

      expect(parsed.versionCode, 5);
      expect(parsed.versionName, '1.0.4');
      expect(parsed.releaseNotes, 'Perbaikan keamanan OTA.');
      expect(parsed.downloadUrl, _trustedApkUrl);
      expect(parsed.sha256, _validSha256.toUpperCase());
      expect(parsed.forceUpdate, isTrue);

      final fallback = AppReleaseInfo.fromMap(const {});
      expect(fallback.versionCode, 1);
      expect(fallback.versionName, '1.0.0');
      expect(fallback.downloadUrl, isEmpty);
      expect(fallback.sha256, isEmpty);
      expect(fallback.forceUpdate, isFalse);
    });

    test('isTrustedDownloadUrl enforces HTTPS and allowlisted hosts', () {
      expect(
        AppReleaseInfo.isTrustedDownloadUrl(_trustedApkUrl),
        isTrue,
      );
      expect(
        AppReleaseInfo.isTrustedDownloadUrl(
          'https://objects.githubusercontent.com/github-production-release-asset/app.apk',
        ),
        isTrue,
      );
      expect(
        AppReleaseInfo.isTrustedDownloadUrl(
          'https://release-assets.githubusercontent.com/app.apk',
        ),
        isTrue,
      );
      expect(
        AppReleaseInfo.isTrustedDownloadUrl(
          'https://firebasestorage.googleapis.com/v0/b/cycleapps-nata/o/app.apk',
        ),
        isTrue,
      );
      expect(
        AppReleaseInfo.isTrustedDownloadUrl('https://GITHUB.COM/a/b.apk'),
        isTrue,
      );

      expect(
        AppReleaseInfo.isTrustedDownloadUrl('http://github.com/a/b.apk'),
        isFalse,
      );
      expect(
        AppReleaseInfo.isTrustedDownloadUrl('https://evil.com/app.apk'),
        isFalse,
      );
      expect(
        AppReleaseInfo.isTrustedDownloadUrl('https://github.com.evil.com/app.apk'),
        isFalse,
      );
      expect(
        AppReleaseInfo.isTrustedDownloadUrl('https://github.com@evil.com/app.apk'),
        isFalse,
      );
      expect(
        AppReleaseInfo.isTrustedDownloadUrl('https://github.com:8443/app.apk'),
        isFalse,
      );
      expect(AppReleaseInfo.isTrustedDownloadUrl(''), isFalse);
      expect(AppReleaseInfo.isTrustedDownloadUrl('not a url'), isFalse);
    });

    test('isValidSha256 requires exactly 64 hex characters', () {
      expect(AppReleaseInfo.isValidSha256(_validSha256), isTrue);
      expect(AppReleaseInfo.isValidSha256('  ${_validSha256.toUpperCase()} '), isTrue);
      expect(AppReleaseInfo.isValidSha256(''), isFalse);
      expect(AppReleaseInfo.isValidSha256('abc123'), isFalse);
      expect(AppReleaseInfo.isValidSha256('${_validSha256}0'), isFalse);
      expect(
        AppReleaseInfo.isValidSha256(_validSha256.replaceFirst('a', 'g')),
        isFalse,
      );
    });
  });

  group('CombinedAppUpdaterService', () {
    test('rejects Firestore update with untrusted URL or invalid/missing sha256', () async {
      final db = FakeFirebaseFirestore();
      final service = CombinedAppUpdaterService(
        firestore: db,
        updater: _FakeShorebirdUpdater(available: false),
      );

      // Missing sha256
      await db.doc('app_config/version').set({
        'versionCode': kAppVersionCode + 1,
        'versionName': '1.0.4',
        'downloadUrl': _trustedApkUrl,
      });
      expect(await service.checkForUpdate(), AppUpdateCheckResult.upToDate);
      expect(service.latestReleaseInfo, isNull);
      expect(service.lastUpdateSource, AppUpdateSource.none);

      // Invalid sha256
      await db.doc('app_config/version').set({
        'versionCode': kAppVersionCode + 1,
        'versionName': '1.0.4',
        'downloadUrl': _trustedApkUrl,
        'sha256': 'deadbeef',
      });
      expect(await service.checkForUpdate(), AppUpdateCheckResult.upToDate);
      expect(service.latestReleaseInfo, isNull);

      // Untrusted HTTP URL even with valid sha256
      await db.doc('app_config/version').set({
        'versionCode': kAppVersionCode + 1,
        'versionName': '1.0.4',
        'downloadUrl': 'http://github.com/menza/siklus/releases/download/v1.0.4/siklus.apk',
        'sha256': _validSha256,
      });
      expect(await service.checkForUpdate(), AppUpdateCheckResult.upToDate);
      expect(service.latestReleaseInfo, isNull);

      // Non-allowlisted HTTPS host
      await db.doc('app_config/version').set({
        'versionCode': kAppVersionCode + 1,
        'versionName': '1.0.4',
        'downloadUrl': 'https://example.com/siklus.apk',
        'sha256': _validSha256,
      });
      expect(await service.checkForUpdate(), AppUpdateCheckResult.upToDate);
      expect(service.latestReleaseInfo, isNull);
    });

    test('accepts valid Firestore APK config, passes sha256checksum, and cancels stream on completion', () async {
      final db = FakeFirebaseFirestore();
      await db.doc('app_config/version').set({
        'versionCode': kAppVersionCode + 1,
        'versionName': '1.0.4',
        'releaseNotes': 'Pembaruan aman.',
        'downloadUrl': _trustedApkUrl,
        'sha256': _validSha256.toUpperCase(),
      });

      String? capturedUrl;
      String? capturedFilename;
      String? capturedChecksum;
      var streamCancelled = false;
      final controller = StreamController<OtaEvent>(
        onCancel: () {
          streamCancelled = true;
        },
      );

      final service = CombinedAppUpdaterService(
        firestore: db,
        updater: _FakeShorebirdUpdater(available: false),
        otaExecute: (url, {destinationFilename, sha256checksum}) {
          capturedUrl = url;
          capturedFilename = destinationFilename;
          capturedChecksum = sha256checksum;
          return controller.stream;
        },
      );

      final check = await service.checkForUpdate();
      expect(check, AppUpdateCheckResult.outdated);
      expect(service.lastUpdateSource, AppUpdateSource.apk);
      expect(service.latestReleaseInfo?.versionName, '1.0.4');

      final progressEvents = <int>[];
      final future = service.downloadUpdate(onProgress: progressEvents.add);

      controller.add(OtaEvent(OtaStatus.DOWNLOADING, '42'));
      controller.add(OtaEvent(OtaStatus.INSTALLING, ''));
      await future;

      expect(capturedUrl, _trustedApkUrl);
      expect(capturedFilename, 'siklus-release.apk');
      expect(capturedChecksum, _validSha256);
      expect(progressEvents, [42, 100]);
      expect(streamCancelled, isTrue);

      // Subsequent check with outdated doc removed resets latestReleaseInfo
      await db.doc('app_config/version').set({
        'versionCode': kAppVersionCode,
        'versionName': kAppVersion,
        'downloadUrl': _trustedApkUrl,
        'sha256': _validSha256,
      });
      expect(await service.checkForUpdate(), AppUpdateCheckResult.upToDate);
      expect(service.latestReleaseInfo, isNull);
      expect(service.lastUpdateSource, AppUpdateSource.none);
    });

    test('fails downloadUpdate and cancels subscription on CHECKSUM_ERROR or premature stream close', () async {
      final db = FakeFirebaseFirestore();
      await db.doc('app_config/version').set({
        'versionCode': kAppVersionCode + 1,
        'versionName': '1.0.4',
        'downloadUrl': _trustedApkUrl,
        'sha256': _validSha256,
      });

      var cancelCount = 0;
      late StreamController<OtaEvent> currentController;

      final service = CombinedAppUpdaterService(
        firestore: db,
        updater: _FakeShorebirdUpdater(available: false),
        otaExecute: (url, {destinationFilename, sha256checksum}) {
          currentController = StreamController<OtaEvent>(
            onCancel: () {
              cancelCount++;
            },
          );
          return currentController.stream;
        },
      );

      expect(await service.checkForUpdate(), AppUpdateCheckResult.outdated);

      // Case 1: CHECKSUM_ERROR
      final checksumFuture = service.downloadUpdate();
      currentController.add(OtaEvent(OtaStatus.CHECKSUM_ERROR, 'mismatch'));
      await expectLater(checksumFuture, throwsException);
      expect(cancelCount, 1);

      // Case 2: Stream closes without INSTALLING
      final prematureFuture = service.downloadUpdate();
      await currentController.close();
      await expectLater(prematureFuture, throwsStateError);
      expect(cancelCount, 2);
    });

    test('propagates Shorebird UpdateException instead of swallowing it', () async {
      final shorebird = _FakeShorebirdUpdater(
        available: true,
        checkStatus: UpdateStatus.outdated,
        updateError: const UpdateException(
          reason: UpdateFailureReason.downloadFailed,
          message: 'Network failed',
        ),
      );

      final service = CombinedAppUpdaterService(
        firestore: null,
        updater: shorebird,
      );

      expect(await service.checkForUpdate(), AppUpdateCheckResult.outdated);
      expect(service.lastUpdateSource, AppUpdateSource.shorebird);
      await expectLater(
        service.downloadUpdate(),
        throwsA(isA<UpdateException>()),
      );
      expect(shorebird.updateCalls, 1);
    });

    test('maps Shorebird patch numbers and restartRequired/unavailable statuses', () async {
      final shorebird = _FakeShorebirdUpdater(
        available: true,
        currentPatch: const Patch(number: 2),
        nextPatch: const Patch(number: 3),
        checkStatus: UpdateStatus.restartRequired,
      );
      final service = CombinedAppUpdaterService(
        firestore: null,
        updater: shorebird,
      );

      expect(await service.readCurrentPatchNumber(), 2);
      expect(await service.readNextPatchNumber(), 3);
      expect(await service.checkForUpdate(), AppUpdateCheckResult.restartRequired);
      expect(service.lastUpdateSource, AppUpdateSource.shorebird);

      shorebird.checkStatus = UpdateStatus.unavailable;
      expect(await service.checkForUpdate(), AppUpdateCheckResult.unavailable);
      expect(service.lastUpdateSource, AppUpdateSource.none);
    });
  });

  group('AppUpdateController state transitions', () {
    test('APK update transitions to installerLaunched; Shorebird transitions to restartRequired; errors transition to error', () async {
      // APK source -> installerLaunched
      final apkUpdater = FakeAppUpdaterService(
        available: true,
        currentPatch: 1,
        releaseInfo: const AppReleaseInfo(
          versionCode: 5,
          versionName: '1.0.4',
          releaseNotes: 'Rilis APK baru.',
          downloadUrl: _trustedApkUrl,
          sha256: _validSha256,
        ),
        status: AppUpdateCheckResult.outdated,
        source: AppUpdateSource.apk,
      );
      final apkController = AppUpdateController(apkUpdater);
      await apkController.checkForUpdates();
      expect(apkController.state.phase, AppUpdatePhase.updateAvailable);

      await apkController.downloadAndApplyPatch();
      expect(apkController.state.phase, AppUpdatePhase.installerLaunched);
      expect(apkController.state.updateSource, AppUpdateSource.apk);
      expect(apkController.state.shouldShowBanner, isTrue);
      apkController.dispose();

      // Shorebird source -> restartRequired
      final shorebirdUpdater = FakeAppUpdaterService(
        available: true,
        currentPatch: 1,
        releaseInfo: null,
        status: AppUpdateCheckResult.outdated,
        source: AppUpdateSource.shorebird,
      );
      final shorebirdController = AppUpdateController(shorebirdUpdater);
      await shorebirdController.checkForUpdates();
      expect(shorebirdController.state.phase, AppUpdatePhase.updateAvailable);

      await shorebirdController.downloadAndApplyPatch();
      expect(shorebirdController.state.phase, AppUpdatePhase.restartRequired);
      expect(shorebirdController.state.updateSource, AppUpdateSource.shorebird);
      expect(shorebirdController.state.shouldShowBanner, isTrue);
      shorebirdController.dispose();

      // Download failure -> error
      final failingUpdater = FakeAppUpdaterService(
        available: true,
        status: AppUpdateCheckResult.outdated,
        source: AppUpdateSource.shorebird,
        downloadError: const UpdateException(
          reason: UpdateFailureReason.downloadFailed,
          message: 'Download error',
        ),
      );
      final failingController = AppUpdateController(failingUpdater);
      await failingController.checkForUpdates();
      await failingController.downloadAndApplyPatch();
      expect(failingController.state.phase, AppUpdatePhase.error);
      expect(failingController.state.shouldShowBanner, isFalse);
      failingController.dispose();
    });
  });

  group('Widget tests for UpdateBannerCard, HomeScreen, and SettingsScreen', () {
    testWidgets(
      'HomeScreen menampilkan UpdateBannerCard saat ada update APK, transisi ke installerLaunched, dan Tutup tidak mengunduh ulang',
      (tester) async {
        final fakeUpdater = FakeAppUpdaterService(
          available: true,
          currentPatch: 2,
          releaseInfo: const AppReleaseInfo(
            versionCode: 5,
            versionName: '1.0.4',
            releaseNotes: 'Fitur baru dan perbaikan stabilitas.',
            downloadUrl: _trustedApkUrl,
            sha256: _validSha256,
          ),
          status: AppUpdateCheckResult.outdated,
          source: AppUpdateSource.apk,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appUpdaterServiceProvider.overrideWithValue(fakeUpdater),
              todayProvider.overrideWithValue(DateTime(2026, 4, 10)),
              activeProfileIdProvider.overrideWith((ref) => Stream.value('p1')),
              activeProfileProvider.overrideWith(
                (ref) => Stream.value(
                  const CycleProfile(
                    id: 'p1',
                    name: 'Nata',
                    ownerUid: 'u1',
                    memberUids: ['u1'],
                  ),
                ),
              ),
              dayEntriesProvider.overrideWith(
                (ref) => Stream.value(const <DayEntry>[]),
              ),
            ],
            child: MaterialApp(
              theme: CycleTheme.lightTheme,
              home: const HomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(UpdateBannerCard), findsOneWidget);
        expect(
          find.textContaining('Pembaruan Siklus v1.0.4 Tersedia'),
          findsWidgets,
        );
        expect(find.text('Perbarui Sekarang'), findsWidgets);

        await tester.tap(find.text('Perbarui Sekarang').last);
        await tester.pumpAndSettle();

        expect(fakeUpdater.downloadCalls, 1);
        expect(find.textContaining('Pembaruan Siap Dipasang!'), findsOneWidget);
        expect(
          find.textContaining('Jendela pemasangan APK telah dibuka'),
          findsOneWidget,
        );
        expect(find.text('Pasang Sekarang'), findsNothing);
        expect(find.text('Tutup'), findsOneWidget);

        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();

        expect(fakeUpdater.downloadCalls, 1);
        expect(find.textContaining('Pembaruan Siap Dipasang!'), findsNothing);
      },
    );

    testWidgets(
      'HomeScreen menampilkan progress unduhan APK di UpdateBannerCard lalu transisi ke installerLaunched',
      (tester) async {
        final downloadCompleter = Completer<void>();
        final fakeUpdater = FakeAppUpdaterService(
          available: true,
          currentPatch: 2,
          releaseInfo: const AppReleaseInfo(
            versionCode: 5,
            versionName: '1.0.4',
            releaseNotes: 'Fitur baru dan perbaikan stabilitas.',
            downloadUrl: _trustedApkUrl,
            sha256: _validSha256,
          ),
          status: AppUpdateCheckResult.outdated,
          source: AppUpdateSource.apk,
          onDownloadCompleter: downloadCompleter,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appUpdaterServiceProvider.overrideWithValue(fakeUpdater),
              todayProvider.overrideWithValue(DateTime(2026, 4, 10)),
              activeProfileIdProvider.overrideWith((ref) => Stream.value('p1')),
              activeProfileProvider.overrideWith(
                (ref) => Stream.value(
                  const CycleProfile(
                    id: 'p1',
                    name: 'Nata',
                    ownerUid: 'u1',
                    memberUids: ['u1'],
                  ),
                ),
              ),
              dayEntriesProvider.overrideWith(
                (ref) => Stream.value(const <DayEntry>[]),
              ),
            ],
            child: MaterialApp(
              theme: CycleTheme.lightTheme,
              home: const HomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Perbarui Sekarang').last);
        await tester.pump();

        expect(find.text('⏳ Mengunduh Pembaruan...'), findsOneWidget);
        expect(find.text('50%'), findsOneWidget);
        expect(
          find.textContaining('Sedang mengunduh APK (50%)'),
          findsOneWidget,
        );

        downloadCompleter.complete();
        await tester.pumpAndSettle();

        expect(find.textContaining('Pembaruan Siap Dipasang!'), findsOneWidget);
      },
    );

    testWidgets(
      'UpdateBannerCard menampilkan copy restartRequired untuk Shorebird dan tidak memicu unduhan ulang',
      (tester) async {
        var downloadCalls = 0;
        var dismissCalls = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: CycleTheme.lightTheme,
            home: Scaffold(
              body: UpdateBannerCard(
                updateState: const AppUpdateState(
                  phase: AppUpdatePhase.restartRequired,
                  updateSource: AppUpdateSource.shorebird,
                ),
                onDownload: () => downloadCalls++,
                onDismiss: () => dismissCalls++,
              ),
            ),
          ),
        );

        expect(find.textContaining('Pembaruan Siap Dipasang!'), findsOneWidget);
        expect(
          find.textContaining('Tutup dan buka kembali aplikasi Siklus'),
          findsOneWidget,
        );
        expect(find.text('Pasang Sekarang'), findsNothing);

        await tester.tap(find.text('Tutup'));
        expect(downloadCalls, 0);
        expect(dismissCalls, 1);
      },
    );

    testWidgets(
      'SettingsScreen menampilkan nomor patch Shorebird, memeriksa update saat diketuk, dan menangani installerLaunched tanpa mengunduh ulang',
      (tester) async {
        final fakeUpdater = FakeAppUpdaterService(
          available: true,
          currentPatch: 3,
          status: AppUpdateCheckResult.upToDate,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appUpdaterServiceProvider.overrideWithValue(fakeUpdater),
              activeProfileIdProvider.overrideWith((ref) => Stream.value('p1')),
              activeProfileProvider.overrideWith(
                (ref) => Stream.value(
                  const CycleProfile(
                    id: 'p1',
                    name: 'Nata',
                    ownerUid: 'u1',
                    memberUids: ['u1', 'u2'],
                  ),
                ),
              ),
            ],
            child: MaterialApp(
              theme: CycleTheme.lightTheme,
              home: const SettingsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Versi Aplikasi Siklus'), findsOneWidget);
        expect(
          find.text('Versi 1.0.3 • Patch #3 (Auto-Update Aktif)'),
          findsOneWidget,
        );
        expect(find.text('Cek Pembaruan Aplikasi'), findsOneWidget);

        await tester.ensureVisible(find.text('Cek Pembaruan Aplikasi'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cek Pembaruan Aplikasi'));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Aplikasi Siklus sudah menggunakan versi terbaru (v1.0.3).'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'SettingsScreen menampilkan status Pemasangan APK Dibuka saat installerLaunched dan mengetuknya tidak memicu downloadUpdate',
      (tester) async {
        final fakeUpdater = FakeAppUpdaterService(
          available: true,
          currentPatch: 3,
          releaseInfo: const AppReleaseInfo(
            versionCode: 5,
            versionName: '1.0.4',
            releaseNotes: 'Rilis APK baru.',
            downloadUrl: _trustedApkUrl,
            sha256: _validSha256,
          ),
          status: AppUpdateCheckResult.outdated,
          source: AppUpdateSource.apk,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appUpdaterServiceProvider.overrideWithValue(fakeUpdater),
              activeProfileIdProvider.overrideWith((ref) => Stream.value('p1')),
              activeProfileProvider.overrideWith(
                (ref) => Stream.value(
                  const CycleProfile(
                    id: 'p1',
                    name: 'Nata',
                    ownerUid: 'u1',
                    memberUids: ['u1'],
                  ),
                ),
              ),
            ],
            child: MaterialApp(
              theme: CycleTheme.lightTheme,
              home: const SettingsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Unduh Pembaruan Sekarang'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Unduh Pembaruan Sekarang'));
        await tester.pumpAndSettle();

        expect(fakeUpdater.downloadCalls, 1);
        expect(find.text('Pemasangan APK Dibuka'), findsOneWidget);

        // Tap again after installerLaunched -> re-checks instead of re-downloading
        fakeUpdater.status = AppUpdateCheckResult.upToDate;
        fakeUpdater.releaseInfo = null;
        await tester.tap(find.text('Pemasangan APK Dibuka'));
        await tester.pumpAndSettle();

        expect(fakeUpdater.downloadCalls, 1);
        expect(fakeUpdater.checkCalls, greaterThanOrEqualTo(2));
      },
    );
  });
}
