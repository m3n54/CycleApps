import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/data/profile_repository.dart';
import 'package:siklus/domain/avatar_config.dart';
import 'package:siklus/domain/cycle_mascot.dart';
import 'package:siklus/domain/cycle_profile.dart';
import 'package:siklus/features/avatar_studio/avatar_studio_screen.dart';
import 'package:siklus/features/common/widgets/clay_avatar/clay_avatar_view.dart';
import 'package:siklus/state/providers.dart';
import 'package:siklus/theme/cycle_theme.dart';

class _FailingProfileRepository extends ProfileRepository {
  _FailingProfileRepository(super.db);

  @override
  Future<void> updateAvatarStudio({
    required String profileId,
    required AvatarConfig femaleAvatar,
    required AvatarConfig maleAvatar,
    required String mascotCustomName,
    required MascotVoiceStyle mascotVoiceStyle,
    bool updateFemale = true,
    bool updateMale = true,
    bool updateMascotName = true,
    bool updateVoiceStyle = true,
  }) async {
    throw FirebaseException(
      plugin: 'cloud_firestore',
      code: 'unavailable',
      message: 'offline',
    );
  }
}

void main() {
  late FakeFirebaseFirestore db;
  late CycleProfile profile;

  setUp(() async {
    db = FakeFirebaseFirestore();
    profile = CycleProfile(
      id: 'p1',
      ownerUid: 'u1',
      memberUids: const ['u1', 'u2'],
      name: 'Sari',
      partnerName: 'Budi',
      selectedMascot: MascotCharacter.peachBob,
      partnerAvatar: PartnerAvatar.skyBangs,
    );
    await db.doc('profiles/p1').set({
      'ownerUid': 'u1',
      'memberUids': ['u1', 'u2'],
      'name': 'Sari',
      'partnerName': 'Budi',
      'selectedMascot': MascotCharacter.peachBob.name,
      'partnerAvatar': PartnerAvatar.skyBangs.name,
    });
  });

  Future<void> pumpStudio(
    WidgetTester tester, {
    ThemeData? theme,
    CycleProfile? customProfile,
    AvatarGender initialGender = AvatarGender.female,
    ProfileRepository? repositoryOverride,
    bool wrapWithLauncher = false,
  }) async {
    final targetProfile = customProfile ?? profile;
    final overrides = <Override>[
      firestoreProvider.overrideWithValue(db),
      if (repositoryOverride != null)
        profileRepositoryProvider.overrideWithValue(repositoryOverride),
    ];

    final home = wrapWithLauncher
        ? Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  key: const Key('openStudioBtn'),
                  onPressed: () => AvatarStudioScreen.open(
                    context,
                    profile: targetProfile,
                    initialGender: initialGender,
                  ),
                  child: const Text('Buka Studio'),
                ),
              ),
            ),
          )
        : AvatarStudioScreen(
            profile: targetProfile,
            initialGender: initialGender,
          );

    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: theme ?? CycleTheme.lightTheme,
          home: home,
        ),
      ),
    );
    await tester.pumpAndSettle();

    if (wrapWithLauncher) {
      await tester.tap(find.byKey(const Key('openStudioBtn')));
      await tester.pumpAndSettle();
    }
  }

  ClayAvatarView findPreviewAvatar(WidgetTester tester) {
    final finder = find.byWidgetPredicate(
      (widget) => widget is ClayAvatarView && widget.size >= 100,
    );
    expect(finder, findsOneWidget);
    return tester.widget<ClayAvatarView>(finder);
  }

  Future<void> selectCategory(WidgetTester tester, StudioCategory category) async {
    final chip = find.byKey(Key('studioCategory_${category.name}'));
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
  }

  testWidgets('renders cleanly in Light and Dark Mode with preview, gender toggle, moods, and tabs', (tester) async {
    for (final theme in [CycleTheme.lightTheme, CycleTheme.darkTheme]) {
      await pumpStudio(tester, theme: theme);

      expect(find.text('Studio Avatar ✨'), findsOneWidget);
      expect(find.byKey(const Key('studioGenderFemale')), findsOneWidget);
      expect(find.byKey(const Key('studioGenderMale')), findsOneWidget);
      expect(find.byKey(const Key('coupleTwinningBtn')), findsOneWidget);
      expect(find.byKey(const Key('randomizeAvatarBtn')), findsOneWidget);
      expect(find.byKey(const Key('resetAvatarBtn')), findsOneWidget);
      expect(find.byKey(const Key('saveAvatarStudioBtn')), findsOneWidget);

      final preview = findPreviewAvatar(tester);
      expect(preview.config, profile.resolvedFemaleAvatar);
      expect(preview.enableBlink, isTrue);

      for (final mood in MascotMoodState.values) {
        expect(find.byKey(Key('previewMood_${mood.name}')), findsOneWidget);
        expect(find.textContaining(mood.badgeEmoji), findsAtLeastNWidgets(1));
      }

      for (final category in StudioCategory.values) {
        expect(find.byKey(Key('studioCategory_${category.name}')), findsOneWidget);
      }

      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('switching gender changes preview, hides female mood chips on male, and filters face details', (tester) async {
    await pumpStudio(tester);

    // On female, lightStubble must not be available.
    await selectCategory(tester, StudioCategory.face);
    expect(find.text(AvatarFaceDetail.lightStubble.label), findsNothing);
    expect(find.text(AvatarFaceDetail.cuteFreckles.label), findsOneWidget);

    // Switch to male.
    await tester.tap(find.byKey(const Key('studioGenderMale')));
    await tester.pumpAndSettle();

    final malePreview = findPreviewAvatar(tester);
    expect(malePreview.config.gender, AvatarGender.male);
    expect(malePreview.mood, MascotMoodState.sparklingHappy);
    expect(find.text(AvatarFaceDetail.lightStubble.label), findsOneWidget);
  });

  testWidgets('selecting preset, skin, hair, outfit color, accessory, and backdrop updates preview live', (tester) async {
    await pumpStudio(tester);

    // Preset
    await tester.tap(find.text(MascotCharacter.twinBraids.displayName));
    await tester.pumpAndSettle();
    expect(
      findPreviewAvatar(tester).config,
      AvatarConfig.fromFemalePreset(MascotCharacter.twinBraids),
    );

    // Mood chip
    await tester.ensureVisible(find.textContaining('Istirahat'));
    await tester.tap(find.textContaining('Istirahat'));
    await tester.pumpAndSettle();
    expect(findPreviewAvatar(tester).mood, MascotMoodState.comfyRest);
    expect(findPreviewAvatar(tester).badgeEmoji, MascotMoodState.comfyRest.badgeEmoji);

    // Skin
    await selectCategory(tester, StudioCategory.skin);
    final honeyTone = find.text(AvatarSkinTone.honey.label);
    await tester.ensureVisible(honeyTone);
    await tester.tap(honeyTone);
    await tester.pumpAndSettle();
    expect(findPreviewAvatar(tester).config.skinTone, AvatarSkinTone.honey);

    // Hair style
    await selectCategory(tester, StudioCategory.hair);
    final ponytail = find.text(AvatarHairStyle.highPonytail.label);
    await tester.ensureVisible(ponytail);
    await tester.tap(ponytail);
    await tester.pumpAndSettle();
    expect(findPreviewAvatar(tester).config.hairStyle, AvatarHairStyle.highPonytail);

    // Outfit color
    await selectCategory(tester, StudioCategory.outfit);
    final outfitSwatch = find.byKey(Key('outfitColor_${AvatarOutfitColor.sageMint.name}'));
    await tester.ensureVisible(outfitSwatch);
    await tester.tap(outfitSwatch);
    await tester.pumpAndSettle();
    expect(findPreviewAvatar(tester).config.outfitColor, AvatarOutfitColor.sageMint);

    // Accessory
    await selectCategory(tester, StudioCategory.accessory);
    final glasses = find.text(AvatarAccessory.roundGlasses.label);
    await tester.ensureVisible(glasses);
    await tester.tap(glasses);
    await tester.pumpAndSettle();
    expect(findPreviewAvatar(tester).config.accessory, AvatarAccessory.roundGlasses);

    // Backdrop
    await selectCategory(tester, StudioCategory.backdrop);
    final skyBackdrop = find.text(AvatarBackdrop.skyMist.label);
    await tester.ensureVisible(skyBackdrop);
    await tester.tap(skyBackdrop);
    await tester.pumpAndSettle();
    expect(findPreviewAvatar(tester).config.backdrop, AvatarBackdrop.skyMist);
  });

  testWidgets('Couple Twinning syncs outfit color and backdrop across both drafts', (tester) async {
    await pumpStudio(tester);

    // Customize female outfit color and backdrop.
    await selectCategory(tester, StudioCategory.outfit);
    final berrySwatch = find.byKey(Key('outfitColor_${AvatarOutfitColor.berryPink.name}'));
    await tester.ensureVisible(berrySwatch);
    await tester.tap(berrySwatch);
    await tester.pumpAndSettle();

    await selectCategory(tester, StudioCategory.backdrop);
    final peachBackdrop = find.text(AvatarBackdrop.peachSun.label);
    await tester.ensureVisible(peachBackdrop);
    await tester.tap(peachBackdrop);
    await tester.pumpAndSettle();

    // Twin outfit color.
    await tester.tap(find.byKey(const Key('coupleTwinningBtn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('twinOutfitColorBtn')));
    await tester.pumpAndSettle();
    expect(find.text('Warna baju pasangan berhasil disamakan! 💕'), findsOneWidget);

    // Twin backdrop.
    await tester.tap(find.byKey(const Key('coupleTwinningBtn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('twinBackdropBtn')));
    await tester.pumpAndSettle();
    expect(find.text('Tema latar pasangan berhasil disamakan! ✨'), findsOneWidget);

    // Switch to male and verify synced values.
    await tester.tap(find.byKey(const Key('studioGenderMale')));
    await tester.pumpAndSettle();
    final malePreview = findPreviewAvatar(tester);
    expect(malePreview.config.outfitColor, AvatarOutfitColor.berryPink);
    expect(malePreview.config.backdrop, AvatarBackdrop.peachSun);
  });

  testWidgets('randomize mutates draft and reset restores active base preset', (tester) async {
    await pumpStudio(tester);

    final initialFemale = profile.resolvedFemaleAvatar;
    await tester.tap(find.byKey(const Key('randomizeAvatarBtn')));
    await tester.pumpAndSettle();
    final randomized = findPreviewAvatar(tester).config;
    expect(randomized.basePreset, initialFemale.basePreset);
    expect(randomized, isNot(equals(initialFemale)));

    await tester.tap(find.byKey(const Key('resetAvatarBtn')));
    await tester.pumpAndSettle();
    expect(findPreviewAvatar(tester).config, initialFemale);
  });

  testWidgets('Sapaan tab updates custom name & voice style and saves all fields to Firestore then pops', (tester) async {
    await pumpStudio(tester, wrapWithLauncher: true);

    // Modify both female and male avatars so we verify both configs persist.
    await tester.tap(find.text(MascotCharacter.lilacWave.displayName));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('studioGenderMale')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(PartnerAvatar.mochaCurly.displayName));
    await tester.pumpAndSettle();

    // Open Sapaan tab (while on male, ensure friendly note is visible).
    await selectCategory(tester, StudioCategory.voice);
    expect(
      find.textContaining('maskot pendamping di Beranda'),
      findsOneWidget,
    );

    await tester.enterText(find.byKey(const Key('mascotCustomNameInput')), 'Nana');
    await tester.pumpAndSettle();

    final calmCard = find.byKey(const Key('voiceStyle_calmWarm'));
    await tester.ensureVisible(calmCard);
    await tester.tap(calmCard);
    await tester.pumpAndSettle();

    // Verify live sample quote mentions custom name.
    expect(find.textContaining('Nana'), findsWidgets);

    // Save!
    await tester.tap(find.byKey(const Key('saveAvatarStudioBtn')));
    await tester.pumpAndSettle();

    // Should pop back to launcher.
    expect(find.byKey(const Key('openStudioBtn')), findsOneWidget);

    final doc = await db.doc('profiles/p1').get();
    final data = doc.data()!;
    expect(data['mascotCustomName'], 'Nana');
    expect(data['mascotVoiceStyle'], MascotVoiceStyle.calmWarm.name);
    expect(data['selectedMascot'], MascotCharacter.lilacWave.name);
    expect(data['partnerAvatar'], PartnerAvatar.mochaCurly.name);
    expect((data['femaleAvatarConfig'] as Map)['basePreset'], MascotCharacter.lilacWave.name);
    expect((data['maleAvatarConfig'] as Map)['basePreset'], PartnerAvatar.mochaCurly.name);
    expect(
      (data['maleAvatarConfig'] as Map)['hairStyle'],
      AvatarHairStyle.fluffyCurly.name,
    );
  });

  testWidgets('unsaved changes guard shows confirmation dialog on back press', (tester) async {
    await pumpStudio(tester, wrapWithLauncher: true);

    // Make an edit.
    await tester.tap(find.text(MascotCharacter.lilacWave.displayName));
    await tester.pumpAndSettle();

    // Try navigating back.
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Buang Perubahan?'), findsOneWidget);
    expect(find.text('Lanjut Edit'), findsOneWidget);
    expect(find.text('Buang'), findsOneWidget);

    // Choose Lanjut Edit -> stays in studio with draft intact.
    await tester.tap(find.text('Lanjut Edit'));
    await tester.pumpAndSettle();
    expect(
      findPreviewAvatar(tester).config,
      AvatarConfig.fromFemalePreset(MascotCharacter.lilacWave),
    );

    // Back again and confirm discard.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buang'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('openStudioBtn')), findsOneWidget);
  });

  testWidgets('save error shows SnackBar and preserves draft edits without popping', (tester) async {
    await pumpStudio(
      tester,
      wrapWithLauncher: true,
      repositoryOverride: _FailingProfileRepository(db),
    );

    await tester.tap(find.text(MascotCharacter.sunnyBlonde.displayName));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('saveAvatarStudioBtn')));
    await tester.pumpAndSettle();

    expect(find.byType(AvatarStudioScreen), findsOneWidget);
    expect(
      find.text('Layanan sedang tidak dapat dijangkau. Coba lagi beberapa saat.'),
      findsOneWidget,
    );
    expect(
      findPreviewAvatar(tester).config,
      AvatarConfig.fromFemalePreset(MascotCharacter.sunnyBlonde),
    );
  });

  testWidgets('renders without overflow on 320x640 narrow viewport across tabs and twinning sheet', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await pumpStudio(tester);
    expect(tester.takeException(), isNull);

    for (final category in StudioCategory.values) {
      await selectCategory(tester, category);
      expect(
        tester.takeException(),
        isNull,
        reason: 'Unexpected overflow on 320x640 in category ${category.name}',
      );
    }

    // Check Couple Twinning bottom sheet at 320x640.
    await tester.tap(find.byKey(const Key('coupleTwinningBtn')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('twinOutfitColorBtn')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('key interactive controls meet 44x44px minimum hit target', (tester) async {
    await pumpStudio(tester);

    for (final key in [
      const Key('studioGenderFemale'),
      const Key('studioGenderMale'),
      const Key('coupleTwinningBtn'),
      const Key('randomizeAvatarBtn'),
      const Key('resetAvatarBtn'),
      const Key('saveAvatarStudioBtn'),
      const Key('studioCategory_preset'),
      const Key('studioCategory_hair'),
      const Key('studioCategory_voice'),
    ]) {
      final size = tester.getSize(find.byKey(key));
      expect(size.width, greaterThanOrEqualTo(44), reason: '$key width < 44');
      expect(size.height, greaterThanOrEqualTo(44), reason: '$key height < 44');
    }

    await selectCategory(tester, StudioCategory.hair);
    final hairSwatchSize =
        tester.getSize(find.byKey(Key('hairColor_${AvatarHairColor.espresso.name}')));
    expect(hairSwatchSize.width, greaterThanOrEqualTo(44));
    expect(hairSwatchSize.height, greaterThanOrEqualTo(44));

    await selectCategory(tester, StudioCategory.skin);
    final skinSwatchSize =
        tester.getSize(find.byKey(Key('skinTone_${AvatarSkinTone.porcelain.name}')));
    expect(skinSwatchSize.width, greaterThanOrEqualTo(48));
    expect(skinSwatchSize.height, greaterThanOrEqualTo(48));
  });
}
