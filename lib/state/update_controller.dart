import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_updater_service.dart';

enum AppUpdatePhase {
  idle,
  checking,
  upToDate,
  updateAvailable,
  downloading,
  installerLaunched,
  restartRequired,
  unavailable,
  error,
}

class AppUpdateState {
  const AppUpdateState({
    this.version = kAppVersion,
    this.isShorebirdAvailable = false,
    this.currentPatchNumber,
    this.nextPatchNumber,
    this.releaseInfo,
    this.updateSource = AppUpdateSource.none,
    this.downloadProgress = 0,
    this.phase = AppUpdatePhase.idle,
    this.bannerDismissed = false,
    this.statusMessage = '',
  });

  final String version;
  final bool isShorebirdAvailable;
  final int? currentPatchNumber;
  final int? nextPatchNumber;
  final AppReleaseInfo? releaseInfo;
  final AppUpdateSource updateSource;
  final int downloadProgress;
  final AppUpdatePhase phase;
  final bool bannerDismissed;
  final String statusMessage;

  bool get isBusy =>
      phase == AppUpdatePhase.checking || phase == AppUpdatePhase.downloading;

  bool get shouldShowBanner =>
      !bannerDismissed &&
      (phase == AppUpdatePhase.updateAvailable ||
          phase == AppUpdatePhase.downloading ||
          phase == AppUpdatePhase.installerLaunched ||
          phase == AppUpdatePhase.restartRequired);

  String get versionSubtitle {
    if (releaseInfo != null) {
      return 'Versi $version • Pembaruan v${releaseInfo!.versionName} Tersedia';
    }
    if (currentPatchNumber != null) {
      return 'Versi $version • Patch #$currentPatchNumber (Auto-Update Aktif)';
    }
    return 'Versi $version • Auto-Update Aktif';
  }

  AppUpdateState copyWith({
    String? version,
    bool? isShorebirdAvailable,
    int? currentPatchNumber,
    int? nextPatchNumber,
    AppReleaseInfo? releaseInfo,
    bool clearReleaseInfo = false,
    AppUpdateSource? updateSource,
    int? downloadProgress,
    AppUpdatePhase? phase,
    bool? bannerDismissed,
    String? statusMessage,
  }) {
    return AppUpdateState(
      version: version ?? this.version,
      isShorebirdAvailable: isShorebirdAvailable ?? this.isShorebirdAvailable,
      currentPatchNumber: currentPatchNumber ?? this.currentPatchNumber,
      nextPatchNumber: nextPatchNumber ?? this.nextPatchNumber,
      releaseInfo: clearReleaseInfo ? null : (releaseInfo ?? this.releaseInfo),
      updateSource: updateSource ?? this.updateSource,
      downloadProgress: downloadProgress ?? this.downloadProgress,
      phase: phase ?? this.phase,
      bannerDismissed: bannerDismissed ?? this.bannerDismissed,
      statusMessage: statusMessage ?? this.statusMessage,
    );
  }
}

class AppUpdateController extends StateNotifier<AppUpdateState> {
  AppUpdateController(this._service)
      : _lastState = AppUpdateState(
          isShorebirdAvailable: _service.isAvailable,
        ),
        super(
          AppUpdateState(
            isShorebirdAvailable: _service.isAvailable,
          ),
        ) {
    unawaited(_initialize());
  }

  final AppUpdaterService _service;
  AppUpdateState _lastState;

  void _emit(AppUpdateState next) {
    if (!mounted) return;
    _lastState = next;
    state = next;
  }

  Future<void> _initialize() async {
    final available = _service.isAvailable;
    if (!available) {
      _emit(
        _lastState.copyWith(
          isShorebirdAvailable: false,
          phase: AppUpdatePhase.unavailable,
          statusMessage: 'Pengecekan pembaruan tidak aktif pada platform ini.',
        ),
      );
      return;
    }

    final currentPatch = await _service.readCurrentPatchNumber();
    final nextPatch = await _service.readNextPatchNumber();
    if (!mounted) return;

    _emit(
      _lastState.copyWith(
        isShorebirdAvailable: true,
        currentPatchNumber: currentPatch,
        nextPatchNumber: nextPatch,
      ),
    );

    if (_lastState.phase == AppUpdatePhase.idle) {
      await checkForUpdates(manual: false);
    }
  }

  Future<AppUpdateState> checkForUpdates({bool manual = true}) async {
    if (!mounted) return _lastState;
    if (_lastState.phase == AppUpdatePhase.downloading) {
      return _lastState;
    }

    final available = _service.isAvailable;
    if (!available) {
      _emit(
        _lastState.copyWith(
          isShorebirdAvailable: false,
          updateSource: AppUpdateSource.none,
          phase: AppUpdatePhase.unavailable,
          statusMessage: 'Pengecekan pembaruan tidak aktif pada platform ini.',
        ),
      );
      return _lastState;
    }

    _emit(
      _lastState.copyWith(
        isShorebirdAvailable: true,
        phase: AppUpdatePhase.checking,
        statusMessage: 'Mengecek pembaruan terbaru...',
      ),
    );

    try {
      final currentPatch = await _service.readCurrentPatchNumber();
      final status = await _service.checkForUpdate();
      final nextPatch = await _service.readNextPatchNumber();
      final releaseInfo = _service.latestReleaseInfo;
      final updateSource = _service.lastUpdateSource;
      if (!mounted) return _lastState;

      switch (status) {
        case AppUpdateCheckResult.outdated:
          _emit(
            _lastState.copyWith(
              currentPatchNumber: currentPatch,
              nextPatchNumber: nextPatch,
              releaseInfo: releaseInfo,
              clearReleaseInfo: releaseInfo == null,
              updateSource: updateSource,
              phase: AppUpdatePhase.updateAvailable,
              bannerDismissed: manual ? false : _lastState.bannerDismissed,
              statusMessage: releaseInfo != null
                  ? 'Versi ${releaseInfo.versionName} siap diunduh! 🌸'
                  : 'Ada pembaruan fitur Siklus baru yang siap diunduh!',
            ),
          );
        case AppUpdateCheckResult.restartRequired:
          _emit(
            _lastState.copyWith(
              currentPatchNumber: currentPatch,
              nextPatchNumber: nextPatch,
              releaseInfo: releaseInfo,
              clearReleaseInfo: releaseInfo == null,
              updateSource: updateSource,
              phase: AppUpdatePhase.restartRequired,
              bannerDismissed: manual ? false : _lastState.bannerDismissed,
              statusMessage:
                  'Pembaruan patch selesai! Tutup dan buka kembali aplikasi untuk menerapkannya.',
            ),
          );
        case AppUpdateCheckResult.upToDate:
          _emit(
            _lastState.copyWith(
              currentPatchNumber: currentPatch,
              nextPatchNumber: nextPatch,
              clearReleaseInfo: true,
              updateSource: AppUpdateSource.none,
              phase: AppUpdatePhase.upToDate,
              statusMessage:
                  'Aplikasi Siklus sudah menggunakan versi terbaru (v${_lastState.version}).',
            ),
          );
        case AppUpdateCheckResult.unavailable:
          _emit(
            _lastState.copyWith(
              currentPatchNumber: currentPatch,
              clearReleaseInfo: true,
              updateSource: AppUpdateSource.none,
              phase: AppUpdatePhase.unavailable,
              statusMessage:
                  'Layanan pembaruan belum tersedia pada perangkat ini.',
            ),
          );
      }
    } catch (_) {
      if (!mounted) return _lastState;
      _emit(
        _lastState.copyWith(
          phase: AppUpdatePhase.error,
          statusMessage:
              'Gagal memeriksa pembaruan. Pastikan koneksi internet stabil.',
        ),
      );
    }
    return _lastState;
  }

  Future<AppUpdateState> downloadAndApplyPatch() async {
    if (!mounted) return _lastState;
    if (!_service.isAvailable || _lastState.phase == AppUpdatePhase.downloading) {
      return _lastState;
    }

    _emit(
      _lastState.copyWith(
        phase: AppUpdatePhase.downloading,
        downloadProgress: 0,
        bannerDismissed: false,
        statusMessage: 'Mengunduh pembaruan fitur terbaru...',
      ),
    );

    try {
      await _service.downloadUpdate(
        onProgress: (progress) {
          if (!mounted) return;
          final clamped = progress.clamp(0, 100);
          _emit(
            _lastState.copyWith(
              downloadProgress: clamped,
              statusMessage: 'Mengunduh pembaruan ($clamped%)...',
            ),
          );
        },
      );
      final nextPatch = await _service.readNextPatchNumber();
      if (!mounted) return _lastState;

      final source = _service.lastUpdateSource != AppUpdateSource.none
          ? _service.lastUpdateSource
          : _lastState.updateSource;
      final isApkUpdate = source == AppUpdateSource.apk ||
          (source == AppUpdateSource.none && _lastState.releaseInfo != null);

      _emit(
        _lastState.copyWith(
          nextPatchNumber: nextPatch,
          downloadProgress: 100,
          updateSource: isApkUpdate ? AppUpdateSource.apk : AppUpdateSource.shorebird,
          phase: isApkUpdate
              ? AppUpdatePhase.installerLaunched
              : AppUpdatePhase.restartRequired,
          statusMessage: isApkUpdate
              ? 'Pembaruan selesai diunduh! Pemasangan sedang dibuka...'
              : 'Pembaruan patch selesai! Tutup dan buka kembali aplikasi untuk menerapkannya.',
        ),
      );
    } catch (_) {
      if (!mounted) return _lastState;
      _emit(
        _lastState.copyWith(
          phase: AppUpdatePhase.error,
          statusMessage:
              'Gagal mengunduh pembaruan. Coba lagi beberapa saat lagi.',
        ),
      );
    }
    return _lastState;
  }

  void dismissBanner() {
    _emit(_lastState.copyWith(bannerDismissed: true));
  }
}
