import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/avatar_config.dart';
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
  static const _maxBatchOps = 450;
  static const maxMascotCustomNameLength = 24;

  static String _sanitizeMascotName(String raw) {
    final trimmed = raw.trim();
    final runes = trimmed.runes;
    if (runes.length <= maxMascotCustomNameLength) {
      return trimmed;
    }
    return String.fromCharCodes(runes.take(maxMascotCustomNameLength)).trimRight();
  }

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      _db.collection('users').doc(uid);
  DocumentReference<Map<String, dynamic>> _profile(String id) =>
      _db.collection('profiles').doc(id);

  Stream<String?> watchActiveProfileId(String uid) => _user(uid)
      .snapshots()
      .map((s) {
        final raw = s.data()?['activeProfileId'];
        return raw is String && raw.isNotEmpty ? raw : null;
      });

  Stream<CycleProfile?> watchProfile(String profileId) => _profile(profileId)
      .snapshots()
      .map((s) => s.exists && s.data() != null
          ? CycleProfile.fromMap(s.id, s.data()!)
          : null);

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

  Future<String> createInvite({
    required String uid,
    required String profileId,
    DateTime? now,
  }) async {
    final expiresAt = (now ?? DateTime.now()).add(inviteValidity);
    const maxAttempts = 5;
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      final code = generateInviteCode(random: random);
      final inviteRef = _db.collection('invites').doc(code);
      try {
        await inviteRef.set({
          'profileId': profileId,
          'createdBy': uid,
          'expiresAt': Timestamp.fromDate(expiresAt),
          'usedBy': null,
        });
        return code;
      } on FirebaseException catch (e) {
        if (e.code == 'permission-denied' && attempt < maxAttempts - 1) {
          continue; // Possible collision with existing historical invite code
        }
        rethrow;
      }
    }
    throw StateError('Gagal membuat kode undangan unik.');
  }

  Future<void> joinWithCode({
    required String uid,
    required String rawCode,
    DateTime? now,
  }) async {
    final code = normalizeInviteCode(rawCode);
    if (code.isEmpty) {
      throw const JoinException('Kode undangan tidak ditemukan.');
    }

    final inviteRef = _db.collection('invites').doc(code);
    final DocumentSnapshot<Map<String, dynamic>> invite;
    try {
      invite = await inviteRef.get();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const JoinException(
          'Kode undangan tidak ditemukan, sudah digunakan, atau kedaluwarsa.',
        );
      }
      rethrow;
    }

    if (!invite.exists || invite.data() == null) {
      throw const JoinException('Kode undangan tidak ditemukan.');
    }

    final data = invite.data()!;
    final rawUsedBy = data['usedBy'];
    if (rawUsedBy != null) {
      throw const JoinException('Kode undangan sudah digunakan.');
    }

    final rawExpiresAt = data['expiresAt'];
    if (rawExpiresAt is! Timestamp) {
      throw const JoinException('Data kode undangan tidak valid.');
    }
    final expiresAt = rawExpiresAt.toDate();
    if ((now ?? DateTime.now()).isAfter(expiresAt)) {
      throw const JoinException('Kode undangan sudah kedaluwarsa.');
    }

    final rawProfileId = data['profileId'];
    if (rawProfileId is! String || rawProfileId.isEmpty) {
      throw const JoinException('Data kode undangan tidak valid.');
    }
    final profileId = rawProfileId;

    // Jika user sudah menjadi anggota profil ini, cukup arahkan activeProfileId tanpa
    // menulis joinedWithCode (yang ditolak rules untuk anggota lama).
    try {
      final existingProfile = await _profile(profileId).get();
      final members =
          (existingProfile.data()?['memberUids'] as List?)?.whereType<String>().toList() ??
              const <String>[];
      if (existingProfile.exists && members.contains(uid)) {
        await _user(uid).set(
          {'activeProfileId': profileId},
          SetOptions(merge: true),
        );
        return;
      }
    } on FirebaseException catch (_) {
      // Bukan anggota -> read ditolak security rules, lanjut proses join normal.
    }

    try {
      final batch = _db.batch()
        ..update(_profile(profileId), {
          'memberUids': FieldValue.arrayUnion([uid]),
          'joinedWithCode': code, // dibaca Security Rules untuk validasi
        })
        ..update(inviteRef, {
          'usedBy': uid,
        })
        ..set(_user(uid), {'activeProfileId': profileId}, SetOptions(merge: true));
      await batch.commit();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const JoinException(
          'Tidak dapat bergabung: profil sudah memiliki pasangan atau kode tidak valid.',
        );
      }
      rethrow;
    }
  }

  /// Menghapus pasangan dari profil (hanya untuk pemilik profil).
  Future<void> removePartner({
    required String profileId,
    required String ownerUid,
  }) {
    return _profile(profileId).update({
      'memberUids': [ownerUid],
    });
  }

  /// Keluar dari profil pasangan (untuk anggota non-pemilik) dan mengosongkan activeProfileId.
  Future<void> leaveProfile({
    required String profileId,
    required String uid,
  }) async {
    final batch = _db.batch()
      ..update(_profile(profileId), {
        'memberUids': FieldValue.arrayRemove([uid]),
      })
      ..set(_user(uid), {'activeProfileId': null}, SetOptions(merge: true));
    await batch.commit();
  }

  Future<void> sendSignal({
    required String profileId,
    required CoupleSignal? signal,
  }) =>
      _profile(profileId).update({
        'activeSignal': signal?.name,
        'signalUpdatedAt': FieldValue.serverTimestamp(),
        'signalReaction': null,
      });

  Future<void> sendReaction({
    required String profileId,
    required PartnerReaction? reaction,
  }) =>
      _profile(profileId).update({
        'signalReaction': reaction?.name,
      });

  Stream<List<CoupleInteraction>> watchInteractions(
    String profileId, {
    int limit = 50,
  }) {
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
    final createdUtc = (now ?? DateTime.now()).toUtc();
    final createdTimestamp = Timestamp.fromDate(createdUtc);
    final interactionMap = <String, dynamic>{
      'senderUid': senderUid,
      'senderName': senderName,
      'emoji': emoji,
      'text': text,
      'customNote': customNote,
      'replyEmoji': null,
      'replyText': null,
      'repliedAt': null,
      'createdAt': createdTimestamp,
      'isRead': false,
    };
    await interactionRef.set(interactionMap);

    return interactionRef.id;
  }

  Future<void> replyInteraction({
    required String profileId,
    required String interactionId,
    required String replyEmoji,
    required String replyText,
    DateTime? now,
  }) async {
    final repliedTimestamp = Timestamp.fromDate((now ?? DateTime.now()).toUtc());
    final interactionRef = _db
        .collection('profiles')
        .doc(profileId)
        .collection('interactions')
        .doc(interactionId);

    await interactionRef.update({
      'replyEmoji': replyEmoji,
      'replyText': replyText,
      'repliedAt': repliedTimestamp,
      'isRead': true,
    });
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
  }) async {
    final profileRef = _profile(profileId);
    await _db.runTransaction((tx) async {
      final doc = await tx.get(profileRef);
      final list = List<Map<String, dynamic>>.from(
        (doc.data()?['customStickers'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e)),
      );
      list.removeWhere((item) => item['id'] == stickerId);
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

  Future<void> updatePartnerAvatar({
    required String profileId,
    required PartnerAvatar avatar,
  }) =>
      _profile(profileId).update({
        'partnerAvatar': avatar.name,
      });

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
  }) {
    final updates = <String, dynamic>{};
    if (updateFemale) {
      updates['femaleAvatarConfig'] = femaleAvatar.toMap();
      updates['selectedMascot'] =
          MascotCharacter.fromStorageKey(femaleAvatar.basePreset).name;
    }
    if (updateMale) {
      updates['maleAvatarConfig'] = maleAvatar.toMap();
      updates['partnerAvatar'] =
          PartnerAvatar.fromStorageKey(maleAvatar.basePreset).name;
    }
    if (updateMascotName) {
      updates['mascotCustomName'] = _sanitizeMascotName(mascotCustomName);
    }
    if (updateVoiceStyle) {
      updates['mascotVoiceStyle'] = mascotVoiceStyle.name;
    }
    if (updates.isEmpty) return Future<void>.value();
    return _profile(profileId).update(updates);
  }

  Future<void> updateCoupleMetadata({
    required String profileId,
    String? name,
    String? partnerName,
    DateTime? anniversaryDate,
    MascotCharacter? selectedMascot,
    PartnerAvatar? partnerAvatar,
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
    if (selectedMascot != null) {
      updates['selectedMascot'] = selectedMascot.name;
    }
    if (partnerAvatar != null) {
      updates['partnerAvatar'] = partnerAvatar.name;
    }
    if (updates.isEmpty) return Future.value();
    return _profile(profileId).update(updates);
  }

  Future<int> markInteractionsAsReadByIds({
    required String profileId,
    required List<String> interactionIds,
  }) async {
    if (interactionIds.isEmpty) return 0;
    final col = _db
        .collection('profiles')
        .doc(profileId)
        .collection('interactions');
    for (var i = 0; i < interactionIds.length; i += _maxBatchOps) {
      final end = (i + _maxBatchOps > interactionIds.length)
          ? interactionIds.length
          : i + _maxBatchOps;
      final batch = _db.batch();
      for (final id in interactionIds.sublist(i, end)) {
        batch.update(col.doc(id), {'isRead': true});
      }
      await batch.commit();
    }
    return interactionIds.length;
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

    final unreadIds = snapshot.docs
        .where((doc) => doc.data()['senderUid'] != readerUid)
        .map((doc) => doc.id)
        .toList();

    return markInteractionsAsReadByIds(
      profileId: profileId,
      interactionIds: unreadIds,
    );
  }
}
