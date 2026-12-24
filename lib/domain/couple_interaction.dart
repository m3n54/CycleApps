class CustomCoupleSticker {
  const CustomCoupleSticker({
    required this.id,
    required this.emoji,
    required this.text,
    this.isReply = false,
  });

  final String id;
  final String emoji;
  final String text;
  final bool isReply;

  Map<String, dynamic> toMap() => {
        'id': id,
        'emoji': emoji,
        'text': text,
        'isReply': isReply,
      };

  factory CustomCoupleSticker.fromMap(Map<String, dynamic> map) =>
      CustomCoupleSticker(
        id: map['id'] is String ? map['id'] as String : '',
        emoji: map['emoji'] is String ? map['emoji'] as String : '',
        text: map['text'] is String ? map['text'] as String : '',
        isReply: map['isReply'] is bool ? map['isReply'] as bool : false,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CustomCoupleSticker &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          emoji == other.emoji &&
          text == other.text &&
          isReply == other.isReply;

  @override
  int get hashCode => Object.hash(id, emoji, text, isReply);
}

class CoupleInteraction {
  const CoupleInteraction({
    required this.id,
    required this.senderUid,
    required this.senderName,
    required this.emoji,
    required this.text,
    this.customNote,
    this.replyEmoji,
    this.replyText,
    this.repliedAt,
    required this.createdAt,
    this.isRead = false,
  });

  final String id;
  final String senderUid;
  final String senderName;
  final String emoji;
  final String text;
  final String? customNote;
  final String? replyEmoji;
  final String? replyText;
  final DateTime? repliedAt;
  final DateTime createdAt;
  final bool isRead;

  bool get hasReply => replyEmoji != null && replyText != null;

  Map<String, dynamic> toMap() => {
        'senderUid': senderUid,
        'senderName': senderName,
        'emoji': emoji,
        'text': text,
        'customNote': customNote,
        'replyEmoji': replyEmoji,
        'replyText': replyText,
        'repliedAt': repliedAt?.toUtc().toIso8601String(),
        'createdAt': createdAt.toUtc().toIso8601String(),
        'isRead': isRead,
      };

  factory CoupleInteraction.fromMap(String id, Map<String, dynamic> map) {
    return CoupleInteraction(
      id: id,
      senderUid: map['senderUid'] is String ? map['senderUid'] as String : '',
      senderName:
          map['senderName'] is String ? map['senderName'] as String : '',
      emoji: map['emoji'] is String ? map['emoji'] as String : '',
      text: map['text'] is String ? map['text'] as String : '',
      customNote:
          map['customNote'] is String ? map['customNote'] as String : null,
      replyEmoji:
          map['replyEmoji'] is String ? map['replyEmoji'] as String : null,
      replyText:
          map['replyText'] is String ? map['replyText'] as String : null,
      repliedAt: _parseNullableDateTime(map['repliedAt']),
      createdAt: _parseDateTime(map['createdAt']),
      isRead: map['isRead'] is bool ? map['isRead'] as bool : false,
    );
  }

  static DateTime _parseDateTime(dynamic val) {
    if (val == null) return DateTime.now();
    if (val is DateTime) return val.toLocal();
    if (val is String) {
      final parsed = DateTime.tryParse(val);
      return parsed?.toLocal() ?? DateTime.now();
    }
    try {
      final dynamic dt = (val as dynamic).toDate();
      if (dt is DateTime) return dt.toLocal();
    } catch (_) {}
    return DateTime.now();
  }

  static DateTime? _parseNullableDateTime(dynamic val) {
    if (val == null) return null;
    if (val is DateTime) return val.toLocal();
    if (val is String) return DateTime.tryParse(val)?.toLocal();
    try {
      final dynamic dt = (val as dynamic).toDate();
      if (dt is DateTime) return dt.toLocal();
    } catch (_) {}
    return null;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CoupleInteraction &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          senderUid == other.senderUid &&
          senderName == other.senderName &&
          emoji == other.emoji &&
          text == other.text &&
          customNote == other.customNote &&
          replyEmoji == other.replyEmoji &&
          replyText == other.replyText &&
          repliedAt == other.repliedAt &&
          createdAt == other.createdAt &&
          isRead == other.isRead;

  @override
  int get hashCode => Object.hash(
        id,
        senderUid,
        senderName,
        emoji,
        text,
        customNote,
        replyEmoji,
        replyText,
        repliedAt,
        createdAt,
        isRead,
      );
}
