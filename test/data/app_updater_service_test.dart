import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ota_update/ota_update.dart';
import 'package:siklus/data/app_updater_service.dart';
import 'package:siklus/state/update_controller.dart';

const _validSha256 =
    '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

void main() {
  group('AppReleaseInfo security validation', () {
    test('accepts HTTPS repo-pinned GitHub releases with valid 64-hex SHA-256', () {
      const release = AppReleaseInfo(
        versionCode: 6,
        versionName: '1.0.5',
        releaseNotes: 'Fix',
        downloadUrl: 'https://github.com/m3n54/CycleApps/releases/download/v1.0.5/app-release.apk',
        sha256: _validSha256,
      );
      expect(release.isValidForInstall, isTrue);
    });

    test('rejects HTTP URLs, untrusted hosts, third-party GitHub repos, and missing/invalid SHA-256', () {
      const httpRelease = AppReleaseInfo(
        versionCode: 6,
        versionName: '1.0.5',
        releaseNotes: 'Fix',
        downloadUrl: 'http://github.com/m3n54/CycleApps/releases/download/v1.0.5/app.apk',
        sha256: _validSha256,
      );
      const untrustedHost = AppReleaseInfo(
        versionCode: 6,
        versionName: '1.0.5',
        releaseNotes: 'Fix',
        downloadUrl: 'https://evil.example.com/app.apk',
        sha256: _validSha256,
      );
      const thirdPartyGithubRepo = AppReleaseInfo(
        versionCode: 6,
        versionName: '1.0.5',
        releaseNotes: 'Fix',
        downloadUrl: 'https://github.com/attacker/fake-app/releases/download/v1.0.5/app.apk',
        sha256: _validSha256,
      );
      const missingSha = AppReleaseInfo(
        versionCode: 6,
        versionName: '1.0.5',
        releaseNotes: 'Fix',
        downloadUrl: 'https://github.com/m3n54/CycleApps/releases/download/v1.0.5/app.apk',
        sha256: '',
      );
      expect(httpRelease.isValidForInstall, isFalse);
      expect(untrustedHost.isValidForInstall, isFalse);
      expect(thirdPartyGithubRepo.isValidForInstall, isFalse);
      expect(missingSha.isValidForInstall, isFalse);
    });

    test('rejects encoded traversal bypasses, extra path segments, queries, and non-APK paths', () {
      const blockedUrls = [
        'https://github.com/m3n54/CycleApps/releases/download/.%2e%2f.%2e%2f.%2e%2fattacker/evil/releases/download/v1/app.apk',
        'https://github.com/m3n54/CycleApps/releases/download/%252e%252e/app.apk',
        'https://github.com/m3n54/CycleApps/releases/download/v1.0.5/app.apk?redirect=evil',
        'https://github.com/m3n54/CycleApps/releases/download/v1.0.5/nested/app.apk',
        'https://cycleapps-nata.web.app/index.html',
        'https://firebasestorage.googleapis.com/v0/b/cycleapps-nata.firebasestorage.app/o/not-an-apk.txt?alt=media',
      ];
      for (final url in blockedUrls) {
        final release = AppReleaseInfo(
          versionCode: 10,
          versionName: '1.2.0',
          releaseNotes: 'Fix',
          downloadUrl: url,
          sha256: _validSha256,
        );
        expect(release.isValidForInstall, isFalse, reason: 'Expected rejection for $url');
      }

      const validHosting = AppReleaseInfo(
        versionCode: 10,
        versionName: '1.2.0',
        releaseNotes: 'Fix',
        downloadUrl: 'https://cycleapps-nata.web.app/releases/siklus-v1.2.0.apk',
        sha256: _validSha256,
      );
      const validStorage = AppReleaseInfo(
        versionCode: 10,
        versionName: '1.2.0',
        releaseNotes: 'Fix',
        downloadUrl:
            'https://firebasestorage.googleapis.com/v0/b/cycleapps-nata.firebasestorage.app/o/releases%2Fsiklus-v1.2.0.apk?alt=media',
        sha256: _validSha256,
      );
      expect(validHosting.isValidForInstall, isTrue);
      expect(validStorage.isValidForInstall, isTrue);
    });
  });

  group('CombinedAppUpdaterService', () {
    test('ignores untrusted Firestore releases and resets stale releaseInfo on next check', () async {
      final db = FakeFirebaseFirestore();
      await db.doc('app_config/version').set({
        'versionCode': 10,
        'versionName': '2.0.0',
        'releaseNotes': 'Trusted',
        'downloadUrl': 'https://github.com/m3n54/CycleApps/releases/download/v2.0.0/app.apk',
        'sha256': _validSha256,
        'forceUpdate': true,
      });

      final service = CombinedAppUpdaterService(
        firestore: db,
        currentVersionCode: 4,
        platformIsAvailableOverride: true,
      );

      expect(await service.checkForUpdate(), UpdateStatus.outdated);
      expect(service.latestReleaseInfo?.versionCode, 10);
      expect(service.latestReleaseInfo?.forceUpdate, isTrue);

      // Subsequent check with untrusted HTTP URL clears stale latestReleaseInfo
      await db.doc('app_config/version').set({
        'versionCode': 11,
        'versionName': '2.1.0',
        'releaseNotes': 'Untrusted',
        'downloadUrl': 'http://evil.example.com/app.apk',
        'sha256': _validSha256,
      });

      expect(await service.checkForUpdate(), UpdateStatus.upToDate);
      expect(service.latestReleaseInfo, isNull);
    });

    test('downloadUpdate passes sha256, reports progress, and cancels subscription', () async {
      final db = FakeFirebaseFirestore();
      await db.doc('app_config/version').set({
        'versionCode': 10,
        'versionName': '2.0.0',
        'releaseNotes': 'Trusted',
        'downloadUrl': 'https://github.com/m3n54/CycleApps/releases/download/v2.0.0/app.apk',
        'sha256': _validSha256,
      });

      String? passedSha;
      var cancelled = false;
      final controller = StreamController<OtaEvent>(
        onCancel: () => cancelled = true,
      );

      final service = CombinedAppUpdaterService(
        firestore: db,
        currentVersionCode: 4,
        platformIsAvailableOverride: true,
        otaDownloader: (url, {required destinationFilename, required sha256checksum}) {
          passedSha = sha256checksum;
          return controller.stream;
        },
      );

      expect(await service.checkForUpdate(), UpdateStatus.outdated);

      final progressEvents = <int>[];
      final future = service.downloadUpdate(onProgress: progressEvents.add);
      controller.add(OtaEvent(OtaStatus.DOWNLOADING, '45'));
      controller.add(OtaEvent(OtaStatus.INSTALLING, ''));
      await future;

      expect(passedSha, _validSha256);
      expect(progressEvents, [45, 100]);
      expect(cancelled, isTrue);
      await controller.close();
    });

    test('downloadUpdate fails cleanly (no hang) on CANCELED or early stream close', () async {
      final db = FakeFirebaseFirestore();
      await db.doc('app_config/version').set({
        'versionCode': 10,
        'versionName': '2.0.0',
        'releaseNotes': 'Trusted',
        'downloadUrl': 'https://github.com/m3n54/CycleApps/releases/download/v2.0.0/app.apk',
        'sha256': _validSha256,
      });

      var cancelled = false;
      final service = CombinedAppUpdaterService(
        firestore: db,
        currentVersionCode: 4,
        platformIsAvailableOverride: true,
        otaDownloader: (url, {required destinationFilename, required sha256checksum}) {
          final c = StreamController<OtaEvent>(onCancel: () => cancelled = true);
          Future<void>.microtask(() async {
            await c.close(); // Premature stream close without INSTALLING
          });
          return c.stream;
        },
      );

      expect(await service.checkForUpdate(), UpdateStatus.outdated);
      await expectLater(service.downloadUpdate(), throwsException);
      expect(cancelled, isTrue);
    });

    test('AppUpdateController prevents dismissing forceUpdate banner', () async {
      final db = FakeFirebaseFirestore();
      await db.doc('app_config/version').set({
        'versionCode': 10,
        'versionName': '2.0.0',
        'releaseNotes': 'Mandatory security update',
        'downloadUrl': 'https://github.com/m3n54/CycleApps/releases/download/v2.0.0/app.apk',
        'sha256': _validSha256,
        'forceUpdate': true,
      });

      final service = CombinedAppUpdaterService(
        firestore: db,
        currentVersionCode: 4,
        platformIsAvailableOverride: true,
      );

      final controller = AppUpdateController(service);
      addTearDown(controller.dispose);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(controller.state.phase, AppUpdatePhase.updateAvailable);
      expect(controller.state.isForceUpdate, isTrue);
      controller.dismissBanner();
      expect(controller.state.bannerDismissed, isFalse);
      expect(controller.state.shouldShowBanner, isTrue);
    });
  });
}
