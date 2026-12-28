import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:ota_update/ota_update.dart';
import 'package:siklus/data/app_updater_service.dart';
import 'package:siklus/domain/cycle_predictor.dart';
import 'package:siklus/domain/cycle_profile.dart';
import 'package:siklus/domain/day_entry.dart';
import 'package:siklus/features/auth/auth_gate.dart';
import 'package:siklus/features/common/widgets/clay_avatar/clay_avatar_view.dart';
import 'package:siklus/features/home/home_shell.dart';
import 'package:siklus/features/log/day_log_screen.dart';
import 'package:siklus/features/onboarding/onboarding_screen.dart';
import 'package:siklus/features/settings/settings_screen.dart';
import 'package:siklus/state/providers.dart';
import 'package:siklus/state/update_controller.dart';
import 'package:siklus/theme/cycle_theme.dart';

const _validSha =
    '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('P0-1: DayLogScreen fetches historical log >550 days old instead of overwriting/deleting it', (tester) async {
    final db = FakeFirebaseFirestore();
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'u1', email: 'nata@test.com'),
    );
    await db.doc('users/u1').set({'activeProfileId': 'p1'});
    await db.doc('profiles/p1').set({
      'ownerUid': 'u1',
      'memberUids': ['u1'],
      'name': 'Nata',
    });
    // Historical entry older than 550 days relative to 2026-12-28
    await db.doc('profiles/p1/days/2024-01-10').set({
      'date': '2024-01-10',
      'flow': 'heavy',
      'symptoms': ['cramps'],
      'moods': ['sad'],
      'energy': 'low',
      'selfCareCompleted': ['m1'],
      'note': 'Catatan lama sangat penting',
      'updatedBy': 'u1',
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseAuthProvider.overrideWithValue(auth),
          firestoreProvider.overrideWithValue(db),
          todayProvider.overrideWithValue(DateTime(2026, 12, 28)),
        ],
        child: MaterialApp(
          theme: CycleTheme.lightTheme,
          home: DayLogScreen(date: DateTime(2024, 1, 10)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Catatan lama sangat penting'), findsOneWidget);

    await tester.tap(find.text('Simpan Catatan'));
    await tester.pumpAndSettle();

    final saved = await db.doc('profiles/p1/days/2024-01-10').get();
    expect(saved.exists, isTrue);
    expect(saved.data()?['flow'], 'heavy');
    expect(saved.data()?['note'], 'Catatan lama sangat penting');
    expect(saved.data()?['selfCareCompleted'], ['m1']);
  });

  testWidgets('P1-5: AuthGate shows retry screen on transient error and OnboardingScreen only on permission-denied', (tester) async {
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'u1', email: 'nata@test.com'),
    );

    // Transient network error must NOT drop user into OnboardingScreen
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(auth.currentUser)),
          activeProfileIdProvider.overrideWith((ref) => Stream.value('p1')),
          activeProfileProvider.overrideWith(
            (ref) => Stream<CycleProfile?>.error(
              FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
            ),
          ),
        ],
        child: MaterialApp(
          theme: CycleTheme.lightTheme,
          home: const AuthGate(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byKey(const Key('authGateRetryBtn')), findsOneWidget);

    // permission-denied routes revoked partner cleanly to OnboardingScreen
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('permission_denied_scope'),
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(auth.currentUser)),
          activeProfileIdProvider.overrideWith((ref) => Stream.value('p1')),
          activeProfileProvider.overrideWith(
            (ref) => Stream<CycleProfile?>.error(
              FirebaseException(
                plugin: 'cloud_firestore',
                code: 'permission-denied',
              ),
            ),
          ),
        ],
        child: MaterialApp(
          theme: CycleTheme.lightTheme,
          home: const AuthGate(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  test('P1-7: CyclePredictor excludes ongoing period from avgPeriodLength', () {
    final entries = [
      // Completed 5-day period
      const DayEntry(date: '2026-10-01', flow: FlowLevel.medium),
      const DayEntry(date: '2026-10-02', flow: FlowLevel.heavy),
      const DayEntry(date: '2026-10-03', flow: FlowLevel.medium),
      const DayEntry(date: '2026-10-04', flow: FlowLevel.light),
      const DayEntry(date: '2026-10-05', flow: FlowLevel.light),
      // Ongoing day-1 of new period today
      const DayEntry(date: '2026-10-29', flow: FlowLevel.medium),
    ];
    final pred = CyclePredictor.predict(
      entries: entries,
      today: DateTime(2026, 10, 29),
    );
    expect(pred.avgPeriodLength, 5);
  });

  test('P1-8: AppUpdateController keeps forceUpdate banner visible after download failure', () async {
    final db = FakeFirebaseFirestore();
    await db.doc('app_config/version').set({
      'versionCode': 99,
      'versionName': '2.0.0',
      'releaseNotes': 'Wajib update',
      'downloadUrl': 'https://github.com/m3n54/CycleApps/releases/download/v2.0.0/app-release.apk',
      'sha256': _validSha,
      'forceUpdate': true,
    });

    final service = CombinedAppUpdaterService(
      firestore: db,
      currentVersionCode: 6,
      platformIsAvailableOverride: true,
      otaDownloader: (url, {required destinationFilename, required sha256checksum}) =>
          Stream<OtaEvent>.error(Exception('Network dropped')),
    );

    final controller = AppUpdateController(service);
    addTearDown(controller.dispose);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(controller.state.phase, AppUpdatePhase.updateAvailable);
    await controller.downloadAndApplyPatch();
    expect(controller.state.phase, AppUpdatePhase.error);
    expect(controller.state.shouldShowBanner, isTrue);
  });

  testWidgets('P2-1 & P1-9: HomeShell dark mode & SettingsScreen long couple names render without overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final db = FakeFirebaseFirestore();
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'u1', email: 'nata@test.com'),
    );
    await db.doc('users/u1').set({'activeProfileId': 'p1'});
    await db.doc('profiles/p1').set({
      'ownerUid': 'u1',
      'memberUids': ['u1', 'u2'],
      'name': 'Nata Panjang Sekali Namanya',
      'partnerName': 'Menza Isaiah Tampubolon Panjang',
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseAuthProvider.overrideWithValue(auth),
          firestoreProvider.overrideWithValue(db),
          todayProvider.overrideWithValue(DateTime(2026, 12, 28)),
        ],
        child: MaterialApp(
          theme: CycleTheme.darkTheme,
          home: const HomeShell(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pasangan'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Pengaturan'));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.byType(ClayAvatarView), findsAtLeastNWidgets(3));
    expect(tester.takeException(), isNull);
  });
}
