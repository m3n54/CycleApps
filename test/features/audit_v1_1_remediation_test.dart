import 'dart:async';
import 'dart:ui' as ui;

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/data/app_updater_service.dart';
import 'package:siklus/data/day_repository.dart';
import 'package:siklus/data/profile_repository.dart';
import 'package:siklus/domain/avatar_config.dart';
import 'package:siklus/domain/couple_interaction.dart';
import 'package:siklus/domain/cycle_mascot.dart';
import 'package:siklus/domain/cycle_phase.dart';
import 'package:siklus/domain/cycle_profile.dart';
import 'package:siklus/domain/day_entry.dart';
import 'package:siklus/features/avatar_studio/avatar_studio_screen.dart';
import 'package:siklus/features/common/widgets/clay_avatar/clay_avatar_painter.dart';
import 'package:siklus/features/common/widgets/clay_avatar/clay_avatar_view.dart';
import 'package:siklus/features/couple/couple_space_screen.dart';
import 'package:siklus/features/couple/widgets/add_custom_sticker_dialog.dart';
import 'package:siklus/features/couple/widgets/care_sticker_tray.dart';
import 'package:siklus/features/couple/widgets/couple_profile_edit_dialog.dart';
import 'package:siklus/features/home/widgets/today_summary_card.dart';
import 'package:siklus/features/log/day_log_screen.dart';
import 'package:siklus/state/providers.dart';
import 'package:siklus/theme/cycle_theme.dart';

class _BlurDetectingCanvas implements Canvas {
  _BlurDetectingCanvas(this._inner);

  final Canvas _inner;
  int blurDraws = 0;

  void _check(Paint paint) {
    if (paint.maskFilter != null) {
      blurDraws++;
    }
  }

  @override
  void save() => _inner.save();

  @override
  void restore() => _inner.restore();

  @override
  void translate(double dx, double dy) => _inner.translate(dx, dy);

  @override
  void rotate(double radians) => _inner.rotate(radians);

  @override
  void scale(double sx, [double? sy]) => _inner.scale(sx, sy);

  @override
  void clipPath(Path path, {bool doAntiAlias = true}) =>
      _inner.clipPath(path, doAntiAlias: doAntiAlias);

  @override
  void clipRRect(RRect rrect, {bool doAntiAlias = true}) =>
      _inner.clipRRect(rrect, doAntiAlias: doAntiAlias);

  @override
  void clipRect(
    Rect rect, {
    ui.ClipOp clipOp = ui.ClipOp.intersect,
    bool doAntiAlias = true,
  }) =>
      _inner.clipRect(rect, clipOp: clipOp, doAntiAlias: doAntiAlias);

  @override
  void drawCircle(Offset c, double radius, Paint paint) {
    _check(paint);
    _inner.drawCircle(c, radius, paint);
  }

  @override
  void drawRRect(RRect rrect, Paint paint) {
    _check(paint);
    _inner.drawRRect(rrect, paint);
  }

  @override
  void drawPath(Path path, Paint paint) {
    _check(paint);
    _inner.drawPath(path, paint);
  }

  @override
  void drawOval(Rect rect, Paint paint) {
    _check(paint);
    _inner.drawOval(rect, paint);
  }

  @override
  void drawRect(Rect rect, Paint paint) {
    _check(paint);
    _inner.drawRect(rect, paint);
  }

  @override
  void drawLine(Offset p1, Offset p2, Paint paint) {
    _check(paint);
    _inner.drawLine(p1, p2, paint);
  }

  @override
  void drawArc(
    Rect rect,
    double startAngle,
    double sweepAngle,
    bool useCenter,
    Paint paint,
  ) {
    _check(paint);
    _inner.drawArc(rect, startAngle, sweepAngle, useCenter, paint);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => _inner.noSuchMethod(invocation);
}

class _ThrowingFetchDayRepository extends DayRepository {
  _ThrowingFetchDayRepository(super.db);

  @override
  Future<DayEntry?> fetchDay({
    required String profileId,
    required String date,
  }) async {
    throw FirebaseException(
      plugin: 'cloud_firestore',
      code: 'unavailable',
      message: 'offline',
    );
  }
}

class _DelayedSendProfileRepository extends ProfileRepository {
  _DelayedSendProfileRepository(super.db, this.completer);

  final Completer<String> completer;

  @override
  Future<String> sendInteraction({
    required String profileId,
    required String senderUid,
    required String senderName,
    required String emoji,
    required String text,
    String? customNote,
    DateTime? now,
  }) =>
      completer.future;
}

class _CountingWatchProfileRepository extends ProfileRepository {
  _CountingWatchProfileRepository(super.db);

  int watchActiveProfileIdCalls = 0;

  @override
  Stream<String?> watchActiveProfileId(String uid) {
    watchActiveProfileIdCalls++;
    return Stream.value('p1');
  }
}

void main() {
  group('P0-1: Impeller-safe zero-MaskFilter ClayAvatarPainter & Studio grid', () {
    test('ClayAvatarPainter emits 0 MaskFilter.blur draws across all accessories, styles, moods, blinks, and sizes', () {
      final configs = <AvatarConfig>[
        for (final acc in AvatarAccessory.values)
          AvatarConfig.fromFemalePreset(MascotCharacter.twinBraids).copyWith(
            outfitStyle: AvatarOutfitStyle.cozyHoodie,
            faceDetail: AvatarFaceDetail.rosyBlush,
            accessory: acc,
          ),
        for (final style in AvatarHairStyle.values)
          AvatarConfig(
            gender: style.gender,
            basePreset: 'test',
            skinTone: AvatarSkinTone.peachWarm,
            hairStyle: style,
            hairColor: AvatarHairColor.espresso,
            outfitStyle: AvatarOutfitStyle.cardigan,
            outfitColor: AvatarOutfitColor.lavender,
            faceDetail: style.gender == AvatarGender.male
                ? AvatarFaceDetail.lightStubble
                : AvatarFaceDetail.cuteFreckles,
            accessory: AvatarAccessory.headband,
            backdrop: AvatarBackdrop.blushPink,
          ),
        for (final outfit in AvatarOutfitStyle.values)
          AvatarConfig.fromMalePreset(PartnerAvatar.beanieChill).copyWith(
            outfitStyle: outfit,
            accessory: AvatarAccessory.squareGlasses,
          ),
      ];

      for (final size in const [136.0, 44.0, 22.0]) {
        for (final cfg in configs) {
          for (final blink in const [0.0, 1.0]) {
            final rec = ui.PictureRecorder();
            final canvas = _BlurDetectingCanvas(
              Canvas(rec, Rect.fromLTWH(0, 0, size, size)),
            );
            ClayAvatarPainter(
              config: cfg,
              mood: MascotMoodState.sparklingHappy,
              blinkProgress: blink,
            ).paint(canvas, Size.square(size));
            rec.endRecording().dispose();
            expect(
              canvas.blurDraws,
              0,
              reason:
                  'MaskFilter.blur found for ${cfg.hairStyle}/${cfg.outfitStyle}/${cfg.accessory} @ size=$size blink=$blink',
            );
          }
        }
      }
    });

    testWidgets('ClayAvatarView skips RepaintBoundary on static thumbnails (44px) and BoxShadow on tiny (22px) icons', (tester) async {
      final cfg = AvatarConfig.fromFemalePreset(MascotCharacter.peachBob);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                ClayAvatarView(key: const Key('thumb44'), config: cfg, size: 44),
                ClayAvatarView(key: const Key('tiny22'), config: cfg, size: 22),
                ClayAvatarView(
                  key: const Key('hero136'),
                  config: cfg,
                  size: 136,
                  enableBlink: true,
                ),
              ],
            ),
          ),
        ),
      );

      expect(
        find.descendant(
          of: find.byKey(const Key('thumb44')),
          matching: find.byType(RepaintBoundary),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('hero136')),
          matching: find.byType(RepaintBoundary),
        ),
        findsOneWidget,
      );

      final tinyContainer = tester.widget<Container>(
        find
            .descendant(
              of: find.byKey(const Key('tiny22')),
              matching: find.byType(Container),
            )
            .first,
      );
      final tinyDeco = tinyContainer.decoration as BoxDecoration;
      expect(tinyDeco.boxShadow ?? const [], isEmpty);
    });

    testWidgets('AvatarStudioScreen Aksesoris tab uses lazy GridView.builder and keeps thumbnail moods constant', (tester) async {
      final db = FakeFirebaseFirestore();
      final profile = CycleProfile(
        id: 'p1',
        ownerUid: 'u1',
        memberUids: const ['u1'],
        name: 'Sari',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [firestoreProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: CycleTheme.lightTheme,
            home: AvatarStudioScreen(profile: profile),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Aksesoris tab
      final accTab = find.byKey(const Key('studioCategory_accessory'));
      await tester.ensureVisible(accTab);
      await tester.tap(accTab);
      await tester.pumpAndSettle();

      // Expect lazy GridView (SliverGrid) rather than eager Wrap for the 7 option cards
      expect(find.byType(GridView), findsOneWidget);

      // Change mood preview to comfyRest -> hero updates, thumbnails stay sparklingHappy
      await tester.tap(find.byKey(const Key('previewMood_comfyRest')));
      await tester.pumpAndSettle();

      final thumbAvatars = tester
          .widgetList<ClayAvatarView>(find.byType(ClayAvatarView))
          .where((v) => v.size == 44)
          .toList();
      expect(thumbAvatars, isNotEmpty);
      for (final thumb in thumbAvatars) {
        expect(thumb.mood, MascotMoodState.sparklingHappy);
      }
    });
  });

  group('P0-2: DayLogScreen prevents wiping historical (>550d) entry on fetch failure', () {
    testWidgets('shows Retry error state and disables Save when fetchDay throws', (tester) async {
      final db = FakeFirebaseFirestore();
      final mockUser = MockUser(uid: 'u1', email: 'u1@test.com');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firestoreProvider.overrideWithValue(db),
            dayRepositoryProvider.overrideWithValue(_ThrowingFetchDayRepository(db)),
            authStateProvider.overrideWith((_) => Stream.value(mockUser)),
            activeProfileIdProvider.overrideWith((_) => Stream.value('p1')),
            todayProvider.overrideWithValue(DateTime(2026, 12, 28)),
          ],
          child: MaterialApp(
            theme: CycleTheme.lightTheme,
            home: DayLogScreen(date: DateTime(2020, 5, 1)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('dayLogRetryBtn')), findsOneWidget);
      final saveBtn = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Simpan Catatan'),
      );
      expect(saveBtn.onPressed, isNull);
    });
  });

  group('P1-1 & P1-7: CareStickerTray enabled custom InputChip & safe unmount', () {
    testWidgets('custom care sticker InputChip has non-null onPressed and survives unmount mid-send', (tester) async {
      final db = FakeFirebaseFirestore();
      final completer = Completer<String>();
      final mockUser = MockUser(uid: 'u1', email: 'u1@test.com');
      final mockAuth = MockFirebaseAuth(signedIn: true, mockUser: mockUser);
      final profile = CycleProfile(
        id: 'p1',
        ownerUid: 'u1',
        memberUids: const ['u1', 'u2'],
        name: 'Sari',
        partnerName: 'Budi',
        customStickers: const [
          CustomCoupleSticker(
            id: 'custom_1',
            emoji: '🍓',
            text: 'Bawain stroberi ya',
            isReply: false,
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseAuthProvider.overrideWithValue(mockAuth),
            firestoreProvider.overrideWithValue(db),
            profileRepositoryProvider.overrideWithValue(
              _DelayedSendProfileRepository(db, completer),
            ),
            authStateProvider.overrideWith((_) => Stream.value(mockUser)),
          ],
          child: MaterialApp(
            theme: CycleTheme.lightTheme,
            home: Scaffold(body: CareStickerTray(profile: profile)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final customChip = tester.widget<InputChip>(
        find.descendant(
          of: find.byKey(const Key('sticker_chip_custom_1')),
          matching: find.byType(InputChip),
        ),
      );
      expect(customChip.onPressed, isNotNull);

      // Tap custom sticker to start in-flight send, then unmount before completion
      await tester.tap(find.byKey(const Key('sticker_chip_custom_1')));
      await tester.pump();

      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      completer.complete('i_1');
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });

  group('P1-4: OTA URL allowlist blocks multi-tenant GitHub CDN hosts & path traversal', () {
    test('rejects objects.githubusercontent.com, release-assets.githubusercontent.com, userinfo, and traversal', () {
      const blockedUrls = [
        'https://objects.githubusercontent.com/github-production-release-asset/evil.apk',
        'https://release-assets.githubusercontent.com/attacker/evil.apk',
        'https://firebasestorage.googleapis.com/v0/b/cycleapps-nata.evil.com/o/app.apk',
        'https://user:pass@github.com/m3n54/CycleApps/releases/download/v1.1.0/app.apk',
        'https://github.com/m3n54/CycleApps/releases/download/v1.1.0/../../attacker/evil.apk',
        'https://github.com/m3n54/CycleApps/releases/download/v1.1.0/%2e%2e/evil.apk',
      ];
      for (final url in blockedUrls) {
        expect(
          AppReleaseInfo.isTrustedOtaUrl(url),
          isFalse,
          reason: 'Expected URL to be rejected: $url',
        );
      }

      expect(
        AppReleaseInfo.isTrustedOtaUrl(
          'https://github.com/m3n54/CycleApps/releases/download/v1.1.0/app-release.apk',
        ),
        isTrue,
      );
      expect(
        AppReleaseInfo.isTrustedOtaUrl(
          'https://firebasestorage.googleapis.com/v0/b/cycleapps-nata.firebasestorage.app/o/releases%2Fapp.apk',
        ),
        isTrue,
      );
    });
  });

  group('P1-6: Dark Mode WCAG AA contrast', () {
    testWidgets('CycleColors.adaptiveForPhase returns readable light lavender for ovulation in Dark Mode', (tester) async {
      late Color darkOvulation;
      await tester.pumpWidget(
        MaterialApp(
          theme: CycleTheme.darkTheme,
          home: Builder(
            builder: (context) {
              darkOvulation = CycleColors.adaptiveForPhase(
                context,
                CyclePhase.ovulation,
              );
              return const SizedBox();
            },
          ),
        ),
      );
      expect(darkOvulation, CycleColors.accentDark);
    });

    testWidgets('Dark Mode primary FilledButtons render white foreground over CycleColors.primary', (tester) async {
      final db = FakeFirebaseFirestore();
      final mockUser = MockUser(uid: 'u1', email: 'u1@test.com');
      final profile = CycleProfile(
        id: 'p1',
        ownerUid: 'u1',
        memberUids: const ['u1'],
        name: 'Sari',
      );

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('couple_space_scope'),
          overrides: [
            firestoreProvider.overrideWithValue(db),
            authStateProvider.overrideWith((_) => Stream.value(mockUser)),
            activeProfileProvider.overrideWith((_) => Stream.value(profile)),
          ],
          child: MaterialApp(
            theme: CycleTheme.darkTheme,
            home: const CoupleSpaceScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final createInviteBtn = tester.widget<FilledButton>(
        find.byKey(const Key('createInviteBtn')),
      );
      expect(
        createInviteBtn.style?.foregroundColor?.resolve({}),
        Colors.white,
      );

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('add_sticker_scope'),
          overrides: [
            firestoreProvider.overrideWithValue(db),
            authStateProvider.overrideWith((_) => Stream.value(mockUser)),
            activeProfileProvider.overrideWith((_) => Stream.value(profile)),
          ],
          child: MaterialApp(
            theme: CycleTheme.darkTheme,
            home: Scaffold(
              body: AddCustomStickerDialog(profileId: profile.id),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final saveStickerBtn = tester.widget<FilledButton>(
        find.byKey(const Key('saveCustomStickerBtn')),
      );
      expect(saveStickerBtn.style?.foregroundColor?.resolve({}), Colors.white);

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('edit_profile_scope'),
          overrides: [
            firestoreProvider.overrideWithValue(db),
            authStateProvider.overrideWith((_) => Stream.value(mockUser)),
            todayProvider.overrideWithValue(DateTime(2026, 12, 28)),
          ],
          child: MaterialApp(
            theme: CycleTheme.darkTheme,
            home: Scaffold(body: CoupleProfileEditDialog(profile: profile)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final saveMetaBtn = tester.widget<FilledButton>(
        find.byKey(const Key('saveCoupleMetadataBtn')),
      );
      expect(saveMetaBtn.style?.foregroundColor?.resolve({}), Colors.white);
    });
  });

  group('P1-9: providers.dart avoids cascading re-subscriptions on same-uid auth refresh', () {
    test('activeProfileIdProvider does not re-subscribe when auth emits same uid twice', () async {
      final db = FakeFirebaseFirestore();
      final repo = _CountingWatchProfileRepository(db);
      final authStream = StreamController<User?>();
      final container = ProviderContainer(
        overrides: [
          firestoreProvider.overrideWithValue(db),
          profileRepositoryProvider.overrideWithValue(repo),
          authStateProvider.overrideWith((_) => authStream.stream),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await authStream.close();
      });

      final sub = container.listen(activeProfileIdProvider, (_, _) {});
      addTearDown(sub.close);

      authStream.add(MockUser(uid: 'u1', email: 'u1@test.com'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(repo.watchActiveProfileIdCalls, 1);

      // Emit a second distinct User object with the same uid (token refresh)
      authStream.add(MockUser(uid: 'u1', email: 'u1@test.com'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(repo.watchActiveProfileIdCalls, 1);
    });
  });

  group('Batch 3 (P2): Diff-only Avatar Studio save, partner copy, retry, and version parity', () {
    test('updateAvatarStudio with updateMale: false preserves concurrent partner male avatar update', () async {
      final db = FakeFirebaseFirestore();
      final repo = ProfileRepository(db);
      final id = await repo.createProfile(uid: 'u1', name: 'Sari');

      final partnerSavedMale = AvatarConfig.fromMalePreset(PartnerAvatar.beanieChill)
          .copyWith(accessory: AvatarAccessory.squareGlasses);
      await repo.updateAvatarStudio(
        profileId: id,
        femaleAvatar: AvatarConfig.fromFemalePreset(MascotCharacter.peachBob),
        maleAvatar: partnerSavedMale,
        mascotCustomName: '',
        mascotVoiceStyle: MascotVoiceStyle.sweetRomantic,
        updateFemale: false,
        updateMale: true,
        updateMascotName: false,
        updateVoiceStyle: false,
      );

      final ownerUpdatedFemale = AvatarConfig.fromFemalePreset(MascotCharacter.lilacWave)
          .copyWith(accessory: AvatarAccessory.hairRibbon);
      await repo.updateAvatarStudio(
        profileId: id,
        femaleAvatar: ownerUpdatedFemale,
        maleAvatar: AvatarConfig.fromMalePreset(PartnerAvatar.skyBangs),
        mascotCustomName: '',
        mascotVoiceStyle: MascotVoiceStyle.sweetRomantic,
        updateFemale: true,
        updateMale: false,
        updateMascotName: false,
        updateVoiceStyle: false,
      );

      final loaded = await repo.watchProfile(id).first;
      expect(loaded!.resolvedFemaleAvatar, ownerUpdatedFemale);
      expect(loaded.resolvedMaleAvatar, partnerSavedMale);
    });

    testWidgets('TodaySummaryCard adapts empty-state copy for partner role', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: CycleTheme.lightTheme,
          home: const Scaffold(
            body: TodaySummaryCard(
              entry: null,
              isPartner: true,
              ownerName: 'Sari',
            ),
          ),
        ),
      );
      expect(find.text('Sari belum mencatat kondisi hari ini.'), findsOneWidget);
      expect(find.textContaining('kondisi tubuh Anda'), findsNothing);
    });

    testWidgets('CoupleSpaceScreen error state provides a Retry button', (tester) async {
      final db = FakeFirebaseFirestore();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firestoreProvider.overrideWithValue(db),
            activeProfileProvider.overrideWith(
              (_) => Stream<CycleProfile?>.error(Exception('offline')),
            ),
          ],
          child: MaterialApp(
            theme: CycleTheme.lightTheme,
            home: const CoupleSpaceScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('coupleSpaceRetryBtn')), findsOneWidget);
    });

    test('runtime app version constants match bumped release 1.1.1+9', () {
      expect(kAppVersion, '1.1.1');
      expect(kAppVersionCode, 9);
    });
  });
}
