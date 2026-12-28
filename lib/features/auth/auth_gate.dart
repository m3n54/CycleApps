import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/app_error.dart';
import '../../state/providers.dart';
import '../home/home_shell.dart';
import '../onboarding/onboarding_screen.dart';
import 'login_screen.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    return auth.when(
      loading: () => const _Loading(),
      error: (e, _) => _Error(
        message: appErrorMessage(e),
        onRetry: () => ref.invalidate(authStateProvider),
        onSignOut: () => ref.read(authRepositoryProvider).signOut(),
      ),
      data: (user) {
        if (user == null) return const LoginScreen();
        final activeIdAsync = ref.watch(activeProfileIdProvider);
        return activeIdAsync.when(
          loading: () => const _Loading(),
          error: (e, _) => _Error(
            message: appErrorMessage(e),
            onRetry: () => ref.invalidate(activeProfileIdProvider),
            onSignOut: () => ref.read(authRepositoryProvider).signOut(),
          ),
          data: (id) {
            if (id == null) return const OnboardingScreen();
            final profileAsync = ref.watch(activeProfileProvider);
            return profileAsync.when(
              loading: () => const _Loading(),
              error: (e, _) {
                if (e is FirebaseException && e.code == 'permission-denied') {
                  return const OnboardingScreen();
                }
                return _Error(
                  message: appErrorMessage(e),
                  onRetry: () => ref.invalidate(activeProfileProvider),
                  onSignOut: () => ref.read(authRepositoryProvider).signOut(),
                );
              },
              data: (profile) =>
                  profile == null ? const OnboardingScreen() : const HomeShell(),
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
  });

  final String message;
  final VoidCallback onSignOut;
  final VoidCallback? onRetry;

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
                    onPressed: onRetry,
                    child: const Text('Coba Lagi'),
                  ),
                  const SizedBox(height: 8),
                ],
                OutlinedButton(
                  onPressed: onSignOut,
                  child: const Text('Keluar'),
                ),
              ],
            ),
          ),
        ),
      );
}
