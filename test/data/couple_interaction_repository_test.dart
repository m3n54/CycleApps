// test/data/couple_interaction_repository_test.dart
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/data/profile_repository.dart';
import 'package:siklus/domain/couple_interaction.dart';
import 'package:siklus/domain/cycle_mascot.dart';

void main() {
  late FakeFirebaseFirestore db;
  late ProfileRepository repo;

  setUp(() async {
    db = FakeFirebaseFirestore();
    repo = ProfileRepository(db);
    await db.doc('profiles/p1').set({
      'name': 'Nata',
      'ownerUid': 'u1',
      'memberUids': ['u1', 'u2'],
    });
  });

  test('sendInteraction adds interaction document and updates lastInteraction on profile', () async {
    final id = await repo.sendInteraction(
      profileId: 'p1',
      senderUid: 'u2',
      senderName: 'Menza',
      emoji: '🧋',
      text: 'Boba meluncur! 🛵',
      customNote: 'Rasa taro kesukaanmu',
    );

    expect(id.isNotEmpty, isTrue);
    final doc = await db.doc('profiles/p1/interactions/$id').get();
    expect(doc.exists, isTrue);
    expect(doc.data()?['text'], 'Boba meluncur! 🛵');

    final profileDoc = await db.doc('profiles/p1').get();
    expect(profileDoc.data()?['lastInteraction']?['emoji'], '🧋');
  });

  test('replyInteraction updates reply fields on interaction document', () async {
    final id = await repo.sendInteraction(
      profileId: 'p1',
      senderUid: 'u2',
      senderName: 'Menza',
      emoji: '🧸',
      text: 'Kompres hangat siap!',
    );

    await repo.replyInteraction(
      profileId: 'p1',
      interactionId: id,
      replyEmoji: '💖',
      replyText: 'Loveee youu soo muchh 💖🥹',
    );

    final doc = await db.doc('profiles/p1/interactions/$id').get();
    expect(doc.data()?['replyEmoji'], '💖');
    expect(doc.data()?['replyText'], 'Loveee youu soo muchh 💖🥹');
  });

  test('addCustomSticker and deleteCustomSticker manage profile customStickers array', () async {
    const sticker = CustomCoupleSticker(
      id: 's_custom_1',
      emoji: '🍜',
      text: 'Mau mie ayam yuk',
      isReply: false,
    );

    await repo.addCustomSticker(profileId: 'p1', sticker: sticker);
    var profileDoc = await db.doc('profiles/p1').get();
    var list = profileDoc.data()?['customStickers'] as List?;
    expect(list?.length, 1);
    expect(list?.first['id'], 's_custom_1');

    await repo.deleteCustomSticker(profileId: 'p1', stickerId: 's_custom_1');
    profileDoc = await db.doc('profiles/p1').get();
    list = profileDoc.data()?['customStickers'] as List?;
    expect(list?.isEmpty, isTrue);
  });

  test('watchInteractions streams interaction documents ordered by createdAt descending', () async {
    final stream = repo.watchInteractions('p1');
    final initialList = await stream.first;
    expect(initialList.isEmpty, isTrue);

    await repo.sendInteraction(
      profileId: 'p1',
      senderUid: 'u2',
      senderName: 'Menza',
      emoji: '🧋',
      text: 'Pesan 1',
    );
    await repo.sendInteraction(
      profileId: 'p1',
      senderUid: 'u1',
      senderName: 'Nata',
      emoji: '🧸',
      text: 'Pesan 2',
    );

    final updatedList = await repo.watchInteractions('p1').first;
    expect(updatedList.length, 2);
    expect(updatedList.first.text, 'Pesan 2');
    expect(updatedList.last.text, 'Pesan 1');
  });

  test('updateMascot and updateCoupleMetadata persist to profile document', () async {
    await repo.updateMascot(
      profileId: 'p1',
      mascot: MascotCharacter.babyDino,
    );
    await repo.updateCoupleMetadata(
      profileId: 'p1',
      partnerName: 'Menza Sayang',
      anniversaryDate: DateTime(2024, 5, 10),
    );

    final doc = await db.doc('profiles/p1').get();
    expect(doc.data()?['selectedMascot'], 'babyDino');
    expect(doc.data()?['partnerName'], 'Menza Sayang');
    expect(doc.data()?['anniversaryDate'], '2024-05-10');
  });

  test('markInteractionsAsRead marks only incoming unread interactions as read', () async {
    await repo.sendInteraction(
      profileId: 'p1',
      senderUid: 'u1',
      senderName: 'Nata',
      emoji: '🧋',
      text: 'Mau boba',
    );
    await repo.sendInteraction(
      profileId: 'p1',
      senderUid: 'u2',
      senderName: 'Menza',
      emoji: '🧸',
      text: 'Peluk hangat',
    );

    // Reader is u2 -> should mark u1's message as read, leaving u2's own message unread for u1
    final updatedCount = await repo.markInteractionsAsRead(
      profileId: 'p1',
      readerUid: 'u2',
    );
    expect(updatedCount, 1);

    final snap = await db.collection('profiles/p1/interactions').get();
    for (final doc in snap.docs) {
      if (doc.data()['senderUid'] == 'u1') {
        expect(doc.data()['isRead'], isTrue);
      } else {
        expect(doc.data()['isRead'], isFalse);
      }
    }
  });

  test('sendInteraction and replyInteraction store UTC ISO-8601 timestamps', () async {
    final sentAt = DateTime.utc(2026, 10, 17, 3, 30);
    final repliedAt = DateTime.utc(2026, 10, 17, 3, 35);

    final id = await repo.sendInteraction(
      profileId: 'p1',
      senderUid: 'u2',
      senderName: 'Menza',
      emoji: '🧋',
      text: 'Boba',
      now: sentAt.toLocal(),
    );

    final createdDoc = await db.doc('profiles/p1/interactions/$id').get();
    expect(createdDoc.data()?['createdAt'], sentAt.toIso8601String());
    expect((createdDoc.data()?['createdAt'] as String).endsWith('Z'), isTrue);

    var profileDoc = await db.doc('profiles/p1').get();
    expect(profileDoc.data()?['lastInteraction']?['createdAt'], sentAt.toIso8601String());

    await repo.replyInteraction(
      profileId: 'p1',
      interactionId: id,
      replyEmoji: '💖',
      replyText: 'Makasih',
      now: repliedAt.toLocal(),
    );

    final repliedDoc = await db.doc('profiles/p1/interactions/$id').get();
    expect(repliedDoc.data()?['repliedAt'], repliedAt.toIso8601String());
    expect((repliedDoc.data()?['repliedAt'] as String).endsWith('Z'), isTrue);

    profileDoc = await db.doc('profiles/p1').get();
    expect(profileDoc.data()?['lastInteraction']?['repliedAt'], repliedAt.toIso8601String());
    expect(profileDoc.data()?['lastInteraction']?['replyEmoji'], '💖');
  });

  test('replyInteraction does not overwrite lastInteraction if newer interaction exists', () async {
    final firstId = await repo.sendInteraction(
      profileId: 'p1',
      senderUid: 'u2',
      senderName: 'Menza',
      emoji: '🧋',
      text: 'Pertama',
      now: DateTime.utc(2026, 10, 17, 1, 0),
    );
    final secondId = await repo.sendInteraction(
      profileId: 'p1',
      senderUid: 'u2',
      senderName: 'Menza',
      emoji: '🧸',
      text: 'Kedua',
      now: DateTime.utc(2026, 10, 17, 2, 0),
    );

    await repo.replyInteraction(
      profileId: 'p1',
      interactionId: firstId,
      replyEmoji: '💖',
      replyText: 'Balas pertama',
    );

    final profileDoc = await db.doc('profiles/p1').get();
    expect(profileDoc.data()?['lastInteraction']?['id'], secondId);
    expect(profileDoc.data()?['lastInteraction']?['replyEmoji'], isNull);

    final firstDoc = await db.doc('profiles/p1/interactions/$firstId').get();
    expect(firstDoc.data()?['replyEmoji'], '💖');
  });

  test('deleteCustomSticker preserves other stickers and ignores missing id', () async {
    const sticker1 = CustomCoupleSticker(id: 's1', emoji: '🍜', text: 'Mie ayam');
    const sticker2 = CustomCoupleSticker(id: 's2', emoji: '🧋', text: 'Boba');

    await repo.addCustomSticker(profileId: 'p1', sticker: sticker1);
    await repo.addCustomSticker(profileId: 'p1', sticker: sticker2);

    await repo.deleteCustomSticker(profileId: 'p1', stickerId: 'missing');
    var profileDoc = await db.doc('profiles/p1').get();
    expect((profileDoc.data()?['customStickers'] as List).length, 2);

    await repo.deleteCustomSticker(profileId: 'p1', stickerId: 's1');
    profileDoc = await db.doc('profiles/p1').get();
    final remaining = profileDoc.data()?['customStickers'] as List;
    expect(remaining.length, 1);
    expect((remaining.single as Map)['id'], 's2');
  });

  test('markInteractionsAsRead chunks updates across batches when exceeding 450 docs', () async {
    final seedBatch1 = db.batch();
    for (var i = 0; i < 460; i++) {
      final ref = db.collection('profiles/p1/interactions').doc('partner_$i');
      seedBatch1.set(ref, {
        'senderUid': 'u1',
        'senderName': 'Nata',
        'emoji': '💗',
        'text': 'Pesan $i',
        'createdAt': DateTime.utc(2026, 10, 17, 0, 0, 0, i).toIso8601String(),
        'isRead': false,
      });
    }
    seedBatch1.set(db.doc('profiles/p1/interactions/own_unread'), {
      'senderUid': 'u2',
      'senderName': 'Menza',
      'emoji': '🧸',
      'text': 'Own msg',
      'createdAt': DateTime.utc(2026, 10, 17, 1).toIso8601String(),
      'isRead': false,
    });
    await seedBatch1.commit();

    final updatedCount = await repo.markInteractionsAsRead(
      profileId: 'p1',
      readerUid: 'u2',
    );
    expect(updatedCount, 460);

    final firstPartnerDoc = await db.doc('profiles/p1/interactions/partner_0').get();
    final lastPartnerDoc = await db.doc('profiles/p1/interactions/partner_459').get();
    final ownDoc = await db.doc('profiles/p1/interactions/own_unread').get();
    expect(firstPartnerDoc.data()?['isRead'], isTrue);
    expect(lastPartnerDoc.data()?['isRead'], isTrue);
    expect(ownDoc.data()?['isRead'], isFalse);
  });

  test('watchInteractions returns more than 50 interactions under default limit and caps at 200', () async {
    final batch = db.batch();
    for (var i = 0; i < 60; i++) {
      final ref = db.collection('profiles/p1/interactions').doc('m_$i');
      batch.set(ref, {
        'senderUid': 'u1',
        'senderName': 'Nata',
        'emoji': '💗',
        'text': 'Pesan $i',
        'createdAt': DateTime.utc(2026, 10, 1).add(Duration(minutes: i)).toIso8601String(),
        'isRead': false,
      });
    }
    await batch.commit();

    final list60 = await repo.watchInteractions('p1').first;
    expect(list60.length, 60);

    final extraBatch = db.batch();
    for (var i = 60; i < 205; i++) {
      final ref = db.collection('profiles/p1/interactions').doc('m_$i');
      extraBatch.set(ref, {
        'senderUid': 'u1',
        'senderName': 'Nata',
        'emoji': '💗',
        'text': 'Pesan $i',
        'createdAt': DateTime.utc(2026, 10, 1).add(Duration(minutes: i)).toIso8601String(),
        'isRead': false,
      });
    }
    await extraBatch.commit();

    final capped = await repo.watchInteractions('p1').first;
    expect(capped.length, 200);
  });
}

