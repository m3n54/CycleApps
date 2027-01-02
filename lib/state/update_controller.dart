import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_updater_service.dart';

enum AppUpdatePhase {
  idle,
  checking,
  upToDate,
  updateAvailable,
  downloading,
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
  final int downloadProgress;
  final AppUpdatePhase phase;
  final bool bannerDismissed;
  final String statusMessage;

  bool get isBusy =>
      phase == AppUpdatePhase.checking || phase == AppUpdatePhase.downloading;

  bool get isForceUpdate => releaseInfo?.forceUpdate ?? false;

  bool get shouldShowBanner =>
      (!bannerDismissed || isForceUpdate) &&
      (phase == AppUpdatePhase.updateAvailable ||
          phase == AppUpdatePhase.downloading ||
          phase == AppUpdatePhase.restartRequired ||
          (phase == AppUpdatePhase.error &&
              (isForceUpdate || releaseInfo != null)));

  String get versionSubtitle {
    if (releaseInfo != null) {
      return 'Versi $version • Pembaruan v${releaseInfo!.versionName} Tersedia';
    }
    if (currentPatchNumber != null) {
      return 'Versi $version • Patch #$currentPatchNumber (Auto-Update Aktif)';
    }
    if (!isShorebirdAvailable || phase == AppUpdatePhase.unavailable) {
      return 'Versi $version';
    }
    return 'Versi $version • Pembaruan In-App Aktif';
  }

  AppUpdateState copyWith({
    String? version,
    bool? isShorebirdAvailable,
    int? currentPatchNumber,
    bool clearCurrentPatchNumber = false,
    int? nextPatchNumber,
    bool clearNextPatchNumber = false,
    AppReleaseInfo? releaseInfo,
    bool clearReleaseInfo = false,
    int? downloadProgress,
    AppUpdatePhase? phase,
    bool? bannerDismissed,
    String? statusMessage,
  }) {
    return AppUpdateState(
      version: version ?? this.version,
      isShorebirdAvailable: isShorebirdAvailable ?? this.isShorebirdAvailable,
      currentPatchNumber: clearCurrentPatchNumber
          ? null
          : (currentPatchNumber ?? this.currentPatchNumber),
      nextPatchNumber: clearNextPatchNumber
          ? null
          : (nextPatchNumber ?? this.nextPatchNumber),
      releaseInfo: clearReleaseInfo ? null : (releaseInfo ?? this.releaseInfo),
      downloadProgress: downloadProgress ?? this.downloadProgress,
      phase: phase ?? this.phase,
      bannerDismissed: bannerDismissed ?? this.bannerDismissed,
      statusMessage: statusMessage ?? this.statusMessage,
    );
  }
}

class AppUpdateController extends StateNotifier<AppUpdateState> {
  AppUpdateController(this._service)
      : super(
          AppUpdateState(
            isShorebirdAvailable: _service.isAvailable,
          ),
        ) {
    unawaited(_initialize());
  }

  final AppUpdaterService _service;

  Future<void> _initialize() async {
    String currentVersion = state.version;
    try {
      currentVersion = await _service.readCurrentVersion();
    } catch (_) {}

    final available = _service.isAvailable;
    if (!available) {
      if (!mounted) return;
      state = state.copyWith(
        version: currentVersion,
        isShorebirdAvailable: false,
        clearReleaseInfo: true,
        phase: AppUpdatePhase.unavailable,
        statusMessage: 'Pengecekan pembaruan tidak aktif pada platform ini.',
      );
      return;
    }

    int? currentPatch;
    int? nextPatch;
    try {
      currentPatch = await _service.readCurrentPatchNumber();
      nextPatch = await _service.readNextPatchNumber();
    } catch (_) {}
    if (!mounted) return;

    state = state.copyWith(
      version: currentVersion,
      isShorebirdAvailable: true,
      currentPatchNumber: currentPatch,
      nextPatchNumber: nextPatch,
    );

    await checkForUpdates(manual: false);
  }

  Future<AppUpdateState> checkForUpdates({bool manual = true}) async {
    if (state.isBusy) return state;

    final available = _service.isAvailable;
    if (!available) {
      if (!mounted) return state;
      state = state.copyWith(
        isShorebirdAvailable: false,
        clearReleaseInfo: true,
        phase: AppUpdatePhase.unavailable,
        statusMessage: 'Pengecekan pembaruan tidak aktif pada platform ini.',
      );
      return state;
    }

    if (!mounted) return state;
    state = state.copyWith(
      isShorebirdAvailable: true,
      phase: AppUpdatePhase.checking,
      statusMessage: 'Mengecek pembaruan terbaru...',
    );

    try {
      final currentVersion = await _service.readCurrentVersion();
      final currentPatch = await _service.readCurrentPatchNumber();
      final status = await _service.checkForUpdate(forceServer: manual);
      final nextPatch = await _service.readNextPatchNumber();
      final releaseInfo = _service.latestReleaseInfo;
      if (!mounted) return state;

      switch (status) {
        case UpdateStatus.outdated:
          state = state.copyWith(
            version: currentVersion,
            currentPatchNumber: currentPatch,
            nextPatchNumber: nextPatch,
            releaseInfo: releaseInfo,
            clearReleaseInfo: releaseInfo == null,
            phase: AppUpdatePhase.updateAvailable,
            bannerDismissed: (manual || (releaseInfo?.forceUpdate ?? false))
                ? false
                : state.bannerDismissed,
            statusMessage: releaseInfo != null
                ? 'Versi ${releaseInfo.versionName} siap diunduh! 🌸'
                : 'Ada pembaruan fitur Siklus baru yang siap diunduh!',
          );
        case UpdateStatus.restartRequired:
          state = state.copyWith(
            version: currentVersion,
            currentPatchNumber: currentPatch,
            nextPatchNumber: nextPatch,
            releaseInfo: releaseInfo,
            clearReleaseInfo: releaseInfo == null,
            phase: AppUpdatePhase.restartRequired,
            bannerDismissed: (manual || (releaseInfo?.forceUpdate ?? false))
                ? false
                : state.bannerDismissed,
            statusMessage:
                'Pembaruan siap! Tutup dan buka kembali aplikasi untuk menerapkan.',
          );
        case UpdateStatus.upToDate:
          state = state.copyWith(
            version: currentVersion,
            currentPatchNumber: currentPatch,
            nextPatchNumber: nextPatch,
            clearReleaseInfo: true,
            phase: AppUpdatePhase.upToDate,
            statusMessage:
                'Aplikasi Siklus sudah menggunakan versi terbaru (v$currentVersion).',
          );
        case UpdateStatus.unavailable:
          state = state.copyWith(
            version: currentVersion,
            currentPatchNumber: currentPatch,
            clearReleaseInfo: true,
            phase: AppUpdatePhase.unavailable,
            statusMessage:
                'Layanan pembaruan belum tersedia pada perangkat ini.',
          );
      }
    } catch (_) {
      if (!mounted) return state;
      state = state.copyWith(
        phase: AppUpdatePhase.error,
        statusMessage:
            'Gagal memeriksa pembaruan. Pastikan koneksi internet stabil.',
      );
    }
    return state;
  }

  Future<AppUpdateState> downloadAndApplyPatch() async {
    if (state.isBusy || !_service.isAvailable) return state;
    if (!mounted) return state;

    state = state.copyWith(
      phase: AppUpdatePhase.downloading,
      downloadProgress: 0,
      bannerDismissed: false,
      statusMessage: 'Mengunduh pembaruan fitur terbaru...',
    );

    try {
      await _service.downloadUpdate(
        onProgress: (progress) {
          if (!mounted || progress == state.downloadProgress) return;
          state = state.copyWith(
            downloadProgress: progress,
            statusMessage: 'Mengunduh pembaruan ($progress%)...',
          );
        },
      );
      final nextPatch = await _service.readNextPatchNumber();
      if (!mounted) return state;
      state = state.copyWith(
        nextPatchNumber: nextPatch,
        downloadProgress: 100,
        phase: AppUpdatePhase.restartRequired,
        statusMessage: state.releaseInfo != null
            ? 'Pembaruan selesai diunduh! Pemasangan sedang dibuka...'
            : 'Pembaruan siap! Tutup dan buka kembali aplikasi untuk menerapkan.',
      );
    } catch (_) {
      if (!mounted) return state;
      state = state.copyWith(
        phase: AppUpdatePhase.error,
        statusMessage:
            'Gagal mengunduh pembaruan. Coba lagi beberapa saat lagi.',
      );
    }
    return state;
  }

  void dismissBanner() {
    if (!mounted || state.isForceUpdate) return;
    state = state.copyWith(bannerDismissed: true);
  }
}
