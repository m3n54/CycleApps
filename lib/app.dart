import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'domain/date_key.dart';
import 'features/auth/auth_gate.dart';
import 'features/common/widgets/responsive_bounds.dart';
import 'state/providers.dart';
import 'state/update_controller.dart';
import 'theme/cycle_theme.dart';

class SiklusApp extends ConsumerStatefulWidget {
  const SiklusApp({super.key});

  @override
  ConsumerState<SiklusApp> createState() => _SiklusAppState();
}

class _SiklusAppState extends ConsumerState<SiklusApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final nowDate = dateOnly(ref.read(clockProvider)());
      if (nowDate != ref.read(todayProvider)) {
        ref.invalidate(todayProvider);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp(
      title: 'Siklus',
      debugShowCheckedModeBanner: false,
      theme: CycleTheme.lightTheme,
      darkTheme: CycleTheme.darkTheme,
      themeMode: themeMode,
      builder: (context, child) {
        final brightness = Theme.of(context).brightness;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: CycleTheme.overlayStyleFor(brightness),
          child: ResponsiveBounds(
            child: _ForceUpdateBarrier(
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        );
      },
      home: const AuthGate(),
    );
  }
}

/// Gerbang pemblokiran penuh untuk rilis wajib (`forceUpdate: true`) agar tidak
/// bisa dilewati lewat tombol back, tab switching, atau memutus koneksi saat mengunduh.
class _ForceUpdateBarrier extends ConsumerWidget {
  const _ForceUpdateBarrier({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final updateState = ref.watch(appUpdateControllerProvider);
    final mustBlock = updateState.isForceUpdate &&
        (updateState.phase == AppUpdatePhase.updateAvailable ||
            updateState.phase == AppUpdatePhase.downloading ||
            updateState.phase == AppUpdatePhase.restartRequired ||
            updateState.phase == AppUpdatePhase.error);

    if (!mustBlock) return child;

    final theme = Theme.of(context);
    final primary = CycleColors.adaptivePrimary(context);
    final isDownloading = updateState.phase == AppUpdatePhase.downloading;
    final isError = updateState.phase == AppUpdatePhase.error;
    final isRestart = updateState.phase == AppUpdatePhase.restartRequired;
    final release = updateState.releaseInfo;

    return PopScope(
      canPop: false,
      child: Stack(
        children: [
          child,
          Positioned.fill(
            child: Material(
              key: const Key('forceUpdateBarrier'),
              color: theme.scaffoldBackgroundColor.withValues(alpha: 0.96),
              child: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: primary.withValues(alpha: 0.14),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  isError
                                      ? Icons.error_outline_rounded
                                      : Icons.system_update_rounded,
                                  color: isError
                                      ? theme.colorScheme.error
                                      : primary,
                                  size: 32,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Pembaruan Wajib v${release?.versionName ?? 'Baru'}',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                isError
                                    ? (updateState.statusMessage.isNotEmpty
                                        ? updateState.statusMessage
                                        : 'Unduhan gagal. Pastikan koneksi internet aktif lalu coba lagi.')
                                    : (release?.releaseNotes.isNotEmpty == true
                                        ? release!.releaseNotes
                                        : 'Pembaruan keamanan dan stabilitas ini wajib dipasang untuk melanjutkan penggunaan Siklus.'),
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.8),
                                  height: 1.4,
                                ),
                              ),
                              if (isDownloading) ...[
                                const SizedBox(height: 20),
                                LinearProgressIndicator(
                                  value: updateState.downloadProgress > 0
                                      ? updateState.downloadProgress / 100
                                      : null,
                                  minHeight: 8,
                                  borderRadius: BorderRadius.circular(8),
                                  color: primary,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Mengunduh pembaruan (${updateState.downloadProgress}%)...',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: primary,
                                  ),
                                ),
                              ] else ...[
                                const SizedBox(height: 20),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    key: const Key('forceUpdateActionBtn'),
                                    onPressed: () => ref
                                        .read(
                                          appUpdateControllerProvider.notifier,
                                        )
                                        .downloadAndApplyPatch(),
                                    icon: Icon(
                                      isError
                                          ? Icons.refresh_rounded
                                          : isRestart
                                              ? Icons.install_mobile_rounded
                                              : Icons.download_rounded,
                                    ),
                                    label: Text(
                                      isError
                                          ? 'Coba Lagi'
                                          : isRestart
                                              ? 'Pasang Sekarang'
                                              : 'Perbarui Sekarang',
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

typedef CycleApp = SiklusApp;
