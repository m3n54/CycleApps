import 'dart:ui' as ui;

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:siklus/app.dart';
import 'package:siklus/data/app_updater_service.dart';
import 'package:siklus/data/day_repository.dart';
import 'package:siklus/domain/app_error.dart';
import 'package:siklus/domain/avatar_config.dart';
import 'package:siklus/domain/cycle_mascot.dart';
import 'package:siklus/domain/cycle_phase.dart';
import 'package:siklus/domain/cycle_predictor.dart';
import 'package:siklus/domain/cycle_profile.dart';
import 'package:siklus/domain/day_entry.dart';
import 'package:siklus/domain/personal_care_advisor.dart';
import 'package:siklus/features/avatar_studio/avatar_studio_screen.dart';
import 'package:siklus/features/common/widgets/clay_avatar/clay_avatar_painter.dart';
import 'package:siklus/features/common/widgets/cycle_logo.dart';
import 'package:siklus/features/couple/widgets/couple_profile_edit_dialog.dart';
import 'package:siklus/features/home/home_screen.dart';
import 'package:siklus/features/home/widgets/phase_card.dart';
import 'package:siklus/features/log/day_log_screen.dart';
import 'package:siklus/state/providers.dart';
import 'package:siklus/theme/cycle_theme.dart';

class _ForceUpdateFakeService implements AppUpdaterService {
  _ForceUpdateFakeService({required this.release});

  final AppReleaseInfo release;

  @override
  bool get isAvailable => true;

  @override
  AppReleaseInfo? get latestReleaseInfo => release;

  @override
  Future<String> readCurrentVersion() async => '1.1.1';

  @override
  Future<int?> readCurrentPatchNumber() async => null;

  @override
  Future<int?> readNextPatchNumber() async => null;

  @override
  Future<UpdateStatus> checkForUpdate({bool forceServer = false}) async =>
      UpdateStatus.outdated;

  @override
  Future<void> downloadUpdate({void Function(int progress)? onProgress}) async {
    throw Exception('simulated network failure');
  }
}

Future<ui.Image> _renderAvatarImage(
  AvatarConfig config, {
  MascotMoodState mood = MascotMoodState.sparklingHappy,
  bool isDark = false,
  int size = 136,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(
    recorder,
    Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
  );
  ClayAvatarPainter(
    config: config,
    mood: mood,
    isDark: isDark,
  ).paint(canvas, Size.square(size.toDouble()));
  final picture = recorder.endRecording();
  final image = await picture.toImage(size, size);
  picture.dispose();
  return image;
}

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  group('P0-1 & P1-4: DayLogScreen AsyncError guard & Partner read-only RBAC', () {
    testWidgets('blocks Save and shows retry when in-window dayEntriesProvider fails', (tester) async {
      final today = DateTime(2026, 10, 15);
      final user = MockUser(uid: 'u_owner', email: 'owner@siklus.test');
      const profile = CycleProfile(
        id: 'p1',
        name: 'Sari',
        ownerUid: 'u_owner',
        memberUids: ['u_owner'],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            todayProvider.overrideWithValue(today),
            authStateProvider.overrideWith((ref) => Stream.value(user)),
            activeProfileIdProvider.overrideWith((ref) => Stream.value('p1')),
            activeProfileProvider.overrideWith((ref) => Stream.value(profile)),
            dayEntriesProvider.overrideWith(
              (ref) => Stream<List<DayEntry>>.error(Exception('offline')),
            ),
          ],
          child: MaterialApp(
            theme: CycleTheme.lightTheme,
            home: DayLogScreen(date: today),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Coba Lagi'), findsOneWidget);
      final saveBtn = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Simpan Catatan'),
      );
      expect(saveBtn.onPressed, isNull);
    });

    testWidgets('Partner opens DayLogScreen in read-only mode with banner and no Save button', (tester) async {
      final today = DateTime(2026, 10, 15);
      final user = MockUser(uid: 'u_partner', email: 'partner@siklus.test');
      const profile = CycleProfile(
        id: 'p1',
        name: 'Sari',
        partnerName: 'Budi',
        ownerUid: 'u_owner',
        memberUids: ['u_owner', 'u_partner'],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            todayProvider.overrideWithValue(today),
            authStateProvider.overrideWith((ref) => Stream.value(user)),
            activeProfileIdProvider.overrideWith((ref) => Stream.value('p1')),
            activeProfileProvider.overrideWith((ref) => Stream.value(profile)),
            dayEntriesProvider.overrideWith(
              (ref) => Stream.value([
                const DayEntry(
                  date: '2026-10-15',
                  flow: FlowLevel.medium,
                  symptoms: {Symptom.cramps},
                  note: 'Catatan Sari',
                ),
              ]),
            ),
          ],
          child: MaterialApp(
            theme: CycleTheme.lightTheme,
            home: DayLogScreen(date: today),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Mode Pasangan'), findsOneWidget);
      expect(find.text('Simpan Catatan'), findsNothing);
      expect(find.text('Catatan Sari'), findsOneWidget);
    });
  });

  group('P1-3: Offline-safe DayRepository.setSelfCareMission & Unicode note truncation', () {
    test('setSelfCareMission toggles missions idempotently and saveDay preserves surrogate pairs', () async {
      final db = FakeFirebaseFirestore();
      final repo = DayRepository(db);

      await repo.setSelfCareMission(
        profileId: 'p1',
        date: '2026-10-15',
        missionId: 'warm_compress',
        completed: true,
        uid: 'u1',
      );
      var doc = await db.doc('profiles/p1/days/2026-10-15').get();
      expect(doc.data()?['selfCareCompleted'], ['warm_compress']);

      await repo.setSelfCareMission(
        profileId: 'p1',
        date: '2026-10-15',
        missionId: 'warm_compress',
        completed: false,
        uid: 'u1',
      );
      doc = await db.doc('profiles/p1/days/2026-10-15').get();
      expect(doc.data()?['selfCareCompleted'], isEmpty);

      // Unicode emoji note longer than 2000 code points should truncate cleanly without lone surrogates
      final longEmojiNote = '🌸' * 2050;
      await repo.saveDay(
        profileId: 'p1',
        entry: DayEntry(
          date: '2026-10-16',
          flow: FlowLevel.light,
          note: longEmojiNote,
        ),
        uid: 'u1',
      );
      final savedNote =
          (await db.doc('profiles/p1/days/2026-10-16').get()).data()?['note']
              as String;
      expect(savedNote.runes.length, 2000);
      expect(savedNote.endsWith('🌸'), isTrue);
    });
  });

  group('P1-5: Unbypassable ForceUpdateBarrier in SiklusApp', () {
    testWidgets('renders ForceUpdateBarrier with PopScope(canPop: false) even after download error', (tester) async {
      final fakeUpdater = _ForceUpdateFakeService(
        release: const AppReleaseInfo(
          versionCode: 99,
          versionName: '2.0.0',
          releaseNotes: 'Pembaruan keamanan kritis.',
          downloadUrl:
              'https://github.com/m3n54/CycleApps/releases/download/v2.0.0/app.apk',
          sha256:
              '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef',
          forceUpdate: true,
        ),
      );
      final auth = MockFirebaseAuth(signedIn: false);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseAuthProvider.overrideWithValue(auth),
            appUpdaterServiceProvider.overrideWithValue(fakeUpdater),
          ],
          child: const SiklusApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('forceUpdateBarrier')), findsOneWidget);
      expect(find.textContaining('Pembaruan Wajib v2.0.0'), findsOneWidget);

      // Even if download fails, barrier stays locked with retry button
      await tester.tap(find.byKey(const Key('forceUpdateActionBtn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('forceUpdateBarrier')), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);
    });
  });

  group('P1-7: Empty-state HomeScreen does not falsely show Luteal phase', () {
    testWidgets('displays welcoming empty PhaseCard when no cycle logs exist', (tester) async {
      final today = DateTime(2026, 10, 15);
      final user = MockUser(uid: 'u1', email: 'sari@siklus.test');
      const profile = CycleProfile(
        id: 'p1',
        name: 'Sari',
        ownerUid: 'u1',
        memberUids: ['u1'],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            todayProvider.overrideWithValue(today),
            authStateProvider.overrideWith((ref) => Stream.value(user)),
            activeProfileIdProvider.overrideWith((ref) => Stream.value('p1')),
            activeProfileProvider.overrideWith((ref) => Stream.value(profile)),
            dayEntriesProvider.overrideWith((ref) => Stream.value(const [])),
            coupleInteractionsProvider.overrideWith((ref) => Stream.value(const [])),
          ],
          child: MaterialApp(
            theme: CycleTheme.lightTheme,
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PhaseCard), findsOneWidget);
      expect(find.text('Fase Luteal'), findsNothing);
      expect(find.textContaining('Siap Mencatat Siklus'), findsOneWidget);
    });
  });

  group('P1-10, P1-11 & Domain logic hardening', () {
    test('CyclePredictor excludes ongoing 2-day period from avgPeriodLength and clamps short cycles', () {
      final today = DateTime(2026, 10, 15);
      final entries = <DayEntry>[
        // Completed 6-day period
        for (var d = 1; d <= 6; d++)
          DayEntry(date: '2026-09-${d.toString().padLeft(2, '0')}', flow: FlowLevel.medium),
        // Ongoing 2-day period ending yesterday (2026-10-14)
        const DayEntry(date: '2026-10-13', flow: FlowLevel.light),
        const DayEntry(date: '2026-10-14', flow: FlowLevel.medium),
      ];

      final pred = CyclePredictor.predict(entries: entries, today: today);
      expect(pred.avgPeriodLength, 6);

      // Short cycle prediction (< 21 days) never produces inverted fertile window
      final shortPred = CyclePredictor.predict(
        entries: const [DayEntry(date: '2026-10-01', flow: FlowLevel.medium)],
        today: today,
        defaultCycleLength: 18,
        defaultPeriodLength: 5,
      );
      expect(shortPred.fertileStart, isNotNull);
      expect(shortPred.fertileEnd, isNotNull);
      expect(
        shortPred.fertileStart!.isAfter(shortPred.fertileEnd!),
        isFalse,
      );
    });

    test('PersonalCareAdvisor supports third-person Partner mode and suppresses positive greeting on heavy symptoms', () {
      final partnerExplanation = PersonalCareAdvisor.explainToday(
        phase: CyclePhase.menstrual,
        todayEntry: const DayEntry(
          date: '2026-10-15',
          symptoms: {Symptom.cramps},
        ),
        isPartner: true,
        ownerName: 'Sari',
      );
      expect(partnerExplanation, isNotNull);
      expect(partnerExplanation!.title, contains('Sari'));
      expect(
        partnerExplanation.whyItHappens.toLowerCase(),
        isNot(contains('tubuhmu')),
      );

      final mixedGreeting = PersonalCareAdvisor.contextualGreeting(
        profileName: 'Sari',
        phase: CyclePhase.follicular,
        todayEntry: const DayEntry(
          date: '2026-10-15',
          moods: {Mood.happy},
          symptoms: {Symptom.cramps},
        ),
      );
      expect(mixedGreeting.headline, isNot(contains('Cerah')));
    });

    test('CycleMascotAdvisor responds to physical symptoms and interpolates custom mascot name', () {
      for (final symptom in const [
        Symptom.headache,
        Symptom.nausea,
        Symptom.bloating,
        Symptom.breastTenderness,
      ]) {
        final mood = CycleMascotAdvisor.resolveMoodState(
          phase: CyclePhase.follicular,
          todayEntry: DayEntry(date: '2026-10-15', symptoms: {symptom}),
        );
        expect(mood, MascotMoodState.comfyRest);
      }

      final messages = CycleMascotAdvisor.bubbleMessages(
        character: MascotCharacter.twinBraids,
        state: MascotMoodState.cravingPouty,
        isPartner: false,
        partnerName: 'Budi',
        customMascotName: 'Mochi',
        voiceStyle: MascotVoiceStyle.sweetRomantic,
      );
      expect(messages.any((m) => m.contains('Mochi')), isTrue);
    });

    test('appErrorMessage formats FirebaseAuthException and Firestore codes cleanly', () {
      expect(
        appErrorMessage(FirebaseAuthException(code: 'wrong-password')),
        contains('Email atau password'),
      );
      expect(
        appErrorMessage(
          FirebaseException(plugin: 'cloud_firestore', code: 'unauthenticated'),
        ),
        contains('Sesi'),
      );
      expect(
        appErrorMessage(
          FirebaseException(plugin: 'cloud_firestore', code: 'aborted'),
        ),
        contains('dibatalkan'),
      );
    });
  });

  group('P1-14, P1-15 & Spec §7.3 Visual Render Verification', () {
    testWidgets('CycleLogo renders with zero exceptions and handles tight size cleanly', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: Column(
                children: [
                  CycleLogo(size: 80),
                  CycleLogo(size: 0),
                ],
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });

    test('tinyEarrings renders visible pixels on longFlow avatar (not occluded by hair)', () async {
      final base = AvatarConfig.fromFemalePreset(MascotCharacter.peachBob)
          .copyWith(
        hairStyle: AvatarHairStyle.longFlow,
        accessory: AvatarAccessory.none,
      );
      final withEarrings = base.copyWith(accessory: AvatarAccessory.tinyEarrings);

      final imgBase = await _renderAvatarImage(base);
      final imgEar = await _renderAvatarImage(withEarrings);
      final bytesBase = (await imgBase.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      final bytesEar = (await imgEar.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      imgBase.dispose();
      imgEar.dispose();

      var changedPixels = 0;
      for (var i = 0; i < bytesBase.lengthInBytes; i += 4) {
        if (bytesBase.getUint8(i) != bytesEar.getUint8(i) ||
            bytesBase.getUint8(i + 1) != bytesEar.getUint8(i + 1) ||
            bytesBase.getUint8(i + 2) != bytesEar.getUint8(i + 2)) {
          changedPixels++;
        }
      }
      expect(changedPixels, greaterThan(20));
    });

    test('all 8 female/male presets render cleanly across 4 moods in Light and Dark themes', () async {
      final presets = <AvatarConfig>[
        for (final c in MascotCharacter.values) AvatarConfig.fromFemalePreset(c),
        for (final p in PartnerAvatar.values) AvatarConfig.fromMalePreset(p),
      ];
      expect(presets.length, 8);

      for (final preset in presets) {
        for (final mood in MascotMoodState.values) {
          for (final isDark in const [false, true]) {
            final img = await _renderAvatarImage(
              preset,
              mood: mood,
              isDark: isDark,
              size: 64,
            );
            expect(img.width, 64);
            expect(img.height, 64);
            img.dispose();
          }
        }
      }
    });

    testWidgets('AvatarStudioScreen handles landscape layout, 2.0x text scale, and Randomize Undo without overflow', (tester) async {
      final db = FakeFirebaseFirestore();
      const profile = CycleProfile(
        id: 'p1',
        name: 'Sari',
        ownerUid: 'u1',
        memberUids: ['u1'],
      );

      // Landscape 844x390
      tester.view.physicalSize = const Size(844, 390);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [firestoreProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: CycleTheme.lightTheme,
            home: const AvatarStudioScreen(profile: profile),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Portrait 360x640 with 2.0x textScaler
      tester.view.physicalSize = const Size(360, 640);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [firestoreProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: CycleTheme.darkTheme,
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 640),
                textScaler: TextScaler.linear(2.0),
              ),
              child: const AvatarStudioScreen(profile: profile),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Randomize shows Undo SnackBar
      await tester.tap(find.byKey(const Key('randomizeAvatarBtn')));
      await tester.pumpAndSettle();
      expect(find.text('Urungkan'), findsOneWidget);
    });
  });

  group('P2: CoupleProfileEditDialog enforces owner-only name RBAC for Partner', () {
    testWidgets('Partner cannot edit owner name and save sends partnerName only', (tester) async {
      final db = FakeFirebaseFirestore();
      await db.doc('profiles/p1').set({
        'ownerUid': 'u_owner',
        'memberUids': ['u_owner', 'u_partner'],
        'name': 'Sari',
        'partnerName': 'Budi',
      });
      final partnerUser = MockUser(uid: 'u_partner', email: 'budi@siklus.test');
      const profile = CycleProfile(
        id: 'p1',
        name: 'Sari',
        partnerName: 'Budi',
        ownerUid: 'u_owner',
        memberUids: ['u_owner', 'u_partner'],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firestoreProvider.overrideWithValue(db),
            todayProvider.overrideWithValue(DateTime(2026, 10, 15)),
            authStateProvider.overrideWith((ref) => Stream.value(partnerUser)),
            activeProfileProvider.overrideWith((ref) => Stream.value(profile)),
          ],
          child: MaterialApp(
            theme: CycleTheme.lightTheme,
            home: const Scaffold(
              body: CoupleProfileEditDialog(profile: profile),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final ownerField = tester.widget<TextField>(
        find.byKey(const Key('profileNameInput')),
      );
      expect(ownerField.enabled, isFalse);
      expect(ownerField.readOnly, isTrue);

      await tester.enterText(find.byKey(const Key('partnerNameInput')), 'Mas Budi');
      await tester.tap(find.byKey(const Key('saveCoupleMetadataBtn')));
      await tester.pumpAndSettle();

      final updated = (await db.doc('profiles/p1').get()).data()!;
      expect(updated['name'], 'Sari');
      expect(updated['partnerName'], 'Mas Budi');
    });
  });
}
