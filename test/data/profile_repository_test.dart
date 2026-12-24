import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/data/invite_code.dart';
import 'package:siklus/data/profile_repository.dart';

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
}
