import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/data/invite_code.dart';
import 'package:siklus/data/profile_repository.dart';
import 'package:siklus/domain/avatar_config.dart';
import 'package:siklus/domain/cycle_mascot.dart';

void main() {
  late FakeFirebaseFirestore db;
  late ProfileRepository repo;

  setUp(() {
    db = FakeFirebaseFirestore();
    repo = ProfileRepository(db, random: Random(42));
  });

  test('createProfile creates profile with owner as sole member and sets active profile', () async {
    final id = await repo.createProfile(uid: 'alice', name: '  Alice ');
    final profile = await db.collection('profiles').doc(id).get();
    expect(profile.data()!['ownerUid'], 'alice');
    expect(profile.data()!['memberUids'], ['alice']);
    expect(profile.data()!['name'], 'Alice');
    expect(profile.data()!['defaultCycleLength'], 28);
    expect(await repo.watchActiveProfileId('alice').first, id);
    final model = await repo.watchProfile(id).first;
    expect(model!.memberUids, ['alice']);
  });

  test('createInvite stores an 8-char 24h single-use invite pointing at the profile', () async {
    final now = DateTime(2026, 10, 15, 10);
    final code = await repo.createInvite(uid: 'alice', profileId: 'p1', now: now);
    final invite = await db.collection('invites').doc(code).get();
    expect(code.length, kInviteCodeLength);
    expect(invite.data()!['profileId'], 'p1');
    expect(invite.data()!['createdBy'], 'alice');
    expect(invite.data()!['usedBy'], isNull);
    expect((invite.data()!['expiresAt'] as Timestamp).toDate(), now.add(const Duration(hours: 24)));
  });

  test('joinWithCode adds the user, consumes the invite, and blocks reuse', () async {
    final id = await repo.createProfile(uid: 'alice', name: 'Alice');
    final now = DateTime(2026, 10, 15, 10);
    final code = await repo.createInvite(uid: 'alice', profileId: id, now: now);

    await repo.joinWithCode(uid: 'bob', rawCode: code.toLowerCase(), now: now);

    final profile = await db.collection('profiles').doc(id).get();
    expect(profile.data()!['memberUids'], ['alice', 'bob']);
    expect(profile.data()!['joinedWithCode'], code);
    expect(await repo.watchActiveProfileId('bob').first, id);

    final invite = await db.collection('invites').doc(code).get();
    expect(invite.data()!['usedBy'], 'bob');

    // Second use of the same invite is rejected
    await expectLater(
      () => repo.joinWithCode(uid: 'charlie', rawCode: code, now: now),
      throwsA(
        isA<JoinException>()
            .having((e) => e.message, 'message', 'Kode undangan sudah digunakan.'),
      ),
    );
  });

  test('joinWithCode lets an already-member user switch back without rewriting joinedWithCode', () async {
    final id = await repo.createProfile(uid: 'alice', name: 'Alice');
    final now = DateTime(2026, 10, 15, 10);
    final code = await repo.createInvite(uid: 'alice', profileId: id, now: now);

    await repo.joinWithCode(uid: 'alice', rawCode: code, now: now);

    final profile = await db.collection('profiles').doc(id).get();
    expect(profile.data()!['joinedWithCode'], isNull);
    expect(await repo.watchActiveProfileId('alice').first, id);
  });

  test('joinWithCode rejects unknown codes', () async {
    expect(
      () => repo.joinWithCode(uid: 'bob', rawCode: 'ZZZZZZZZ'),
      throwsA(isA<JoinException>().having((e) => e.message, 'message', 'Kode undangan tidak ditemukan.')),
    );
  });

  test('joinWithCode rejects expired codes', () async {
    final created = DateTime(2026, 10, 15, 10);
    final code = await repo.createInvite(uid: 'alice', profileId: 'p1', now: created);
    expect(
      () => repo.joinWithCode(uid: 'bob', rawCode: code, now: created.add(const Duration(hours: 25))),
      throwsA(isA<JoinException>().having((e) => e.message, 'message', 'Kode undangan sudah kedaluwarsa.')),
    );
  });

  test('removePartner and leaveProfile update membership cleanly', () async {
    final id = await repo.createProfile(uid: 'alice', name: 'Alice');
    final now = DateTime(2026, 10, 15, 10);
    final code = await repo.createInvite(uid: 'alice', profileId: id, now: now);
    await repo.joinWithCode(uid: 'bob', rawCode: code, now: now);

    await repo.leaveProfile(profileId: id, uid: 'bob');
    var profile = await db.collection('profiles').doc(id).get();
    expect(profile.data()!['memberUids'], ['alice']);
    expect(await repo.watchActiveProfileId('bob').first, isNull);

    final code2 = await repo.createInvite(uid: 'alice', profileId: id, now: now);
    await repo.joinWithCode(uid: 'bob', rawCode: code2, now: now);
    await repo.removePartner(profileId: id, ownerUid: 'alice');
    profile = await db.collection('profiles').doc(id).get();
    expect(profile.data()!['memberUids'], ['alice']);
  });

  group('updateAvatarStudio', () {
    test('persists studio fields atomically and syncs legacy selectedMascot & partnerAvatar', () async {
      final id = await repo.createProfile(uid: 'alice', name: 'Alice');
      final femaleAvatar = AvatarConfig.fromFemalePreset(MascotCharacter.lilacWave).copyWith(
        hairStyle: AvatarHairStyle.highPonytail,
        hairColor: AvatarHairColor.roseBrown,
        outfitStyle: AvatarOutfitStyle.cardigan,
        outfitColor: AvatarOutfitColor.berryPink,
        faceDetail: AvatarFaceDetail.cuteFreckles,
        accessory: AvatarAccessory.hairRibbon,
        backdrop: AvatarBackdrop.blushPink,
      );
      final maleAvatar = AvatarConfig.fromMalePreset(PartnerAvatar.mochaCurly).copyWith(
        skinTone: AvatarSkinTone.caramel,
        hairStyle: AvatarHairStyle.layeredShort,
        outfitStyle: AvatarOutfitStyle.collaredShirt,
        outfitColor: AvatarOutfitColor.berryPink,
        faceDetail: AvatarFaceDetail.lightStubble,
        accessory: AvatarAccessory.squareGlasses,
        backdrop: AvatarBackdrop.blushPink,
      );

      await repo.updateAvatarStudio(
        profileId: id,
        femaleAvatar: femaleAvatar,
        maleAvatar: maleAvatar,
        mascotCustomName: '  Mochi Sayang  ',
        mascotVoiceStyle: MascotVoiceStyle.cheerfulBright,
      );

      final snap = await db.collection('profiles').doc(id).get();
      final data = snap.data()!;
      expect(data['femaleAvatarConfig'], femaleAvatar.toMap());
      expect(data['maleAvatarConfig'], maleAvatar.toMap());
      expect(data['mascotCustomName'], 'Mochi Sayang');
      expect(data['mascotVoiceStyle'], 'cheerfulBright');
      expect(data['selectedMascot'], 'lilacWave');
      expect(data['partnerAvatar'], 'mochaCurly');
    });

    test('truncates mascotCustomName by 24 Unicode code points without splitting surrogates and normalizes legacy basePreset', () async {
      final id = await repo.createProfile(uid: 'alice', name: 'Alice');
      final femaleAvatar = AvatarConfig.fromFemalePreset(MascotCharacter.peachBob)
          .copyWith(basePreset: 'mochiKitten');
      final maleAvatar = AvatarConfig.fromMalePreset(PartnerAvatar.skyBangs)
          .copyWith(basePreset: 'legacyUnknown');

      await repo.updateAvatarStudio(
        profileId: id,
        femaleAvatar: femaleAvatar,
        maleAvatar: maleAvatar,
        mascotCustomName: '   abcdefghijklmnopqrstuvwxyz12345   ',
        mascotVoiceStyle: MascotVoiceStyle.sweetRomantic,
      );

      var snap = await db.collection('profiles').doc(id).get();
      expect(snap.data()!['mascotCustomName'], 'abcdefghijklmnopqrstuvwx');
      expect((snap.data()!['mascotCustomName'] as String).runes.length, 24);
      expect(snap.data()!['selectedMascot'], MascotCharacter.peachBob.name);
      expect(snap.data()!['partnerAvatar'], PartnerAvatar.skyBangs.name);

      // 24 single-codepoint emojis should all be preserved without dropping at 12
      final twentyFourEmojis = '🌸' * 24;
      await repo.updateAvatarStudio(
        profileId: id,
        femaleAvatar: femaleAvatar,
        maleAvatar: maleAvatar,
        mascotCustomName: '$twentyFourEmojis extra',
        mascotVoiceStyle: MascotVoiceStyle.calmWarm,
      );

      snap = await db.collection('profiles').doc(id).get();
      final savedEmojiName = snap.data()!['mascotCustomName'] as String;
      expect(savedEmojiName.runes.length, 24);
      expect(savedEmojiName, twentyFourEmojis);

      // Surrogate-pair emoji right at the 24th rune boundary is preserved intact
      const boundaryEmojiName = '12345678901234567890123🌸extra';
      await repo.updateAvatarStudio(
        profileId: id,
        femaleAvatar: femaleAvatar,
        maleAvatar: maleAvatar,
        mascotCustomName: boundaryEmojiName,
        mascotVoiceStyle: MascotVoiceStyle.calmWarm,
      );

      snap = await db.collection('profiles').doc(id).get();
      final savedBoundaryName = snap.data()!['mascotCustomName'] as String;
      expect(savedBoundaryName.runes.length, 24);
      expect(savedBoundaryName, '12345678901234567890123🌸');
      // Verify surrogate pairs are balanced (every high surrogate is paired with a low surrogate)
      expect(String.fromCharCodes(savedBoundaryName.runes), savedBoundaryName);
    });

    test('round-trips via watchProfile returning resolved avatars, name, and voice style', () async {
      final id = await repo.createProfile(uid: 'alice', name: 'Alice');
      final femaleAvatar = AvatarConfig.fromFemalePreset(MascotCharacter.twinBraids).copyWith(
        skinTone: AvatarSkinTone.honey,
        outfitColor: AvatarOutfitColor.sageMint,
        accessory: AvatarAccessory.headband,
      );
      final maleAvatar = AvatarConfig.fromMalePreset(PartnerAvatar.beanieChill).copyWith(
        hairColor: AvatarHairColor.espresso,
        outfitColor: AvatarOutfitColor.sageMint,
        accessory: AvatarAccessory.roundGlasses,
      );

      await repo.updateAvatarStudio(
        profileId: id,
        femaleAvatar: femaleAvatar,
        maleAvatar: maleAvatar,
        mascotCustomName: '  Sora Kecil ',
        mascotVoiceStyle: MascotVoiceStyle.calmWarm,
      );

      final profile = await repo.watchProfile(id).first;
      expect(profile, isNotNull);
      expect(profile!.selectedMascot, MascotCharacter.twinBraids);
      expect(profile.partnerAvatar, PartnerAvatar.beanieChill);
      expect(profile.resolvedFemaleAvatar, femaleAvatar);
      expect(profile.resolvedMaleAvatar, maleAvatar);
      expect(profile.resolvedMascotName, 'Sora Kecil');
      expect(profile.mascotVoiceStyle, MascotVoiceStyle.calmWarm);

      // Clearing custom name falls back to base preset display name
      await repo.updateAvatarStudio(
        profileId: id,
        femaleAvatar: femaleAvatar,
        maleAvatar: maleAvatar,
        mascotCustomName: '   ',
        mascotVoiceStyle: MascotVoiceStyle.sweetRomantic,
      );

      final cleared = await repo.watchProfile(id).first;
      expect(cleared!.mascotCustomName, '');
      expect(cleared.resolvedMascotName, MascotCharacter.twinBraids.displayName);
      expect(cleared.mascotVoiceStyle, MascotVoiceStyle.sweetRomantic);
    });
  });
}
