import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_updater_service.dart';
import '../data/auth_repository.dart';
import '../data/day_repository.dart';
import '../data/profile_repository.dart';
import '../domain/cycle_predictor.dart';
import '../domain/cycle_profile.dart';
import '../domain/couple_interaction.dart';
import '../domain/date_key.dart';
import '../domain/day_entry.dart';
import 'update_controller.dart';

final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);
final firebaseAuthProvider = Provider<FirebaseAuth>((ref) => FirebaseAuth.instance);
final firestoreProvider = Provider<FirebaseFirestore>((ref) => FirebaseFirestore.instance);

/// Mengembalikan `null` bila Firebase belum diinisialisasi (mis. pada widget test tanpa override).
final optionalFirestoreProvider = Provider<FirebaseFirestore?>((ref) {
  try {
    return ref.watch(firestoreProvider);
  } on FirebaseException {
    return null;
  }
});

final appUpdaterServiceProvider = Provider<AppUpdaterService>((ref) {
  return CombinedAppUpdaterService(
    firestore: ref.watch(optionalFirestoreProvider),
  );
});

final appUpdateControllerProvider =
    StateNotifierProvider<AppUpdateController, AppUpdateState>(
  (ref) => AppUpdateController(ref.watch(appUpdaterServiceProvider)),
);

/// Di-override di test. Catatan: tidak otomatis berganti saat lewat tengah malam (cukup untuk MVP).
final todayProvider = Provider<DateTime>((ref) => dateOnly(DateTime.now()));

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final db = ref.watch(optionalFirestoreProvider);
  return AuthRepository(
    ref.watch(firebaseAuthProvider),
    onClearCache: db == null
        ? null
        : () async {
            if (!kIsWeb) {
              try {
                await db.terminate();
                await db.clearPersistence();
              } catch (_) {}
            }
          },
  );
});
final profileRepositoryProvider =
    Provider<ProfileRepository>((ref) => ProfileRepository(ref.watch(firestoreProvider)));
final dayRepositoryProvider =
    Provider<DayRepository>((ref) => DayRepository(ref.watch(firestoreProvider)));

final authStateProvider =
    StreamProvider<User?>((ref) => ref.watch(authRepositoryProvider).authStateChanges());

final activeProfileIdProvider = StreamProvider<String?>((ref) {
  final uid = ref.watch(authStateProvider.select((s) => s.valueOrNull?.uid));
  if (uid == null) return Stream.value(null);
  return ref.watch(profileRepositoryProvider).watchActiveProfileId(uid);
});

final activeProfileProvider = StreamProvider<CycleProfile?>((ref) {
  final id = ref.watch(activeProfileIdProvider.select((s) => s.valueOrNull));
  if (id == null) return Stream.value(null);
  return ref.watch(profileRepositoryProvider).watchProfile(id);
});

final dayEntriesProvider = StreamProvider<List<DayEntry>>((ref) {
  final id = ref.watch(activeProfileIdProvider.select((s) => s.valueOrNull));
  if (id == null) return Stream.value(const <DayEntry>[]);
  return ref.watch(dayRepositoryProvider).watchAll(id);
});

final predictionProvider = Provider<CyclePrediction>((ref) {
  final entries =
      ref.watch(dayEntriesProvider.select((s) => s.valueOrNull)) ?? const <DayEntry>[];
  final cycleDefaults = ref.watch(
    activeProfileProvider.select(
      (s) => (
        s.valueOrNull?.defaultCycleLength ?? 28,
        s.valueOrNull?.defaultPeriodLength ?? 5,
      ),
    ),
  );
  return CyclePredictor.predict(
    entries: entries,
    defaultCycleLength: cycleDefaults.$1,
    defaultPeriodLength: cycleDefaults.$2,
  );
});

final coupleInteractionsProvider = StreamProvider<List<CoupleInteraction>>((ref) {
  final id = ref.watch(activeProfileIdProvider.select((s) => s.valueOrNull));
  if (id == null) return Stream.value(const <CoupleInteraction>[]);
  return ref.watch(profileRepositoryProvider).watchInteractions(id);
});

final unreadCoupleInteractionsCountProvider = Provider<int>((ref) {
  final interactions =
      ref.watch(coupleInteractionsProvider.select((s) => s.valueOrNull)) ??
          const <CoupleInteraction>[];
  final uid = ref.watch(authStateProvider.select((s) => s.valueOrNull?.uid));
  if (uid == null) return 0;
  return interactions.where((i) => !i.isRead && i.senderUid != uid).length;
});
