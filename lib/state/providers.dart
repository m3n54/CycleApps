import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

const _kThemeModePrefKey = 'siklus_theme_mode';

/// Menyimpan preferensi tema (`system` / `light` / `dark`) ke `SharedPreferences`
/// dengan fallback aman ke memori bila plugin belum tersedia (mis. di unit test).
class ThemeModeController extends StateNotifier<ThemeMode> {
  ThemeModeController() : super(ThemeMode.system) {
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_kThemeModePrefKey);
      if (!mounted || saved == null) return;
      final parsed = ThemeMode.values.where((m) => m.name == saved).firstOrNull;
      if (parsed != null && parsed != state) {
        state = parsed;
      }
    } catch (_) {
      // Abaikan bila SharedPreferences tidak tersedia di lingkungan test.
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (state == mode) return;
    state = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kThemeModePrefKey, mode.name);
    } catch (_) {
      // Best-effort persistence.
    }
  }
}

final themeModeProvider =
    StateNotifierProvider<ThemeModeController, ThemeMode>(
  (ref) => ThemeModeController(),
);

final firebaseAuthProvider =
    Provider<FirebaseAuth>((ref) => FirebaseAuth.instance);
final firestoreProvider =
    Provider<FirebaseFirestore>((ref) => FirebaseFirestore.instance);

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

/// Sumber waktu saat ini yang dapat di-override pada unit/widget test.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Tanggal hari ini (terhubung ke [clockProvider] dan di-invalidate saat app resume lewat tengah malam).
final todayProvider =
    Provider<DateTime>((ref) => dateOnly(ref.watch(clockProvider)()));

final Provider<AuthRepository> authRepositoryProvider =
    Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.watch(firebaseAuthProvider),
    onSignOut: () async {
      // Lepas seluruh cache state Riverpod yang terikat ke akun sebelumnya.
      // Pembersihan cache SQLite Firestore native dilakukan aman saat cold-start
      // (main.dart ketika currentUser == null) agar re-login dalam sesi yang sama
      // tidak memicu error "client has already been terminated" pada SDK Android.
      ref.invalidate(activeProfileIdProvider);
      ref.invalidate(activeProfileProvider);
      ref.invalidate(dayEntriesProvider);
      ref.invalidate(coupleInteractionsProvider);
    },
  );
});

final Provider<ProfileRepository> profileRepositoryProvider =
    Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(firestoreProvider)),
);
final Provider<DayRepository> dayRepositoryProvider = Provider<DayRepository>(
  (ref) => DayRepository(ref.watch(firestoreProvider)),
);

final StreamProvider<User?> authStateProvider = StreamProvider<User?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);

final StreamProvider<String?> activeProfileIdProvider =
    StreamProvider<String?>((ref) {
  final uid = ref.watch(
    authStateProvider.select((a) => a.unwrapPrevious().valueOrNull?.uid),
  );
  if (uid == null) return Stream.value(null);
  return ref.watch(profileRepositoryProvider).watchActiveProfileId(uid);
});

final activeProfileProvider = StreamProvider<CycleProfile?>((ref) {
  final id = ref.watch(
    activeProfileIdProvider.select((a) => a.unwrapPrevious().valueOrNull),
  );
  if (id == null) return Stream.value(null);
  return ref.watch(profileRepositoryProvider).watchProfile(id);
});

/// Memantau riwayat harian dalam jendela aktif 18 bulan terakhir (~550 hari)
/// untuk menjaga biaya baca & memori tetap terukur.
final dayEntriesProvider = StreamProvider<List<DayEntry>>((ref) {
  final id = ref.watch(
    activeProfileIdProvider.select((a) => a.unwrapPrevious().valueOrNull),
  );
  if (id == null) return Stream.value(const <DayEntry>[]);
  final today = ref.watch(todayProvider);
  final sinceKey = dateKey(addDays(today, -550));
  return ref.watch(dayRepositoryProvider).watchAll(id, sinceDateKey: sinceKey);
});

/// Peta O(1) `dateKey -> DayEntry` agar screen tidak melakukan scan linear / alokasi map di setiap `build()`.
final dayEntriesByDateProvider = Provider<Map<String, DayEntry>>((ref) {
  final entries =
      ref.watch(dayEntriesProvider).unwrapPrevious().valueOrNull ??
          const <DayEntry>[];
  return {for (final entry in entries) entry.date: entry};
});

final predictionProvider = Provider<CyclePrediction>((ref) {
  final entries =
      ref.watch(dayEntriesProvider).unwrapPrevious().valueOrNull ??
          const <DayEntry>[];
  final defaults = ref.watch(
    activeProfileProvider.select(
      (async) => (
        async.unwrapPrevious().valueOrNull?.defaultCycleLength ?? 28,
        async.unwrapPrevious().valueOrNull?.defaultPeriodLength ?? 5,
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

/// Ringkasan frekuensi gejala & suasana hati termemoisasi agar tidak dihitung ulang di `build()`.
final symptomMoodFrequencyProvider = Provider<
    ({
      List<MapEntry<Symptom, int>> topSymptoms,
      List<MapEntry<Mood, int>> topMoods,
      int maxSymptomCount,
      int maxMoodCount,
    })>((ref) {
  final entries =
      ref.watch(dayEntriesProvider).unwrapPrevious().valueOrNull ??
          const <DayEntry>[];
  final symptomCounts = <Symptom, int>{};
  final moodCounts = <Mood, int>{};
  for (final e in entries) {
    for (final s in e.symptoms) {
      symptomCounts[s] = (symptomCounts[s] ?? 0) + 1;
    }
    for (final m in e.moods) {
      moodCounts[m] = (moodCounts[m] ?? 0) + 1;
    }
  }
  final topSymptoms = symptomCounts.entries.toList()
    ..sort((a, b) {
      final byCount = b.value.compareTo(a.value);
      return byCount != 0 ? byCount : a.key.index.compareTo(b.key.index);
    });
  final topMoods = moodCounts.entries.toList()
    ..sort((a, b) {
      final byCount = b.value.compareTo(a.value);
      return byCount != 0 ? byCount : a.key.index.compareTo(b.key.index);
    });
  final limitedSymptoms = topSymptoms.take(5).toList();
  final limitedMoods = topMoods.take(5).toList();
  return (
    topSymptoms: limitedSymptoms,
    topMoods: limitedMoods,
    maxSymptomCount: limitedSymptoms.isEmpty ? 1 : limitedSymptoms.first.value,
    maxMoodCount: limitedMoods.isEmpty ? 1 : limitedMoods.first.value,
  );
});

final coupleInteractionsProvider = StreamProvider<List<CoupleInteraction>>((ref) {
  final id = ref.watch(
    activeProfileIdProvider.select((a) => a.unwrapPrevious().valueOrNull),
  );
  if (id == null) return Stream.value(const <CoupleInteraction>[]);
  return ref.watch(profileRepositoryProvider).watchInteractions(id);
});

final unreadCoupleInteractionsCountProvider = Provider<int>((ref) {
  final interactions =
      ref.watch(coupleInteractionsProvider).unwrapPrevious().valueOrNull ??
          const <CoupleInteraction>[];
  final uid = ref.watch(
    authStateProvider.select((a) => a.unwrapPrevious().valueOrNull?.uid),
  );
  if (uid == null) return 0;
  return interactions.where((i) => !i.isRead && i.senderUid != uid).length;
});
