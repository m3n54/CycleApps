import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/data/profile_repository.dart';

class _ThrowingBatchFirestore extends FakeFirebaseFirestore {
  _ThrowingBatchFirestore(this.errorCode);
  final String errorCode;

  @override
  WriteBatch batch() => _ThrowingWriteBatch(super.batch(), errorCode);
}

class _ThrowingWriteBatch implements WriteBatch {
  _ThrowingWriteBatch(this._inner, this.errorCode);
  final WriteBatch _inner;
  final String errorCode;

  @override
  Future<void> commit() => Future.error(
        FirebaseException(plugin: 'cloud_firestore', code: errorCode),
      );

  @override
  void delete(DocumentReference<Object?> document) => _inner.delete(document);

  @override
  void set<T>(
    DocumentReference<T> document,
    T data, [
    SetOptions? options,
  ]) =>
      _inner.set(document, data, options);

  @override
  void update<T>(DocumentReference<T> document, T data) =>
      _inner.update(document, data);
}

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

  test('createInvite stores a 24h invite with usedBy null pointing at the profile', () async {
    final now = DateTime(2026, 10, 15, 10);
    final code = await repo.createInvite(uid: 'alice', profileId: 'p1', now: now);
    final invite = await db.collection('invites').doc(code).get();
    expect(code.length, 6);
    expect(invite.data()!['profileId'], 'p1');
    expect(invite.data()!['createdBy'], 'alice');
    expect(invite.data()!.containsKey('usedBy'), isTrue);
    expect(invite.data()!['usedBy'], isNull);
    expect((invite.data()!['expiresAt'] as Timestamp).toDate(), now.add(const Duration(hours: 24)));
  });

  test('joinWithCode adds the user, marks invite used, and switches active profile', () async {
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
  });

  test('joinWithCode accepts legacy invite missing usedBy field', () async {
    final id = await repo.createProfile(uid: 'alice', name: 'Alice');
    final now = DateTime(2026, 10, 15, 10);
    await db.collection('invites').doc('LEG234').set({
      'profileId': id,
      'createdBy': 'alice',
      'expiresAt': Timestamp.fromDate(now.add(const Duration(hours: 24))),
    });

    await repo.joinWithCode(uid: 'bob', rawCode: 'LEG234', now: now);

    final profile = await db.collection('profiles').doc(id).get();
    expect(profile.data()!['memberUids'], ['alice', 'bob']);
    final invite = await db.collection('invites').doc('LEG234').get();
    expect(invite.data()!['usedBy'], 'bob');
  });

  test('joinWithCode rejects unknown codes', () async {
    expect(
      () => repo.joinWithCode(uid: 'bob', rawCode: 'ZZZZZZ'),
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

  test('joinWithCode rejects already consumed invite', () async {
    final id = await repo.createProfile(uid: 'alice', name: 'Alice');
    final now = DateTime(2026, 10, 15, 10);
    final code = await repo.createInvite(uid: 'alice', profileId: id, now: now);
    await repo.joinWithCode(uid: 'bob', rawCode: code, now: now);

    expect(
      () => repo.joinWithCode(uid: 'charlie', rawCode: code, now: now),
      throwsA(isA<JoinException>().having((e) => e.message, 'message', 'Kode undangan sudah digunakan.')),
    );
  });

  test('joinWithCode rejects creator joining own profile', () async {
    final id = await repo.createProfile(uid: 'alice', name: 'Alice');
    final now = DateTime(2026, 10, 15, 10);
    final code = await repo.createInvite(uid: 'alice', profileId: id, now: now);

    expect(
      () => repo.joinWithCode(uid: 'alice', rawCode: code, now: now),
      throwsA(isA<JoinException>().having((e) => e.message, 'message', 'Anda sudah tergabung di profil ini.')),
    );
  });

  test('joinWithCode rejects malformed invite fields', () async {
    final now = DateTime(2026, 10, 15, 10);
    await db.collection('invites').doc('BAD234').set({
      'profileId': 'p1',
      'createdBy': 'alice',
      'expiresAt': 'invalid',
      'usedBy': null,
    });
    expect(
      () => repo.joinWithCode(uid: 'bob', rawCode: 'BAD234', now: now),
      throwsA(isA<JoinException>().having((e) => e.message, 'message', 'Kode undangan tidak valid.')),
    );

    await db.collection('invites').doc('BAD235').set({
      'profileId': '',
      'createdBy': 'alice',
      'expiresAt': Timestamp.fromDate(now.add(const Duration(hours: 2))),
      'usedBy': null,
    });
    expect(
      () => repo.joinWithCode(uid: 'bob', rawCode: 'BAD235', now: now),
      throwsA(isA<JoinException>().having((e) => e.message, 'message', 'Kode undangan tidak valid.')),
    );
  });

  Future<ProfileRepository> repoWithThrowingBatch(
    String errorCode,
    DateTime now,
  ) async {
    final throwingDb = _ThrowingBatchFirestore(errorCode);
    await throwingDb.collection('profiles').doc('p1').set({
      'ownerUid': 'alice',
      'memberUids': ['alice'],
      'name': 'Alice',
    });
    await throwingDb.collection('invites').doc('ABC234').set({
      'profileId': 'p1',
      'createdBy': 'alice',
      'expiresAt': Timestamp.fromDate(now.add(const Duration(hours: 2))),
      'usedBy': null,
    });
    return ProfileRepository(throwingDb);
  }

  test('joinWithCode maps permission-denied to JoinException', () async {
    final now = DateTime(2026, 10, 15, 10);
    final deniedRepo = await repoWithThrowingBatch('permission-denied', now);

    expect(
      () => deniedRepo.joinWithCode(uid: 'charlie', rawCode: 'ABC234', now: now),
      throwsA(
        isA<JoinException>().having(
          (e) => e.message,
          'message',
          'Gagal bergabung. Pastikan Anda belum tergabung dan kode belum digunakan.',
        ),
      ),
    );
  });

  test('joinWithCode rethrows non-permission-denied FirebaseException', () async {
    final now = DateTime(2026, 10, 15, 10);
    final unavailableRepo = await repoWithThrowingBatch('unavailable', now);

    expect(
      () => unavailableRepo.joinWithCode(uid: 'charlie', rawCode: 'ABC234', now: now),
      throwsA(
        isA<FirebaseException>().having((e) => e.code, 'code', 'unavailable'),
      ),
    );
  });

  test('removeMember removes memberUid and rejects empty memberUid', () async {
    final id = await repo.createProfile(uid: 'alice', name: 'Alice');
    final now = DateTime(2026, 10, 15, 10);
    final code = await repo.createInvite(uid: 'alice', profileId: id, now: now);
    await repo.joinWithCode(uid: 'bob', rawCode: code, now: now);

    await repo.removeMember(profileId: id, memberUid: 'bob');
    final profile = await db.collection('profiles').doc(id).get();
    expect(profile.data()!['memberUids'], ['alice']);

    expect(() => repo.removeMember(profileId: id, memberUid: ''), throwsArgumentError);
    expect(() => repo.removeMember(profileId: id, memberUid: '   '), throwsArgumentError);
  });

  test('leaveProfile removes uid from memberUids and clears activeProfileId', () async {
    final id = await repo.createProfile(uid: 'alice', name: 'Alice');
    final now = DateTime(2026, 10, 15, 10);
    final code = await repo.createInvite(uid: 'alice', profileId: id, now: now);
    await repo.joinWithCode(uid: 'bob', rawCode: code, now: now);

    expect(await repo.watchActiveProfileId('bob').first, id);

    await repo.leaveProfile(uid: 'bob', profileId: id);
    final profile = await db.collection('profiles').doc(id).get();
    expect(profile.data()!['memberUids'], ['alice']);
    expect(await repo.watchActiveProfileId('bob').first, isNull);

    expect(() => repo.leaveProfile(uid: '', profileId: id), throwsArgumentError);
  });
}
