import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_updater_service.dart';
import '../data/auth_repository.dart';
import '../data/day_repository.dart';
import '../data/profile_repository.dart';
import '../domain/couple_interaction.dart';
import '../domain/cycle_predictor.dart';
import '../domain/cycle_profile.dart';
import '../domain/date_key.dart';
import '../domain/day_entry.dart';
import 'update_controller.dart';

final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);
final firebaseAuthProvider = Provider<FirebaseAuth>((ref) => FirebaseAuth.instance);
final firestoreProvider = Provider<FirebaseFirestore>((ref) => FirebaseFirestore.instance);

final appUpdaterServiceProvider = Provider<AppUpdaterService>((ref) {
  FirebaseFirestore? firestore;
  try {
    firestore = ref.watch(firestoreProvider);
  } catch (_) {
    firestore = null;
  }
  return CombinedAppUpdaterService(firestore: firestore);
});

final appUpdateControllerProvider =
    StateNotifierProvider<AppUpdateController, AppUpdateState>(
  (ref) => AppUpdateController(ref.watch(appUpdaterServiceProvider)),
);

/// Di-override di test. Catatan: tidak otomatis berganti saat lewat tengah malam (cukup untuk MVP).
final todayProvider = Provider<DateTime>((ref) => dateOnly(DateTime.now()));

/// Sumber waktu saat ini yang dapat di-override pada unit/widget test.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final Provider<AuthRepository> authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.watch(firebaseAuthProvider),
    onSignOut: () async {
      // Lepas cache state Riverpod yang terikat ke akun sebelumnya.
      ref.invalidate(activeProfileIdProvider);
      ref.invalidate(activeProfileProvider);
      ref.invalidate(dayEntriesProvider);
      ref.invalidate(coupleInteractionsProvider);
    },
  );
});

final Provider<ProfileRepository> profileRepositoryProvider =
    Provider<ProfileRepository>((ref) => ProfileRepository(ref.watch(firestoreProvider)));
final Provider<DayRepository> dayRepositoryProvider =
    Provider<DayRepository>((ref) => DayRepository(ref.watch(firestoreProvider)));

final StreamProvider<User?> authStateProvider =
    StreamProvider<User?>((ref) => ref.watch(authRepositoryProvider).authStateChanges());

final StreamProvider<String?> activeProfileIdProvider = StreamProvider<String?>((ref) {
  final uid = ref.watch(authStateProvider.select((a) => a.valueOrNull?.uid));
  if (uid == null) return Stream.value(null);
  return ref.watch(profileRepositoryProvider).watchActiveProfileId(uid);
});

final activeProfileProvider = StreamProvider<CycleProfile?>((ref) {
  final id = ref.watch(activeProfileIdProvider.select((a) => a.valueOrNull));
  if (id == null) return Stream.value(null);
  return ref.watch(profileRepositoryProvider).watchProfile(id);
});

/// Memantau riwayat harian dalam jendela aktif 18 bulan terakhir (~550 hari)
/// untuk menjaga biaya baca & memori tetap terukur.
final dayEntriesProvider = StreamProvider<List<DayEntry>>((ref) {
  final id = ref.watch(activeProfileIdProvider.select((a) => a.valueOrNull));
  if (id == null) return Stream.value(const <DayEntry>[]);
  final today = ref.watch(todayProvider);
  final sinceKey = dateKey(addDays(today, -550));
  return ref.watch(dayRepositoryProvider).watchAll(id, sinceDateKey: sinceKey);
});

/// Peta O(1) `dateKey -> DayEntry` agar screen tidak melakukan scan linear / alokasi map di setiap `build()`.
final dayEntriesByDateProvider = Provider<Map<String, DayEntry>>((ref) {
  final entries = ref.watch(dayEntriesProvider).valueOrNull ?? const <DayEntry>[];
  return {for (final entry in entries) entry.date: entry};
});

final predictionProvider = Provider<CyclePrediction>((ref) {
  final entries = ref.watch(dayEntriesProvider).valueOrNull ?? const <DayEntry>[];
  final defaults = ref.watch(
    activeProfileProvider.select(
      (async) => (
        async.valueOrNull?.defaultCycleLength ?? 28,
        async.valueOrNull?.defaultPeriodLength ?? 5,
      ),
    ),
  );
  return CyclePredictor.predict(
    entries: entries,
    today: ref.watch(todayProvider),
    defaultCycleLength: defaults.$1,
    defaultPeriodLength: defaults.$2,
  );
});

final coupleInteractionsProvider = StreamProvider<List<CoupleInteraction>>((ref) {
  final id = ref.watch(activeProfileIdProvider.select((a) => a.valueOrNull));
  if (id == null) return Stream.value(const <CoupleInteraction>[]);
  return ref.watch(profileRepositoryProvider).watchInteractions(id);
});

final unreadCoupleInteractionsCountProvider = Provider<int>((ref) {
  final interactions = ref.watch(coupleInteractionsProvider).valueOrNull ?? const <CoupleInteraction>[];
  final uid = ref.watch(authStateProvider.select((a) => a.valueOrNull?.uid));
  if (uid == null) return 0;
  return interactions.where((i) => !i.isRead && i.senderUid != uid).length;
});
