import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/domain/avatar_config.dart';
import 'package:siklus/domain/cycle_mascot.dart';

void main() {
  group('AvatarConfig presets', () {
    test('creates all 4 female presets with distinct basePreset and valid gender traits', () {
      final configs = MascotCharacter.values
          .map(AvatarConfig.fromFemalePreset)
          .toList();

      expect(configs.map((c) => c.basePreset).toSet().length, 4);
      for (final config in configs) {
        expect(config.gender, AvatarGender.female);
        expect(config.hairStyle.gender, AvatarGender.female);
        expect(
          AvatarFaceDetail.forGender(AvatarGender.female),
          contains(config.faceDetail),
        );
      }

      final mika = AvatarConfig.fromFemalePreset(MascotCharacter.peachBob);
      expect(mika.basePreset, 'peachBob');
      expect(mika.hairStyle, AvatarHairStyle.bobWave);
      expect(mika.hairColor, AvatarHairColor.peachCoral);
      expect(mika.outfitStyle, AvatarOutfitStyle.knitSweater);
      expect(mika.outfitColor, AvatarOutfitColor.lavender);
      expect(mika.faceDetail, AvatarFaceDetail.softBlush);
      expect(mika.accessory, AvatarAccessory.none);
      expect(mika.backdrop, AvatarBackdrop.lilacDream);

      final luna = AvatarConfig.fromFemalePreset(MascotCharacter.lilacWave);
      expect(luna.basePreset, 'lilacWave');
      expect(luna.hairStyle, AvatarHairStyle.longFlow);
      expect(luna.hairColor, AvatarHairColor.lilacPastel);
      expect(luna.outfitStyle, AvatarOutfitStyle.knitSweater);
      expect(luna.outfitColor, AvatarOutfitColor.butterCream);
      expect(luna.faceDetail, AvatarFaceDetail.softBlush);
      expect(luna.accessory, AvatarAccessory.none);
      expect(luna.backdrop, AvatarBackdrop.lilacDream);

      final chloe = AvatarConfig.fromFemalePreset(MascotCharacter.sunnyBlonde);
      expect(chloe.basePreset, 'sunnyBlonde');
      expect(chloe.hairStyle, AvatarHairStyle.longFlow);
      expect(chloe.hairColor, AvatarHairColor.sunnyBlonde);
      expect(chloe.outfitStyle, AvatarOutfitStyle.casualTee);
      expect(chloe.outfitColor, AvatarOutfitColor.butterCream);
      expect(chloe.faceDetail, AvatarFaceDetail.softBlush);
      expect(chloe.accessory, AvatarAccessory.none);
      expect(chloe.backdrop, AvatarBackdrop.peachSun);

      final sora = AvatarConfig.fromFemalePreset(MascotCharacter.twinBraids);
      expect(sora.basePreset, 'twinBraids');
      expect(sora.hairStyle, AvatarHairStyle.twinBraids);
      expect(sora.hairColor, AvatarHairColor.espresso);
      expect(sora.outfitStyle, AvatarOutfitStyle.knitSweater);
      expect(sora.outfitColor, AvatarOutfitColor.blushRose);
      expect(sora.faceDetail, AvatarFaceDetail.rosyBlush);
      expect(sora.accessory, AvatarAccessory.hairRibbon);
      expect(sora.backdrop, AvatarBackdrop.blushPink);
    });

    test('creates all 4 male presets with distinct basePreset and valid gender traits', () {
      final configs = PartnerAvatar.values
          .map(AvatarConfig.fromMalePreset)
          .toList();

      expect(configs.map((c) => c.basePreset).toSet().length, 4);
      for (final config in configs) {
        expect(config.gender, AvatarGender.male);
        expect(config.hairStyle.gender, AvatarGender.male);
        expect(
          AvatarFaceDetail.forGender(AvatarGender.male),
          contains(config.faceDetail),
        );
      }

      final leo = AvatarConfig.fromMalePreset(PartnerAvatar.skyBangs);
      expect(leo.basePreset, 'skyBangs');
      expect(leo.hairStyle, AvatarHairStyle.softBangs);
      expect(leo.hairColor, AvatarHairColor.midnightBlue);
      expect(leo.outfitStyle, AvatarOutfitStyle.knitSweater);
      expect(leo.outfitColor, AvatarOutfitColor.skyBlue);
      expect(leo.faceDetail, AvatarFaceDetail.none);
      expect(leo.accessory, AvatarAccessory.none);
      expect(leo.backdrop, AvatarBackdrop.skyMist);

      final kai = AvatarConfig.fromMalePreset(PartnerAvatar.mochaCurly);
      expect(kai.basePreset, 'mochaCurly');
      expect(kai.hairStyle, AvatarHairStyle.fluffyCurly);
      expect(kai.hairColor, AvatarHairColor.chestnut);
      expect(kai.outfitStyle, AvatarOutfitStyle.cozyHoodie);
      expect(kai.outfitColor, AvatarOutfitColor.sageMint);
      expect(kai.faceDetail, AvatarFaceDetail.none);
      expect(kai.accessory, AvatarAccessory.none);
      expect(kai.backdrop, AvatarBackdrop.sageCalm);

      final raka = AvatarConfig.fromMalePreset(PartnerAvatar.glassesNeat);
      expect(raka.basePreset, 'glassesNeat');
      expect(raka.hairStyle, AvatarHairStyle.neatPart);
      expect(raka.hairColor, AvatarHairColor.espresso);
      expect(raka.outfitStyle, AvatarOutfitStyle.collaredShirt);
      expect(raka.outfitColor, AvatarOutfitColor.butterCream);
      expect(raka.faceDetail, AvatarFaceDetail.none);
      expect(raka.accessory, AvatarAccessory.roundGlasses);
      expect(raka.backdrop, AvatarBackdrop.peachSun);

      final bima = AvatarConfig.fromMalePreset(PartnerAvatar.beanieChill);
      expect(bima.basePreset, 'beanieChill');
      expect(bima.hairStyle, AvatarHairStyle.beanieHair);
      expect(bima.hairColor, AvatarHairColor.caramel);
      expect(bima.outfitStyle, AvatarOutfitStyle.cozyHoodie);
      expect(bima.outfitColor, AvatarOutfitColor.charcoal);
      expect(bima.faceDetail, AvatarFaceDetail.none);
      expect(bima.accessory, AvatarAccessory.beanieHat);
      expect(bima.backdrop, AvatarBackdrop.midnightVelvet);
    });
  });

  group('Enum helpers and labels', () {
    test('gender-filtered hair styles and face details are properly partitioned', () {
      final femaleHair = AvatarHairStyle.forGender(AvatarGender.female);
      final maleHair = AvatarHairStyle.forGender(AvatarGender.male);

      expect(femaleHair.length, 6);
      expect(maleHair.length, 6);
      expect(femaleHair.toSet().intersection(maleHair.toSet()), isEmpty);
      expect(femaleHair.length + maleHair.length, AvatarHairStyle.values.length);

      final femaleDetails = AvatarFaceDetail.forGender(AvatarGender.female);
      final maleDetails = AvatarFaceDetail.forGender(AvatarGender.male);
      expect(femaleDetails, isNot(contains(AvatarFaceDetail.lightStubble)));
      expect(maleDetails, contains(AvatarFaceDetail.lightStubble));
      expect(femaleDetails.length, 5);
      expect(maleDetails.length, 6);
    });

    test('all avatar enums have non-empty Indonesian labels', () {
      for (final e in AvatarSkinTone.values) {
        expect(e.label.trim(), isNotEmpty);
      }
      for (final e in AvatarHairStyle.values) {
        expect(e.label.trim(), isNotEmpty);
      }
      for (final e in AvatarHairColor.values) {
        expect(e.label.trim(), isNotEmpty);
      }
      for (final e in AvatarOutfitStyle.values) {
        expect(e.label.trim(), isNotEmpty);
      }
      for (final e in AvatarOutfitColor.values) {
        expect(e.label.trim(), isNotEmpty);
      }
      for (final e in AvatarFaceDetail.values) {
        expect(e.label.trim(), isNotEmpty);
      }
      for (final e in AvatarAccessory.values) {
        expect(e.label.trim(), isNotEmpty);
      }
      for (final e in AvatarBackdrop.values) {
        expect(e.label.trim(), isNotEmpty);
      }
      for (final e in MascotVoiceStyle.values) {
        expect(e.label.trim(), isNotEmpty);
        expect(e.description.trim(), isNotEmpty);
      }
    });
  });

  group('Serialization (toMap / fromMap)', () {
    test('toMap exports exact 9 keys and round-trips through fromMap', () {
      final customFemale = AvatarConfig.fromFemalePreset(MascotCharacter.peachBob)
          .copyWith(
        skinTone: AvatarSkinTone.honey,
        hairStyle: AvatarHairStyle.cuteBun,
        hairColor: AvatarHairColor.roseBrown,
        outfitStyle: AvatarOutfitStyle.cardigan,
        outfitColor: AvatarOutfitColor.berryPink,
        faceDetail: AvatarFaceDetail.cuteFreckles,
        accessory: AvatarAccessory.tinyEarrings,
        backdrop: AvatarBackdrop.blushPink,
      );

      final map = customFemale.toMap();
      expect(
        map.keys.toSet(),
        equals({
          'basePreset',
          'skinTone',
          'hairStyle',
          'hairColor',
          'outfitStyle',
          'outfitColor',
          'faceDetail',
          'accessory',
          'backdrop',
        }),
      );

      final restored = AvatarConfig.fromMap(
        map,
        gender: AvatarGender.female,
        fallback: AvatarConfig.fromFemalePreset(MascotCharacter.lilacWave),
      );
      expect(restored, equals(customFemale));
      expect(restored.hashCode, equals(customFemale.hashCode));
    });

    test('fromMap handles null, unknown, corrupted types, and wrong-gender values safely', () {
      final femaleFallback =
          AvatarConfig.fromFemalePreset(MascotCharacter.peachBob);
      final maleFallback = AvatarConfig.fromMalePreset(PartnerAvatar.skyBangs);

      expect(
        AvatarConfig.fromMap(
          null,
          gender: AvatarGender.female,
          fallback: femaleFallback,
        ),
        equals(femaleFallback),
      );

      final corrupted = <String, dynamic>{
        'basePreset': 12345,
        'skinTone': 'unknown_tone',
        'hairStyle': 'softBangs', // male hair on female config!
        'hairColor': ['not-a-string'],
        'outfitStyle': 'invalid_outfit',
        'outfitColor': 'terracotta',
        'faceDetail': 'lightStubble', // male-only face detail on female config!
        'accessory': true,
        'backdrop': null,
      };

      final parsedFemale = AvatarConfig.fromMap(
        corrupted,
        gender: AvatarGender.female,
        fallback: femaleFallback,
      );

      expect(parsedFemale.gender, AvatarGender.female);
      expect(parsedFemale.basePreset, femaleFallback.basePreset);
      expect(parsedFemale.skinTone, femaleFallback.skinTone);
      expect(parsedFemale.hairStyle, femaleFallback.hairStyle);
      expect(parsedFemale.hairColor, femaleFallback.hairColor);
      expect(parsedFemale.outfitStyle, femaleFallback.outfitStyle);
      expect(parsedFemale.outfitColor, AvatarOutfitColor.terracotta);
      expect(parsedFemale.faceDetail, femaleFallback.faceDetail);
      expect(parsedFemale.accessory, femaleFallback.accessory);
      expect(parsedFemale.backdrop, femaleFallback.backdrop);

      final femaleHairOnMale = <String, dynamic>{
        'hairStyle': 'twinBraids',
        'faceDetail': 'lightStubble',
      };
      final parsedMale = AvatarConfig.fromMap(
        femaleHairOnMale,
        gender: AvatarGender.male,
        fallback: maleFallback,
      );
      expect(parsedMale.hairStyle, maleFallback.hairStyle);
      expect(parsedMale.faceDetail, AvatarFaceDetail.lightStubble);
    });
  });

  group('Couple Twinning & copyWith', () {
    test('matchOutfitColorFrom and matchBackdropFrom update only the matched field', () {
      final female = AvatarConfig.fromFemalePreset(MascotCharacter.twinBraids);
      final male = AvatarConfig.fromMalePreset(PartnerAvatar.mochaCurly);

      final twinnedOutfit = male.matchOutfitColorFrom(female);
      expect(twinnedOutfit.outfitColor, female.outfitColor);
      expect(twinnedOutfit.gender, male.gender);
      expect(twinnedOutfit.basePreset, male.basePreset);
      expect(twinnedOutfit.hairStyle, male.hairStyle);
      expect(twinnedOutfit.backdrop, male.backdrop);

      final twinnedBackdrop = male.matchBackdropFrom(female);
      expect(twinnedBackdrop.backdrop, female.backdrop);
      expect(twinnedBackdrop.outfitColor, male.outfitColor);
      expect(twinnedBackdrop.outfitStyle, male.outfitStyle);
    });
  });

  group('Randomizer', () {
    test('randomized(Random(42)) respects gender constraints across 20 runs', () {
      final random = Random(42);
      var female = AvatarConfig.fromFemalePreset(MascotCharacter.peachBob);
      var male = AvatarConfig.fromMalePreset(PartnerAvatar.skyBangs);

      final femaleHairSeen = <AvatarHairStyle>{};
      final maleHairSeen = <AvatarHairStyle>{};

      for (var i = 0; i < 20; i++) {
        female = female.randomized(random);
        expect(female.gender, AvatarGender.female);
        expect(female.basePreset, 'peachBob');
        expect(female.hairStyle.gender, AvatarGender.female);
        expect(
          AvatarFaceDetail.forGender(AvatarGender.female),
          contains(female.faceDetail),
        );
        femaleHairSeen.add(female.hairStyle);

        male = male.randomized(random);
        expect(male.gender, AvatarGender.male);
        expect(male.basePreset, 'skyBangs');
        expect(male.hairStyle.gender, AvatarGender.male);
        expect(
          AvatarFaceDetail.forGender(AvatarGender.male),
          contains(male.faceDetail),
        );
        maleHairSeen.add(male.hairStyle);
      }

      expect(femaleHairSeen.length, greaterThan(1));
      expect(maleHairSeen.length, greaterThan(1));
    });
  });

  group('MascotVoiceStyle', () {
    test('fromStorageKey parses valid, invalid, and null values safely', () {
      expect(
        MascotVoiceStyle.fromStorageKey('sweetRomantic'),
        MascotVoiceStyle.sweetRomantic,
      );
      expect(
        MascotVoiceStyle.fromStorageKey('cheerfulBright'),
        MascotVoiceStyle.cheerfulBright,
      );
      expect(
        MascotVoiceStyle.fromStorageKey('calmWarm'),
        MascotVoiceStyle.calmWarm,
      );
      expect(
        MascotVoiceStyle.fromStorageKey(null),
        MascotVoiceStyle.sweetRomantic,
      );
      expect(
        MascotVoiceStyle.fromStorageKey(99),
        MascotVoiceStyle.sweetRomantic,
      );
      expect(
        MascotVoiceStyle.fromStorageKey('unknownStyle'),
        MascotVoiceStyle.sweetRomantic,
      );
    });
  });
}
