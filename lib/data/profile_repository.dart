import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/couple_care.dart';
import '../domain/couple_interaction.dart';
import '../domain/cycle_mascot.dart';
import '../domain/cycle_profile.dart';
import '../domain/date_key.dart';
import 'invite_code.dart';

class JoinException implements Exception {
  const JoinException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ProfileRepository {
  ProfileRepository(this._db, {this.random});

  final FirebaseFirestore _db;
  final Random? random;

  static const inviteValidity = Duration(hours: 24);

  DocumentReference<Map<String, dynamic>> _user(String uid) => _db.collection('users').doc(uid);
  DocumentReference<Map<String, dynamic>> _profile(String id) => _db.collection('profiles').doc(id);

  Stream<String?> watchActiveProfileId(String uid) =>
      _user(uid).snapshots().map((s) => s.data()?['activeProfileId'] as String?);

  Stream<CycleProfile?> watchProfile(String profileId) => _profile(profileId)
      .snapshots()
      .map((s) => s.exists ? CycleProfile.fromMap(s.id, s.data()!) : null);

  Future<String> createProfile({required String uid, required String name}) async {
    final ref = _db.collection('profiles').doc();
    final batch = _db.batch()
      ..set(ref, {
        'ownerUid': uid,
        'memberUids': [uid],
        'name': name.trim(),
        'defaultCycleLength': 28,
        'defaultPeriodLength': 5,
        'createdAt': FieldValue.serverTimestamp(),
      })
      ..set(_user(uid), {'activeProfileId': ref.id}, SetOptions(merge: true));
    await batch.commit();
    return ref.id;
  }

  Future<String> createInvite({required String uid, required String profileId, DateTime? now}) async {
    final code = generateInviteCode(random: random);
    final expiresAt = (now ?? DateTime.now()).add(inviteValidity);
    await _db.collection('invites').doc(code).set({
      'profileId': profileId,
      'createdBy': uid,
      'expiresAt': Timestamp.fromDate(expiresAt),
      'usedBy': null,
    });
    return code;
  }

  Future<void> joinWithCode({required String uid, required String rawCode, DateTime? now}) async {
    final code = normalizeInviteCode(rawCode);
    if (code.isEmpty) throw const JoinException('Kode undangan tidak ditemukan.');
    final inviteRef = _db.collection('invites').doc(code);
    final invite = await inviteRef.get();
    if (!invite.exists) throw const JoinException('Kode undangan tidak ditemukan.');

    final data = invite.data();
    if (data == null) throw const JoinException('Kode undangan tidak ditemukan.');
    if (data['usedBy'] != null) {
      throw const JoinException('Kode undangan sudah digunakan.');
    }

    final rawExpiresAt = data['expiresAt'];
    final rawProfileId = data['profileId'];
    if (rawExpiresAt is! Timestamp || rawProfileId is! String || rawProfileId.isEmpty) {
      throw const JoinException('Kode undangan tidak valid.');
    }

    if ((now ?? DateTime.now()).isAfter(rawExpiresAt.toDate())) {
      throw const JoinException('Kode undangan sudah kedaluwarsa.');
    }

    if (data['createdBy'] == uid) {
      throw const JoinException('Anda sudah tergabung di profil ini.');
    }

    final batch = _db.batch()
      ..update(_profile(rawProfileId), {
        'memberUids': FieldValue.arrayUnion([uid]),
        'joinedWithCode': code, // dibaca Security Rules untuk validasi
      })
      ..update(inviteRef, {'usedBy': uid})
      ..set(_user(uid), {'activeProfileId': rawProfileId}, SetOptions(merge: true));

    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const JoinException(
          'Gagal bergabung. Pastikan Anda belum tergabung dan kode belum digunakan.',
        );
      }
      rethrow;
    }
  }

  Future<void> removeMember({
    required String profileId,
    required String memberUid,
  }) {
    if (memberUid.trim().isEmpty) {
      throw ArgumentError.value(memberUid, 'memberUid', 'must not be empty');
    }
    return _profile(profileId).update({
      'memberUids': FieldValue.arrayRemove([memberUid]),
    });
  }

  Future<void> leaveProfile({
    required String uid,
    required String profileId,
  }) {
    if (uid.trim().isEmpty) {
      throw ArgumentError.value(uid, 'uid', 'must not be empty');
    }
    final batch = _db.batch()
      ..update(_profile(profileId), {
        'memberUids': FieldValue.arrayRemove([uid]),
      })
      ..set(_user(uid), {'activeProfileId': null}, SetOptions(merge: true));
    return batch.commit();
  }

  Future<void> sendSignal({required String profileId, required CoupleSignal? signal}) =>
      _profile(profileId).update({
        'activeSignal': signal?.name,
        'signalUpdatedAt': FieldValue.serverTimestamp(),
        'signalReaction': null,
      });

  Future<void> sendReaction({required String profileId, required PartnerReaction? reaction}) =>
      _profile(profileId).update({
        'signalReaction': reaction?.name,
      });

  Stream<List<CoupleInteraction>> watchInteractions(String profileId, {int limit = 200}) {
    return _db
        .collection('profiles')
        .doc(profileId)
        .collection('interactions')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CoupleInteraction.fromMap(doc.id, doc.data()))
            .toList());
  }

  Future<String> sendInteraction({
    required String profileId,
    required String senderUid,
    required String senderName,
    required String emoji,
    required String text,
    String? customNote,
    DateTime? now,
  }) async {
    final interactionRef = _db
        .collection('profiles')
        .doc(profileId)
        .collection('interactions')
        .doc();
    final createdAt = (now ?? DateTime.now()).toUtc();
    final interaction = CoupleInteraction(
      id: interactionRef.id,
      senderUid: senderUid,
      senderName: senderName,
      emoji: emoji,
      text: text,
      customNote: customNote,
      createdAt: createdAt,
    );
    final timestamp = createdAt.toIso8601String();
    final lastInteractionMap = <String, dynamic>{
      'id': interactionRef.id,
      'senderUid': senderUid,
      'senderName': senderName,
      'emoji': emoji,
      'text': text,
      'customNote': ?customNote,
      'createdAt': timestamp,
    };

    final batch = _db.batch()
      ..set(interactionRef, interaction.toMap())
      ..update(_profile(profileId), {
        'lastInteraction': lastInteractionMap,
      });
    await batch.commit();

    return interactionRef.id;
  }

  Future<void> replyInteraction({
    required String profileId,
    required String interactionId,
    required String replyEmoji,
    required String replyText,
    DateTime? now,
  }) async {
    final repliedAtStr = (now ?? DateTime.now()).toUtc().toIso8601String();
    final interactionRef = _db
        .collection('profiles')
        .doc(profileId)
        .collection('interactions')
        .doc(interactionId);
    await interactionRef.update({
      'replyEmoji': replyEmoji,
      'replyText': replyText,
      'repliedAt': repliedAtStr,
      'isRead': true,
    });

    try {
      await _db.runTransaction((tx) async {
        final profileRef = _profile(profileId);
        final profileDoc = await tx.get(profileRef);
        final lastInteraction = profileDoc.data()?['lastInteraction'];
        if (lastInteraction is Map && lastInteraction['id'] == interactionId) {
          final updated = Map<String, dynamic>.from(lastInteraction)
            ..['replyEmoji'] = replyEmoji
            ..['replyText'] = replyText
            ..['repliedAt'] = repliedAtStr;
          tx.update(profileRef, {'lastInteraction': updated});
        }
      });
    } catch (_) {
      // Best effort update on cached lastInteraction in profile doc
    }
  }

  Future<void> addCustomSticker({
    required String profileId,
    required CustomCoupleSticker sticker,
  }) =>
      _profile(profileId).update({
        'customStickers': FieldValue.arrayUnion([sticker.toMap()]),
      });

  Future<void> deleteCustomSticker({
    required String profileId,
    required String stickerId,
  }) {
    final profileRef = _profile(profileId);
    return _db.runTransaction((tx) async {
      final doc = await tx.get(profileRef);
      if (!doc.exists) return;
      final list = List<Map<String, dynamic>>.from(
        (doc.data()?['customStickers'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e)),
      );
      final before = list.length;
      list.removeWhere((item) => item['id'] == stickerId);
      if (list.length == before) return;
      tx.update(profileRef, {'customStickers': list});
    });
  }

  Future<void> updateMascot({
    required String profileId,
    required MascotCharacter mascot,
  }) =>
      _profile(profileId).update({
        'selectedMascot': mascot.name,
      });

  Future<void> updateCoupleMetadata({
    required String profileId,
    String? name,
    String? partnerName,
    DateTime? anniversaryDate,
  }) {
    final updates = <String, dynamic>{};
    if (name != null) {
      updates['name'] = name.trim();
    }
    if (partnerName != null) {
      updates['partnerName'] = partnerName.trim();
    }
    if (anniversaryDate != null) {
      updates['anniversaryDate'] = dateKey(anniversaryDate);
    }
    if (updates.isEmpty) return Future.value();
    return _profile(profileId).update(updates);
  }

  Future<int> markInteractionsAsRead({
    required String profileId,
    required String readerUid,
  }) async {
    final snapshot = await _db
        .collection('profiles')
        .doc(profileId)
        .collection('interactions')
        .where('isRead', isEqualTo: false)
        .get();

    final unreadFromPartner = snapshot.docs
        .where((doc) => doc.data()['senderUid'] != readerUid)
        .toList();

    if (unreadFromPartner.isEmpty) return 0;

    const batchLimit = 450;
    for (var i = 0; i < unreadFromPartner.length; i += batchLimit) {
      final end = min(i + batchLimit, unreadFromPartner.length);
      final chunk = unreadFromPartner.sublist(i, end);
      final batch = _db.batch();
      for (final doc in chunk) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
    }
    return unreadFromPartner.length;
  }
}
