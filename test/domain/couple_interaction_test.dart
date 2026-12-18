// test/domain/couple_interaction_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/domain/couple_care.dart';
import 'package:siklus/domain/couple_interaction.dart';

void main() {
  test('CoupleInteraction serializes and deserializes correctly', () {
    final now = DateTime(2026, 10, 17, 10, 30);
    final interaction = CoupleInteraction(
      id: 'i1',
      senderUid: 'u1',
      senderName: 'Nata',
      emoji: '🧋',
      text: 'Boba favorit meluncuurr! 🛵💨',
      customNote: 'Jangan lupa senyum yaa',
      replyEmoji: '🧋',
      replyText: 'Benerannn mawuuuu 🧋✨',
      repliedAt: now.add(const Duration(minutes: 5)),
      createdAt: now,
      isRead: false,
    );

    final map = interaction.toMap();
    expect(map['senderUid'], 'u1');
    expect(map['emoji'], '🧋');
    expect((map['createdAt'] as String).endsWith('Z'), isTrue);
    expect((map['repliedAt'] as String).endsWith('Z'), isTrue);

    final reconstructed = CoupleInteraction.fromMap('i1', map);
    expect(reconstructed.id, 'i1');
    expect(reconstructed.text, 'Boba favorit meluncuurr! 🛵💨');
    expect(reconstructed.replyEmoji, '🧋');
    expect(reconstructed.customNote, 'Jangan lupa senyum yaa');
    expect(reconstructed.createdAt.isUtc, isFalse);
    expect(reconstructed.createdAt.isAtSameMomentAs(now), isTrue);
    expect(reconstructed.repliedAt!.isUtc, isFalse);
    expect(reconstructed.repliedAt!.isAtSameMomentAs(now.add(const Duration(minutes: 5))), isTrue);
  });

  test('CoupleInteraction parses UTC ISO strings and DateTime objects to local time', () {
    final utcCreated = DateTime.utc(2026, 10, 17, 1, 15);
    final utcReplied = DateTime.utc(2026, 10, 17, 1, 20);

    final fromStrings = CoupleInteraction.fromMap('i2', {
      'senderUid': 'u1',
      'senderName': 'Nata',
      'emoji': '💗',
      'text': 'Halo',
      'createdAt': utcCreated.toIso8601String(),
      'repliedAt': utcReplied.toIso8601String(),
    });
    expect(fromStrings.createdAt.isUtc, isFalse);
    expect(fromStrings.createdAt.isAtSameMomentAs(utcCreated), isTrue);
    expect(fromStrings.repliedAt!.isUtc, isFalse);
    expect(fromStrings.repliedAt!.isAtSameMomentAs(utcReplied), isTrue);

    final fromDateTimes = CoupleInteraction.fromMap('i3', {
      'senderUid': 'u1',
      'senderName': 'Nata',
      'emoji': '💗',
      'text': 'Halo',
      'createdAt': utcCreated,
      'repliedAt': utcReplied,
    });
    expect(fromDateTimes.createdAt.isUtc, isFalse);
    expect(fromDateTimes.createdAt.isAtSameMomentAs(utcCreated), isTrue);
    expect(fromDateTimes.repliedAt!.isUtc, isFalse);
    expect(fromDateTimes.repliedAt!.isAtSameMomentAs(utcReplied), isTrue);
  });

  test('CoupleCareCatalog contains warm and cute default stickers and replies', () {
    expect(CoupleCareCatalog.defaultCareStickers.isNotEmpty, isTrue);
    expect(CoupleCareCatalog.defaultReplyStickers.isNotEmpty, isTrue);
    expect(
      CoupleCareCatalog.defaultReplyStickers.any((s) => s.text.contains('Benerannn mawuuuu')),
      isTrue,
    );
    expect(
      CoupleCareCatalog.defaultReplyStickers.any((s) => s.text.contains('mauu ditemenin')),
      isTrue,
    );
  });
}
