import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/domain/avatar_config.dart';
import 'package:siklus/domain/cycle_mascot.dart';
import 'package:siklus/domain/cycle_profile.dart';

void main() {
  group('CycleProfile', () {
    test('constructs with defaults and fromMap deserializes correctly', () {
      const direct = CycleProfile(
        id: 'p0',
        ownerUid: 'user-0',
        memberUids: ['user-0'],
        name: 'Default Profile',
      );
      expect(direct.defaultCycleLength, 28);
      expect(direct.defaultPeriodLength, 5);
      expect(direct.partnerName, '');
      expect(direct.selectedMascot, MascotCharacter.peachBob);
      expect(direct.partnerAvatar, PartnerAvatar.skyBangs);
      expect(direct.anniversaryDate, isNull);

      final profile = CycleProfile.fromMap('p1', {
        'ownerUid': 'user-1',
        'memberUids': ['user-1', 'user-2'],
        'name': 'My Cycle',
        'partnerName': 'Love',
        'defaultCycleLength': 30,
        'defaultPeriodLength': 6,
        'selectedMascot': 'babyDino',
        'partnerAvatar': 'beanieChill',
        'anniversaryDate': '2024-05-20',
      });

      expect(profile.id, 'p1');
      expect(profile.ownerUid, 'user-1');
      expect(profile.memberUids, ['user-1', 'user-2']);
      expect(profile.name, 'My Cycle');
      expect(profile.partnerName, 'Love');
      expect(profile.defaultCycleLength, 30);
      expect(profile.defaultPeriodLength, 6);
      expect(profile.selectedMascot, MascotCharacter.sunnyBlonde);
      expect(profile.partnerAvatar, PartnerAvatar.beanieChill);
      expect(profile.anniversaryDate, DateTime(2024, 5, 20));
    });

    test('fromMap uses defaults when optional fields missing', () {
      final profile = CycleProfile.fromMap('p2', {
        'ownerUid': 'user-3',
      });

      expect(profile.id, 'p2');
      expect(profile.ownerUid, 'user-3');
      expect(profile.memberUids, isEmpty);
      expect(profile.name, '');
      expect(profile.partnerName, '');
      expect(profile.defaultCycleLength, 28);
      expect(profile.defaultPeriodLength, 5);
      expect(profile.selectedMascot, MascotCharacter.peachBob);
      expect(profile.partnerAvatar, PartnerAvatar.skyBangs);
      expect(profile.anniversaryDate, isNull);
    });

    test('copyWith and equality cover selectedMascot and partnerAvatar', () {
      const base = CycleProfile(
        id: 'p3',
        ownerUid: 'u3',
        memberUids: ['u3'],
        name: 'Profile',
      );
      final updated = base.copyWith(
        partnerName: 'Dear',
        selectedMascot: MascotCharacter.twinBraids,
        partnerAvatar: PartnerAvatar.mochaCurly,
        anniversaryDate: DateTime(2023, 1, 1),
      );
      expect(updated.partnerName, 'Dear');
      expect(updated.selectedMascot, MascotCharacter.twinBraids);
      expect(updated.partnerAvatar, PartnerAvatar.mochaCurly);
      expect(updated.anniversaryDate, DateTime(2023, 1, 1));
      expect(updated == base, isFalse);
      expect(updated == updated.copyWith(), isTrue);
    });

    test('legacy profile without avatar configs resolves via presets and default name/voice', () {
      final legacy = CycleProfile.fromMap('legacy-1', {
        'ownerUid': 'u1',
        'memberUids': ['u1', 'u2'],
        'name': 'Nata',
        'selectedMascot': 'lilacWave',
        'partnerAvatar': 'glassesNeat',
      });

      expect(legacy.femaleAvatarConfig, isNull);
      expect(legacy.maleAvatarConfig, isNull);
      expect(legacy.mascotCustomName, '');
      expect(legacy.mascotVoiceStyle, MascotVoiceStyle.sweetRomantic);
      expect(
        legacy.resolvedFemaleAvatar,
        AvatarConfig.fromFemalePreset(MascotCharacter.lilacWave),
      );
      expect(
        legacy.resolvedMaleAvatar,
        AvatarConfig.fromMalePreset(PartnerAvatar.glassesNeat),
      );
      expect(legacy.resolvedMascotName, 'Luna');
    });

    test('fromMap parses custom avatar configs, mascotCustomName, and mascotVoiceStyle defensively', () {
      final customFemale = AvatarConfig.fromFemalePreset(MascotCharacter.peachBob)
          .copyWith(
        hairColor: AvatarHairColor.midnightBlue,
        accessory: AvatarAccessory.roundGlasses,
      );
      final customMale = AvatarConfig.fromMalePreset(PartnerAvatar.skyBangs)
          .copyWith(
        outfitColor: AvatarOutfitColor.sageMint,
        faceDetail: AvatarFaceDetail.lightStubble,
      );

      final profile = CycleProfile.fromMap('custom-1', {
        'ownerUid': 'u1',
        'memberUids': ['u1', 'u2'],
        'name': 'Nata',
        'selectedMascot': 'peachBob',
        'partnerAvatar': 'skyBangs',
        'femaleAvatarConfig': {
          ...customFemale.toMap(),
          'faceDetail': 'lightStubble', // invalid for female -> fallback
        },
        'maleAvatarConfig': customMale.toMap(),
        'mascotCustomName': '  Mochi  ',
        'mascotVoiceStyle': 'cheerfulBright',
      });

      expect(profile.femaleAvatarConfig, customFemale);
      expect(profile.resolvedFemaleAvatar, customFemale);
      expect(profile.maleAvatarConfig, customMale);
      expect(profile.resolvedMaleAvatar, customMale);
      expect(profile.mascotCustomName, 'Mochi');
      expect(profile.resolvedMascotName, 'Mochi');
      expect(profile.mascotVoiceStyle, MascotVoiceStyle.cheerfulBright);

      // Invalid voiceStyle falls back to sweetRomantic; blank custom name falls back to character displayName
      final fallback = CycleProfile.fromMap('custom-2', {
        'ownerUid': 'u1',
        'selectedMascot': 'twinBraids',
        'mascotCustomName': '   ',
        'mascotVoiceStyle': 'unknownStyle',
      });
      expect(fallback.mascotVoiceStyle, MascotVoiceStyle.sweetRomantic);
      expect(fallback.resolvedMascotName, 'Sora');
    });

    test('copyWith, equality, and hashCode include modular avatar fields', () {
      const base = CycleProfile(
        id: 'p4',
        ownerUid: 'u4',
        memberUids: ['u4'],
        name: 'Profile',
      );
      final female = AvatarConfig.fromFemalePreset(MascotCharacter.sunnyBlonde);
      final male = AvatarConfig.fromMalePreset(PartnerAvatar.beanieChill);

      final withFemale = base.copyWith(femaleAvatarConfig: female);
      final withMale = base.copyWith(maleAvatarConfig: male);
      final withName = base.copyWith(mascotCustomName: 'Boba');
      final withVoice = base.copyWith(mascotVoiceStyle: MascotVoiceStyle.calmWarm);

      expect(withFemale, isNot(equals(base)));
      expect(withFemale.hashCode, isNot(equals(base.hashCode)));
      expect(withMale, isNot(equals(base)));
      expect(withName, isNot(equals(base)));
      expect(withVoice, isNot(equals(base)));

      final full = base.copyWith(
        femaleAvatarConfig: female,
        maleAvatarConfig: male,
        mascotCustomName: 'Boba',
        mascotVoiceStyle: MascotVoiceStyle.calmWarm,
      );
      expect(full, equals(full.copyWith()));
      expect(full.hashCode, equals(full.copyWith().hashCode));
    });
  });
}
