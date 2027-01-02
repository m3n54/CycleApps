import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/app_error.dart';
import '../../state/providers.dart';
import '../home/home_shell.dart';
import '../onboarding/onboarding_screen.dart';
import 'login_screen.dart';

class AuthGate extends ConsumerStatefulWidget {
  const AuthGate({super.key});

  @override
  ConsumerState<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends ConsumerState<AuthGate> {
  String? _clearedStaleKey;
  bool _signingOut = false;

  void _popStrandedRoutes() {
    if (!mounted) return;
    final navigator = Navigator.maybeOf(context);
    if (navigator != null && navigator.canPop()) {
      navigator.popUntil((route) => route.isFirst);
    }
  }

  void _clearStaleProfilePointerOnce(String uid, String profileId) {
    final token = '$uid:$profileId';
    if (_clearedStaleKey == token) return;
    _clearedStaleKey = token;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        unawaited(
          ref
              .read(profileRepositoryProvider)
              .clearActiveProfileId(uid)
              .catchError((_) {}),
        );
      } catch (_) {
        // Best-effort jika Firestore belum terinisialisasi (misal pada unit test terisolasi).
      }
    });
  }

  Future<void> _handleSignOut({bool invalidateAuth = false}) async {
    if (_signingOut) return;
    setState(() => _signingOut = true);
    try {
      await ref.read(authRepositoryProvider).signOut();
      if (invalidateAuth) {
        ref.invalidate(authStateProvider);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(appErrorMessage(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Tutup layar yang di-push (AvatarStudio, DayLog, Insights, dialog) jika
    // sesi berakhir atau akses profil dicabut agar tidak terjebak di state basi.
    ref.listen<AsyncValue<dynamic>>(authStateProvider, (prev, next) {
      if (prev?.valueOrNull != null && next.valueOrNull == null) {
        _clearedStaleKey = null;
        _popStrandedRoutes();
      }
    });
    ref.listen<AsyncValue<dynamic>>(activeProfileProvider, (prev, next) {
      final lostProfile = prev?.valueOrNull != null &&
          (next.hasError ||
              (next.hasValue && !next.isLoading && next.valueOrNull == null));
      if (lostProfile) {
        _popStrandedRoutes();
      }
    });

    final auth = ref.watch(authStateProvider);
    return auth.when(
      skipLoadingOnRefresh: false,
      loading: () => const _Loading(),
      error: (e, _) => _Error(
        message: appErrorMessage(e),
        busy: _signingOut,
        onRetry: () => ref.invalidate(authStateProvider),
        onSignOut: () => _handleSignOut(invalidateAuth: true),
      ),
      data: (user) {
        if (user == null) return const LoginScreen();
        final activeIdAsync = ref.watch(activeProfileIdProvider);
        return activeIdAsync.when(
          skipLoadingOnRefresh: false,
          loading: () => const _Loading(),
          error: (e, _) => _Error(
            message: appErrorMessage(e),
            busy: _signingOut,
            onRetry: () => ref.invalidate(activeProfileIdProvider),
            onSignOut: _handleSignOut,
          ),
          data: (id) {
            if (id == null) return const OnboardingScreen();
            final profileAsync = ref.watch(activeProfileProvider);
            return profileAsync.when(
              skipLoadingOnRefresh: false,
              loading: () => const _Loading(),
              error: (e, _) {
                if (e is FirebaseException && e.code == 'permission-denied') {
                  _clearStaleProfilePointerOnce(user.uid, id);
                  return const OnboardingScreen();
                }
                return _Error(
                  message: appErrorMessage(e),
                  busy: _signingOut,
                  onRetry: () => ref.invalidate(activeProfileProvider),
                  onSignOut: _handleSignOut,
                );
              },
              data: (profile) => profile == null
                  ? const OnboardingScreen()
                  : const HomeShell(),
            );
          },
        );
      },
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class _Error extends StatelessWidget {
  const _Error({
    required this.message,
    required this.onSignOut,
    this.onRetry,
    this.busy = false,
  });

  final String message;
  final VoidCallback onSignOut;
  final VoidCallback? onRetry;
  final bool busy;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  message,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                if (onRetry != null) ...[
                  FilledButton(
                    key: const Key('authGateRetryBtn'),
                    onPressed: busy ? null : onRetry,
                    child: const Text('Coba Lagi'),
                  ),
                  const SizedBox(height: 8),
                ],
                OutlinedButton(
                  onPressed: busy ? null : onSignOut,
                  child: const Text('Keluar'),
                ),
              ],
            ),
          ),
        ),
      );
}
