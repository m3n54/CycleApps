# Modular 2.5D Soft-Clay Avatar Studio Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a full modular 2.5D Soft-Clay avatar rendering engine (`ClayAvatarView`) and full-screen `AvatarStudioScreen` supporting 4 female + 4 male base presets, hair/skin/outfit/face-detail/accessory/backdrop customization, Couple Twinning, mascot custom name & voice style, and real-time Firestore sync with zero new dependencies.

**Architecture:** All 8 base presets (`Mika, Luna, Chloe, Sora, Leo, Kai, Raka, Bima`) and user customizations compile into an immutable `AvatarConfig` domain object rendered by a pure Flutter 8-layer `CustomPainter` (`ClayAvatarPainter`) inside a circular medallion widget (`ClayAvatarView`). Customization lives in a dedicated pushed `AvatarStudioScreen` accessible from Home, Couple Space, and Settings (no 5th bottom nav tab), persisted atomically to `profiles/{profileId}` with full backward compatibility for `selectedMascot` and `partnerAvatar`.

**Tech Stack:** Flutter / Dart `^3.13.5`, `flutter_riverpod`, `cloud_firestore`, `fake_cloud_firestore`, `flutter_test`, Firebase Security Rules.

**Spec:** `docs/superpowers/specs/2026-12-28-modular-avatar-studio-design.md`

## Global Constraints

- Zero new pub dependencies — `ClayAvatarPainter` uses pure Flutter `Canvas` / `dart:ui`.
- Keep exactly 4 Bottom Navigation tabs (`Beranda`, `Kalender`, `Pasangan`, `Pengaturan`); never add a 5th tab.
- All UI labels, snackbars, tooltips, and mascot quotes must be in natural, warm Indonesian.
- Dark Mode WCAG AA contrast: use `CycleColors.adaptivePrimary(context)` and `CycleColors.adaptiveAccent(context)` for interactive highlights, icons, and text on dark surfaces (`#160F1A`, `#24182B`).
- All selectable option tiles and color swatches in Studio must have at least `44×44px` hit area.
- Blink/scale animations must pause automatically when `MediaQuery.disableAnimationsOf(context)` is true or inside Flutter widget test bindings.
- Backward compatibility: `selectedMascot` and `partnerAvatar` remain synced in Firestore; legacy profiles without `femaleAvatarConfig`/`maleAvatarConfig` resolve seamlessly to preset defaults.
- Visual Golden Verification Gate: render and visually inspect a high-res Light + Dark Mode preview grid of all 8 presets + custom variations + 4 cycle moods before removing legacy WebP assets or shipping a release.

---

### Task 1: Domain Model `AvatarConfig`, Presets, Couple Twinning & Randomizer

**Files:**
- Create: `lib/domain/avatar_config.dart`
- Test: `test/domain/avatar_config_test.dart`

**Interfaces:**
- Consumes: `MascotCharacter`, `PartnerAvatar` from `lib/domain/cycle_mascot.dart`
- Produces:
  - Enums: `AvatarGender`, `AvatarSkinTone`, `AvatarHairStyle`, `AvatarHairColor`, `AvatarOutfitStyle`, `AvatarOutfitColor`, `AvatarFaceDetail`, `AvatarAccessory`, `AvatarBackdrop`, `MascotVoiceStyle`
  - Value class: `AvatarConfig` with `fromFemalePreset(MascotCharacter)`, `fromMalePreset(PartnerAvatar)`, `fromMap(Map<String, dynamic>?, {required AvatarGender gender, required AvatarConfig fallback})`, `toMap()`, `copyWith(...)`, `randomized(Random)`, `matchOutfitColorFrom(AvatarConfig)`, `matchBackdropFrom(AvatarConfig)`
  - Filtered catalogs: `AvatarHairStyle.forGender(AvatarGender)`, `AvatarFaceDetail.forGender(AvatarGender)`

- [ ] **Step 1: Write the failing unit tests**

Create `test/domain/avatar_config_test.dart`:

```dart
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/domain/avatar_config.dart';
import 'package:siklus/domain/cycle_mascot.dart';

void main() {
  group('AvatarConfig presets and serialization', () {
    test('maps all 4 female and 4 male presets with distinct hair or accessory', () {
      final females = MascotCharacter.values
          .map(AvatarConfig.fromFemalePreset)
          .toList();
      final males = PartnerAvatar.values
          .map(AvatarConfig.fromMalePreset)
          .toList();

      expect(females.length, 4);
      expect(males.length, 4);
      expect(females.every((c) => c.gender == AvatarGender.female), isTrue);
      expect(males.every((c) => c.gender == AvatarGender.male), isTrue);
      expect(females.map((c) => c.basePreset).toSet().length, 4);
      expect(males.map((c) => c.basePreset).toSet().length, 4);
    });

    test('round-trips toMap and fromMap cleanly and falls back on unknown values', () {
      final original = AvatarConfig.fromFemalePreset(MascotCharacter.lilacWave)
          .copyWith(
        skinTone: AvatarSkinTone.honey,
        outfitStyle: AvatarOutfitStyle.cozyHoodie,
        outfitColor: AvatarOutfitColor.sageMint,
        accessory: AvatarAccessory.roundGlasses,
        faceDetail: AvatarFaceDetail.cuteFreckles,
        backdrop: AvatarBackdrop.skyMist,
      );

      final map = original.toMap();
      expect(map.keys.length, 9);

      final parsed = AvatarConfig.fromMap(
        map,
        gender: AvatarGender.female,
        fallback: AvatarConfig.fromFemalePreset(MascotCharacter.peachBob),
      );
      expect(parsed, original);

      final corrupted = AvatarConfig.fromMap(
        {'hairStyle': 'nonexistent', 'skinTone': 123},
        gender: AvatarGender.female,
        fallback: original,
      );
      expect(corrupted, original);
    });

    test('Couple Twinning copies outfitColor or backdrop without altering other fields', () {
      final female = AvatarConfig.fromFemalePreset(MascotCharacter.peachBob)
          .copyWith(
        outfitColor: AvatarOutfitColor.blushRose,
        backdrop: AvatarBackdrop.peachSun,
      );
      final male = AvatarConfig.fromMalePreset(PartnerAvatar.skyBangs);

      final matchedOutfit = male.matchOutfitColorFrom(female);
      expect(matchedOutfit.outfitColor, AvatarOutfitColor.blushRose);
      expect(matchedOutfit.hairStyle, male.hairStyle);
      expect(matchedOutfit.backdrop, male.backdrop);

      final matchedBackdrop = male.matchBackdropFrom(female);
      expect(matchedBackdrop.backdrop, AvatarBackdrop.peachSun);
      expect(matchedBackdrop.outfitColor, male.outfitColor);
    });

    test('randomized respects gender-specific hair and face details', () {
      final rng = Random(42);
      final femaleBase = AvatarConfig.fromFemalePreset(MascotCharacter.peachBob);
      final maleBase = AvatarConfig.fromMalePreset(PartnerAvatar.skyBangs);

      for (var i = 0; i < 20; i++) {
        final f = femaleBase.randomized(rng);
        expect(AvatarHairStyle.forGender(AvatarGender.female), contains(f.hairStyle));
        expect(AvatarFaceDetail.forGender(AvatarGender.female), contains(f.faceDetail));

        final m = maleBase.randomized(rng);
        expect(AvatarHairStyle.forGender(AvatarGender.male), contains(m.hairStyle));
        expect(AvatarFaceDetail.forGender(AvatarGender.male), contains(m.faceDetail));
      }
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/domain/avatar_config_test.dart`
Expected: FAIL with compile error (`Target of URI doesn't exist: 'package:siklus/domain/avatar_config.dart'`).

- [ ] **Step 3: Implement `lib/domain/avatar_config.dart`**

Implement all 10 enums with Indonesian `label` getters, `AvatarHairStyle.forGender(...)`, `AvatarFaceDetail.forGender(...)`, `AvatarConfig` immutable model, `fromFemalePreset`, `fromMalePreset`, `fromMap`, `toMap`, `copyWith`, `randomized`, `matchOutfitColorFrom`, `matchBackdropFrom`, `==`, and `hashCode`.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/domain/avatar_config_test.dart`
Expected: PASS (all 4 tests in `AvatarConfig presets and serialization`).

- [ ] **Step 5: Commit**

```powershell
git add lib/domain/avatar_config.dart test/domain/avatar_config_test.dart
git commit -m "feat(avatar): add immutable AvatarConfig domain model, presets, and twinning helpers"
```

---

### Task 2: Mascot Voice Styles, Custom Name & `CycleProfile` Integration

**Files:**
- Modify: `lib/domain/cycle_mascot.dart:130-241`
- Modify: `lib/domain/cycle_profile.dart:1-175`
- Test: `test/domain/cycle_mascot_and_streak_test.dart`
- Test: `test/domain/cycle_profile_test.dart`

**Interfaces:**
- Consumes: `AvatarConfig`, `AvatarGender`, `MascotVoiceStyle` from `lib/domain/avatar_config.dart`
- Produces:
  - `CycleMascotAdvisor.bubbleMessages({required MascotCharacter character, required MascotMoodState state, required bool isPartner, required String partnerName, String? customMascotName, MascotVoiceStyle voiceStyle = MascotVoiceStyle.sweetRomantic})`
  - `CycleProfile` fields: `femaleAvatarConfig`, `maleAvatarConfig`, `mascotCustomName`, `mascotVoiceStyle`
  - `CycleProfile` getters: `resolvedFemaleAvatar`, `resolvedMaleAvatar`, `resolvedMascotName`

- [ ] **Step 1: Write failing unit tests for voice styles, custom mascot name, and legacy profile resolution**

Add tests to `test/domain/cycle_mascot_and_streak_test.dart`:
```dart
test('bubbleMessages honors customMascotName and differs across 3 MascotVoiceStyle modes', () {
  final sweet = CycleMascotAdvisor.bubbleMessages(
    character: MascotCharacter.peachBob,
    state: MascotMoodState.comfyRest,
    isPartner: false,
    partnerName: 'Nata',
    customMascotName: 'Mochi',
    voiceStyle: MascotVoiceStyle.sweetRomantic,
  );
  final cheerful = CycleMascotAdvisor.bubbleMessages(
    character: MascotCharacter.peachBob,
    state: MascotMoodState.comfyRest,
    isPartner: false,
    partnerName: 'Nata',
    customMascotName: 'Mochi',
    voiceStyle: MascotVoiceStyle.cheerfulBright,
  );
  final calm = CycleMascotAdvisor.bubbleMessages(
    character: MascotCharacter.peachBob,
    state: MascotMoodState.comfyRest,
    isPartner: false,
    partnerName: 'Nata',
    customMascotName: 'Mochi',
    voiceStyle: MascotVoiceStyle.calmWarm,
  );

  expect(sweet.any((m) => m.contains('Mochi')), isTrue);
  expect(sweet, isNot(equals(cheerful)));
  expect(cheerful, isNot(equals(calm)));
});
```

Add tests to `test/domain/cycle_profile_test.dart`:
```dart
test('legacy profile without avatar config resolves defaults from selectedMascot & partnerAvatar', () {
  final profile = CycleProfile.fromMap('p1', {
    'ownerUid': 'u1',
    'memberUids': ['u1', 'u2'],
    'name': 'Nata',
    'selectedMascot': 'twinBraids',
    'partnerAvatar': 'beanieChill',
  });

  expect(profile.resolvedFemaleAvatar, AvatarConfig.fromFemalePreset(MascotCharacter.twinBraids));
  expect(profile.resolvedMaleAvatar, AvatarConfig.fromMalePreset(PartnerAvatar.beanieChill));
  expect(profile.resolvedMascotName, 'Sora');
  expect(profile.mascotVoiceStyle, MascotVoiceStyle.sweetRomantic);
});

test('profile parses femaleAvatarConfig, maleAvatarConfig, mascotCustomName, and mascotVoiceStyle', () {
  final customFemale = AvatarConfig.fromFemalePreset(MascotCharacter.lilacWave)
      .copyWith(accessory: AvatarAccessory.roundGlasses);
  final customMale = AvatarConfig.fromMalePreset(PartnerAvatar.mochaCurly)
      .copyWith(outfitColor: AvatarOutfitColor.lavender);

  final profile = CycleProfile.fromMap('p1', {
    'ownerUid': 'u1',
    'memberUids': ['u1', 'u2'],
    'name': 'Nata',
    'femaleAvatarConfig': customFemale.toMap(),
    'maleAvatarConfig': customMale.toMap(),
    'mascotCustomName': 'Nata Mini',
    'mascotVoiceStyle': 'calmWarm',
  });

  expect(profile.resolvedFemaleAvatar, customFemale);
  expect(profile.resolvedMaleAvatar, customMale);
  expect(profile.resolvedMascotName, 'Nata Mini');
  expect(profile.mascotVoiceStyle, MascotVoiceStyle.calmWarm);
});
```

- [ ] **Step 2: Run tests to verify failure**

Run: `flutter test test/domain/cycle_mascot_and_streak_test.dart test/domain/cycle_profile_test.dart`
Expected: FAIL (missing parameters & fields).

- [ ] **Step 3: Implement `MascotVoiceStyle` message tables in `lib/domain/cycle_mascot.dart` and fields/getters in `lib/domain/cycle_profile.dart`**

Keep `MascotVoiceStyle.sweetRomantic` preserving the existing warm romantic copy (so zero existing quote assertions break!), and add dedicated natural Indonesian message sets for `cheerfulBright` and `calmWarm` across all 4 `MascotMoodState` × (`isPartner` true/false). Update `CycleProfile` constructor, `copyWith`, `fromMap`, `==`, and `hashCode`.

- [ ] **Step 4: Run tests to verify pass**

Run: `flutter test test/domain/cycle_mascot_and_streak_test.dart test/domain/cycle_profile_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```powershell
git add lib/domain/cycle_mascot.dart lib/domain/cycle_profile.dart test/domain/cycle_mascot_and_streak_test.dart test/domain/cycle_profile_test.dart
git commit -m "feat(avatar): add mascot voice styles, custom mascot name, and CycleProfile avatar config resolution"
```

---

### Task 3: Repository `updateAvatarStudio` & `firestore.rules` Hardening

**Files:**
- Modify: `lib/data/profile_repository.dart:315-360`
- Modify: `firestore.rules:35-128`
- Modify: `firestore-tests/rules.test.mjs`
- Test: `test/data/profile_repository_test.dart`

**Interfaces:**
- Consumes: `AvatarConfig`, `MascotVoiceStyle` from `lib/domain/avatar_config.dart`
- Produces: `ProfileRepository.updateAvatarStudio({required String profileId, required AvatarConfig femaleAvatar, required AvatarConfig maleAvatar, required String mascotCustomName, required MascotVoiceStyle mascotVoiceStyle})`

- [ ] **Step 1: Write failing repository test**

Add to `test/data/profile_repository_test.dart`:
```dart
test('updateAvatarStudio atomically persists configs, voice style, custom name, and legacy preset keys', () async {
  final female = AvatarConfig.fromFemalePreset(MascotCharacter.sunnyBlonde)
      .copyWith(accessory: AvatarAccessory.hairRibbon);
  final male = AvatarConfig.fromMalePreset(PartnerAvatar.glassesNeat)
      .copyWith(outfitColor: AvatarOutfitColor.skyBlue);

  await repo.updateAvatarStudio(
    profileId: profileId,
    femaleAvatar: female,
    maleAvatar: male,
    mascotCustomName: '  Chloee  ',
    mascotVoiceStyle: MascotVoiceStyle.cheerfulBright,
  );

  final doc = await db.doc('profiles/$profileId').get();
  final data = doc.data()!;
  expect(data['selectedMascot'], 'sunnyBlonde');
  expect(data['partnerAvatar'], 'glassesNeat');
  expect(data['femaleAvatarConfig'], female.toMap());
  expect(data['maleAvatarConfig'], male.toMap());
  expect(data['mascotCustomName'], 'Chloee');
  expect(data['mascotVoiceStyle'], 'cheerfulBright');
});
```

- [ ] **Step 2: Run test to verify failure**

Run: `flutter test test/data/profile_repository_test.dart`
Expected: FAIL (`The method 'updateAvatarStudio' isn't defined`).

- [ ] **Step 3: Implement `updateAvatarStudio` in `lib/data/profile_repository.dart` and update `firestore.rules` + `firestore-tests/rules.test.mjs`**

In `lib/data/profile_repository.dart`:
```dart
Future<void> updateAvatarStudio({
  required String profileId,
  required AvatarConfig femaleAvatar,
  required AvatarConfig maleAvatar,
  required String mascotCustomName,
  required MascotVoiceStyle mascotVoiceStyle,
}) {
  final trimmedName = mascotCustomName.trim();
  final safeName =
      trimmedName.length > 24 ? trimmedName.substring(0, 24) : trimmedName;
  return _profile(profileId).update({
    'selectedMascot': femaleAvatar.basePreset,
    'partnerAvatar': maleAvatar.basePreset,
    'femaleAvatarConfig': femaleAvatar.toMap(),
    'maleAvatarConfig': maleAvatar.toMap(),
    'mascotCustomName': safeName,
    'mascotVoiceStyle': mascotVoiceStyle.name,
  });
}
```

In `firestore.rules`:
- Add `validAvatarConfigMap(cfg)` validating the exact 9 keys (`basePreset`, `skinTone`, `hairStyle`, `hairColor`, `outfitStyle`, `outfitColor`, `faceDetail`, `accessory`, `backdrop`) as strings `<= 32` chars.
- Add `femaleAvatarConfig`, `maleAvatarConfig`, `mascotCustomName` (`size() <= 24`), and `mascotVoiceStyle` (`in ['sweetRomantic', 'cheerfulBright', 'calmWarm']`) to `validProfileFields(data)` and the member `allow update` `affectedKeys().hasOnly([...])` list.
- Preserve the scoped `signalUpdatedAt == request.time` check verbatim.
- Add positive and negative rules tests in `firestore-tests/rules.test.mjs`.

- [ ] **Step 4: Run test to verify pass**

Run: `flutter test test/data/profile_repository_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```powershell
git add lib/data/profile_repository.dart firestore.rules firestore-tests/rules.test.mjs test/data/profile_repository_test.dart
git commit -m "feat(avatar): add updateAvatarStudio repository method and Firestore rules validation"
```

---

### Task 4: 2.5D Soft-Clay Palette & Modular Layer Painters

**Files:**
- Create: `lib/features/common/widgets/clay_avatar/clay_palette.dart`
- Create: `lib/features/common/widgets/clay_avatar/hair_layers.dart`
- Create: `lib/features/common/widgets/clay_avatar/outfit_layers.dart`
- Create: `lib/features/common/widgets/clay_avatar/expression_layers.dart`
- Create: `lib/features/common/widgets/clay_avatar/accessory_layers.dart`
- Test: `test/features/clay_palette_test.dart`

**Interfaces:**
- Consumes: All enums and `AvatarConfig` from `lib/domain/avatar_config.dart`, `MascotMoodState` from `lib/domain/cycle_mascot.dart`
- Produces:
  - `ClayColorRamp` (`base`, `highlight`, `shadow`, `rim`) + `ClayPalette.skin(AvatarSkinTone)`, `ClayPalette.hair(AvatarHairColor)`, `ClayPalette.outfit(AvatarOutfitColor)`, `ClayPalette.backdrop(AvatarBackdrop, {required bool isDark})`
  - Pure layer draw functions:
    - `drawBackHair(Canvas, Size, AvatarConfig, ClayColorRamp)`
    - `drawFrontHair(Canvas, Size, AvatarConfig, ClayColorRamp)`
    - `drawOutfit(Canvas, Size, AvatarConfig, ClayColorRamp outfit, ClayColorRamp skin)`
    - `drawFaceDetail(Canvas, Size, AvatarConfig, ClayColorRamp skin)`
    - `drawExpression(Canvas, Size, {required AvatarGender gender, required MascotMoodState mood, required double blinkProgress})`
    - `drawAccessory(Canvas, Size, AvatarConfig, ClayColorRamp hair)`

- [ ] **Step 1: Write failing palette unit test**

Create `test/features/clay_palette_test.dart`:
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/domain/avatar_config.dart';
import 'package:siklus/features/common/widgets/clay_avatar/clay_palette.dart';

void main() {
  test('ClayPalette resolves non-transparent 3-tone ramps for every enum value', () {
    for (final tone in AvatarSkinTone.values) {
      final ramp = ClayPalette.skin(tone);
      expect(ramp.base.a, 1.0);
      expect(ramp.highlight, isNot(equals(ramp.shadow)));
    }
    for (final color in AvatarHairColor.values) {
      final ramp = ClayPalette.hair(color);
      expect(ramp.base.a, 1.0);
    }
    for (final color in AvatarOutfitColor.values) {
      final ramp = ClayPalette.outfit(color);
      expect(ramp.base.a, 1.0);
    }
    for (final theme in AvatarBackdrop.values) {
      final light = ClayPalette.backdrop(theme, isDark: false);
      final dark = ClayPalette.backdrop(theme, isDark: true);
      expect(light.ring, isNot(equals(dark.center)));
    }
  });
}
```

- [ ] **Step 2: Run test to verify failure**

Run: `flutter test test/features/clay_palette_test.dart`
Expected: FAIL (`clay_palette.dart` not found).

- [ ] **Step 3: Implement `clay_palette.dart` and the 4 pure modular layer files (`hair_layers.dart`, `outfit_layers.dart`, `expression_layers.dart`, `accessory_layers.dart`)**

Design guidelines for authentic 2.5D Soft-Clay shading:
- Use multi-stop `RadialGradient` shifted slightly toward top-left (`Alignment(-0.28, -0.35)`) for warm studio key-light feel on head, hair volume, and shoulders.
- Add subtle ambient shadows under the chin (`neck` shadow oval), behind ears, and under front bangs (`MaskFilter.blur(BlurStyle.normal, size.width * 0.015)`).
- Add glossy crescent specular highlights on hair crown and dual crisp catchlights on clay eyes.
- Keep shoulders extending to `y = 1.04 * h` so when clipped by `ClipOval`, the avatar bust always sits flush against the bottom rim with zero floating gap.

- [ ] **Step 4: Run test & analyzer**

Run: `flutter analyze lib/features/common/widgets/clay_avatar; flutter test test/features/clay_palette_test.dart`
Expected: 0 analyzer issues, PASS.

- [ ] **Step 5: Commit**

```powershell
git add lib/features/common/widgets/clay_avatar/ test/features/clay_palette_test.dart
git commit -m "feat(avatar): implement 2.5D soft-clay palette and modular hair, outfit, expression, and accessory layers"
```

---

### Task 5: `ClayAvatarPainter`, Animated `ClayAvatarView` & Visual Golden Preview Harness

**Files:**
- Create: `lib/features/common/widgets/clay_avatar/clay_avatar_painter.dart`
- Create: `lib/features/common/widgets/clay_avatar/clay_avatar_view.dart`
- Test: `test/features/clay_avatar_view_test.dart`

**Interfaces:**
- Consumes: `clay_palette.dart`, `hair_layers.dart`, `outfit_layers.dart`, `expression_layers.dart`, `accessory_layers.dart`
- Produces:
  - `ClayAvatarPainter extends CustomPainter`
  - `ClayAvatarView({Key? key, required AvatarConfig config, MascotMoodState mood = MascotMoodState.sparklingHappy, double size = 72, bool showRing = true, bool enableBlink = false, String? badgeEmoji, String? semanticsLabel})`

- [ ] **Step 1: Write failing widget test covering all 8 presets, all 4 moods, Dark Mode, and narrow rendering**

Create `test/features/clay_avatar_view_test.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/domain/avatar_config.dart';
import 'package:siklus/domain/cycle_mascot.dart';
import 'package:siklus/features/common/widgets/clay_avatar/clay_avatar_view.dart';
import 'package:siklus/theme/cycle_theme.dart';

void main() {
  testWidgets('ClayAvatarView renders all 8 presets in light and dark themes without exceptions', (tester) async {
    final configs = [
      ...MascotCharacter.values.map(AvatarConfig.fromFemalePreset),
      ...PartnerAvatar.values.map(AvatarConfig.fromMalePreset),
    ];

    for (final theme in [CycleTheme.lightTheme, CycleTheme.darkTheme]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final cfg in configs)
                  ClayAvatarView(
                    config: cfg,
                    size: 72,
                    badgeEmoji: cfg.gender == AvatarGender.female ? '✨' : null,
                    semanticsLabel: 'Avatar ${cfg.basePreset}',
                  ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ClayAvatarView), findsNWidgets(8));
      expect(find.byType(ClipOval), findsNWidgets(8));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('ClayAvatarView renders all 4 cycle moods and all accessories cleanly', (tester) async {
    for (final mood in MascotMoodState.values) {
      for (final acc in AvatarAccessory.values) {
        final cfg = AvatarConfig.fromFemalePreset(MascotCharacter.peachBob)
            .copyWith(accessory: acc);
        await tester.pumpWidget(
          MaterialApp(
            theme: CycleTheme.darkTheme,
            home: Scaffold(
              body: Center(
                child: ClayAvatarView(
                  config: cfg,
                  mood: mood,
                  size: 120,
                  enableBlink: true,
                  badgeEmoji: mood.badgeEmoji,
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
    }
  });
}
```

- [ ] **Step 2: Run test to verify failure**

Run: `flutter test test/features/clay_avatar_view_test.dart`
Expected: FAIL (`clay_avatar_view.dart` not found).

- [ ] **Step 3: Implement `clay_avatar_painter.dart` and `clay_avatar_view.dart`**

Ensure `ClayAvatarView`:
- Wraps `CustomPaint` in `RepaintBoundary` and `ClipOval`.
- Uses `foregroundDecoration` with a concentric ring border (`backdrop.ring` when `showRing`, neutral subtle outline otherwise).
- Places optional `badgeEmoji` cleanly at `right: -2, bottom: -2` outside `ClipOval`.
- Automatically skips starting the blink `AnimationController` inside test environments (`WidgetsBinding.instance.runtimeType.toString().contains('Test')`) or when `MediaQuery.disableAnimationsOf(context)` is true.

- [ ] **Step 4: Run test to verify pass**

Run: `flutter test test/features/clay_avatar_view_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```powershell
git add lib/features/common/widgets/clay_avatar/clay_avatar_painter.dart lib/features/common/widgets/clay_avatar/clay_avatar_view.dart test/features/clay_avatar_view_test.dart
git commit -m "feat(avatar): add ClayAvatarPainter and ClayAvatarView medallion widget"
```

---

### Task 6: Full-Screen `AvatarStudioScreen`, Preview Stage, Couple Twinning & Category Panel

**Files:**
- Create: `lib/features/avatar_studio/avatar_studio_screen.dart`
- Create: `lib/features/avatar_studio/widgets/studio_preview_stage.dart`
- Create: `lib/features/avatar_studio/widgets/studio_category_panel.dart`
- Test: `test/features/avatar_studio_screen_test.dart`

**Interfaces:**
- Consumes: `AvatarConfig`, `CycleProfile`, `ProfileRepository.updateAvatarStudio`, `ClayAvatarView`, `CycleMascotAdvisor`
- Produces: `AvatarStudioScreen({Key? key, required CycleProfile profile, AvatarGender initialGender = AvatarGender.female})` with static helper `AvatarStudioScreen.open(BuildContext, {required CycleProfile profile, AvatarGender initialGender})`

- [ ] **Step 1: Write failing widget tests for Studio interactions**

Create `test/features/avatar_studio_screen_test.dart` testing:
1. Initial render in Light & Dark Mode with female & male switch (`Key('studioGenderFemale')`, `Key('studioGenderMale')`), 4 cycle mood preview chips, and `ClayAvatarView`.
2. Selecting a preset, hair style, outfit color, accessory, and backdrop updates preview live.
3. Clicking **Couple Twinning** (`Key('coupleTwinningBtn')`) → *"Samakan Warna Baju Pasangan"* syncs outfit color across both drafts.
4. Clicking **Acak Gaya** (`Key('randomizeAvatarBtn')`) and **Reset** (`Key('resetAvatarBtn')`) updates draft cleanly.
5. Editing custom mascot name + voice style in `Sapaan` tab and pressing **Simpan** (`Key('saveAvatarStudioBtn')`) persists all fields to `FakeFirebaseFirestore` and pops cleanly.
6. Rendering on `320×640` narrow viewport produces zero overflow exceptions.

- [ ] **Step 2: Run test to verify failure**

Run: `flutter test test/features/avatar_studio_screen_test.dart`
Expected: FAIL (`avatar_studio_screen.dart` not found).

- [ ] **Step 3: Implement `studio_preview_stage.dart`, `studio_category_panel.dart`, and `avatar_studio_screen.dart`**

UI & polish details:
- AppBar: title `'Studio Avatar ✨'`, compact icon actions for Randomize (`Icons.casino_outlined`), Reset (`Icons.restart_alt_rounded`), and primary `'Simpan'` pill button.
- Sticky `StudioPreviewStage`: segmented switch `Wanita` / `Pria`, `ClayAvatarView(size: 144, enableBlink: true)`, 4 cycle mood preview chips for female mode, and `'Couple Twinning 💕'` pill button opening a clean bottom sheet with 2 instant actions.
- `StudioCategoryPanel`: scrollable horizontal pill tabs (`Preset`, `Kulit`, `Rambut`, `Pakaian`, `Wajah`, `Aksesoris`, `Latar`, `Sapaan`) + responsive option grid with `minWidth: 44, minHeight: 44` hit targets and adaptive contrast rings.
- `PopScope` guards unsaved changes with an Indonesian confirmation dialog (`'Buang Perubahan?'`).

- [ ] **Step 4: Run test to verify pass**

Run: `flutter test test/features/avatar_studio_screen_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```powershell
git add lib/features/avatar_studio/ test/features/avatar_studio_screen_test.dart
git commit -m "feat(avatar): build full-screen AvatarStudioScreen with Couple Twinning, quick actions, and mascot voice settings"
```

---

### Task 7: Cross-Screen Integration (Home, Couple Space, Timeline, Settings, Profile Dialog)

**Files:**
- Modify: `lib/features/home/widgets/mascot_companion_card.dart`
- Modify: `lib/features/home/home_screen.dart`
- Modify: `lib/features/couple/widgets/love_header_badge.dart`
- Modify: `lib/features/couple/widgets/love_timeline_card.dart`
- Modify: `lib/features/couple/widgets/couple_profile_edit_dialog.dart`
- Modify: `lib/features/settings/settings_screen.dart`
- Update Tests: `test/features/mascot_companion_card_test.dart`, `test/features/couple_space_screen_test.dart`, `test/features/settings_screen_test.dart`, `test/features/home_screen_test.dart`, `test/features/partner_differentiated_home_test.dart`

**Interfaces:**
- Consumes: `ClayAvatarView`, `AvatarStudioScreen.open`, `CycleProfile.resolvedFemaleAvatar`, `CycleProfile.resolvedMaleAvatar`, `CycleProfile.resolvedMascotName`, `CycleProfile.mascotVoiceStyle`
- Produces: Seamless modular avatar rendering across every screen in Siklus with zero 5th bottom nav tab.

- [ ] **Step 1: Update widget tests for the new `ClayAvatarView` & `AvatarStudioScreen` entry points**

Update expectations in `mascot_companion_card_test.dart` (verifies `ClayAvatarView`, custom mascot name, voice style, and opening `AvatarStudioScreen` on `changeMascotButton` tap), `couple_space_screen_test.dart` (verifies `ClayAvatarView` in `LoveHeaderBadge` and `LoveTimelineCard`), and `settings_screen_test.dart` (verifies `'Studio Avatar Pasangan'` tile opens `AvatarStudioScreen`).

- [ ] **Step 2: Run affected tests to confirm RED before wiring**

Run: `flutter test test/features/mascot_companion_card_test.dart test/features/couple_space_screen_test.dart test/features/settings_screen_test.dart`
Expected: FAIL (widgets still render `Avatar3DView` / old picker sheet).

- [ ] **Step 3: Wire `ClayAvatarView` and `AvatarStudioScreen.open` across all 6 UI files**

- `MascotCompanionCard`: accepts `AvatarConfig avatarConfig`, `String mascotDisplayName`, `MascotVoiceStyle voiceStyle`, `VoidCallback onCustomize`; renders `ClayAvatarView(size: 88, enableBlink: true, badgeEmoji: moodState.badgeEmoji)`; `'Kustomisasi'` button calls `onCustomize`.
- `HomeScreen`: passes `profile.resolvedFemaleAvatar`, `profile.resolvedMascotName`, `profile.mascotVoiceStyle`, and `onCustomize: () => AvatarStudioScreen.open(context, profile: profile, initialGender: AvatarGender.female)`.
- `LoveHeaderBadge`: renders `ClayAvatarView(size: 54)` for both avatars; tapping own/partner avatar opens `AvatarStudioScreen.open` pre-focused on that avatar's gender.
- `LoveTimelineCard`: renders `ClayAvatarView(size: 36, enableBlink: false)` matching sender's avatar config.
- `SettingsScreen`: adds `'Studio Avatar Pasangan'` row with dual mini `ClayAvatarView(size: 32)` preview opening `AvatarStudioScreen`.
- `CoupleProfileEditDialog`: keeps name & anniversary editing crisp and replaces inline mini avatar rows with a single `'Buka Studio Avatar ✨'` shortcut card.

- [ ] **Step 4: Run full test suite**

Run: `flutter analyze; flutter test`
Expected: `No issues found!` and 100% tests passing.

- [ ] **Step 5: Commit**

```powershell
git add lib/features/ test/features/
git commit -m "feat(avatar): wire ClayAvatarView and AvatarStudioScreen across Home, Couple Space, Timeline, and Settings"
```

---

### Task 8: Visual Golden Verification Gate, Legacy WebP Cleanup & Final Release Readiness

**Files:**
- Create (temporary/artifact golden verification test or permanent golden test): `test/features/clay_avatar_visual_sheet_test.dart`
- Delete (ONLY after user approves the rendered visual preview!):
  - `lib/features/common/widgets/avatar_3d_view.dart`
  - `test/features/avatar_3d_view_test.dart`
  - `test/domain/avatar_assets_integrity_test.dart`
  - `assets/avatars/` (20 legacy `.webp` files, freeing ~0.48 MB)
- Modify: `pubspec.yaml` (remove `assets/avatars/female/` and `assets/avatars/male/` entries)

- [ ] **Step 1: Render high-resolution Light Mode & Dark Mode visual verification sheets**

Run a widget test using `matchesGoldenFile` (or `RepaintBoundary.toImage` saved to artifacts directory) that renders a `1200×900` contact sheet showing:
- Row 1: 4 Female Presets (`Mika, Luna, Chloe, Sora`) on Light & Dark Mode
- Row 2: 4 Male Presets (`Leo, Kai, Raka, Bima`) on Light & Dark Mode
- Row 3: 4 Cycle Mood Expressions (`comfyRest, sparklingHappy, glowingLove, cravingPouty`)
- Row 4: 4 Custom Mix-and-Match & Couple Twinning examples (with glasses, ribbon, beanie, freckles, hoodie, cardigan)

Inspect the generated PNGs directly and present them to the user for visual sign-off before deleting legacy assets!

- [ ] **Step 2: Refine any visual polish feedback on `hair_layers.dart` / `outfit_layers.dart` / `expression_layers.dart` / `accessory_layers.dart`**

Re-render and verify until every preset and accessory looks warm, soft-clay, and balanced on both Light and Dark Mode.

- [ ] **Step 3: Remove legacy `Avatar3DView` & `assets/avatars/` WebPs and clean `pubspec.yaml`**

Remove unused legacy files and verify no lingering imports remain (`Select-String -Path lib,test -Pattern "avatar_3d_view|assets/avatars"` returns 0 hits).

- [ ] **Step 4: Run full fresh verification gate**

Run:
```powershell
flutter analyze
flutter test
firebase deploy --only firestore:rules
```
Expected:
- `flutter analyze`: `No issues found!`
- `flutter test`: 100% pass, 0 failures
- `firestore.rules`: deployed cleanly to `cycleapps-nata`

- [ ] **Step 5: Commit cleanup & prepare version bump (`v1.1.0+8`) when user is ready to release**

```powershell
git add -A
git commit -m "chore(avatar): remove legacy static WebP assets after modular ClayAvatarView verification"
```
