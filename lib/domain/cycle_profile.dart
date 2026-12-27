import 'package:flutter/foundation.dart';

import 'couple_care.dart';
import 'couple_interaction.dart';
import 'cycle_mascot.dart';
import 'day_entry.dart';

class CycleProfile {
  const CycleProfile({
    required this.id,
    required this.ownerUid,
    required this.memberUids,
    required this.name,
    this.partnerName = '',
    this.defaultCycleLength = 28,
    this.defaultPeriodLength = 5,
    this.activeSignal,
    this.signalReaction,
    this.customStickers = const [],
    this.lastInteraction,
    this.selectedMascot = MascotCharacter.peachBob,
    this.partnerAvatar = PartnerAvatar.skyBangs,
    this.anniversaryDate,
  });

  final String id;
  final String ownerUid;
  final List<String> memberUids;
  final String name;
  final String partnerName;
  final int defaultCycleLength;
  final int defaultPeriodLength;
  final CoupleSignal? activeSignal;
  final PartnerReaction? signalReaction;
  final List<CustomCoupleSticker> customStickers;
  final Map<String, dynamic>? lastInteraction;
  final MascotCharacter selectedMascot;
  final PartnerAvatar partnerAvatar;
  final DateTime? anniversaryDate;

  bool isOwner(String? uid) => uid != null && uid == ownerUid;

  bool get hasPartner => memberUids.length > 1;

  CycleProfile copyWith({
    String? id,
    String? ownerUid,
    List<String>? memberUids,
    String? name,
    String? partnerName,
    int? defaultCycleLength,
    int? defaultPeriodLength,
    CoupleSignal? activeSignal,
    PartnerReaction? signalReaction,
    List<CustomCoupleSticker>? customStickers,
    Map<String, dynamic>? lastInteraction,
    MascotCharacter? selectedMascot,
    PartnerAvatar? partnerAvatar,
    DateTime? anniversaryDate,
  }) =>
      CycleProfile(
        id: id ?? this.id,
        ownerUid: ownerUid ?? this.ownerUid,
        memberUids: memberUids ?? this.memberUids,
        name: name ?? this.name,
        partnerName: partnerName ?? this.partnerName,
        defaultCycleLength: defaultCycleLength ?? this.defaultCycleLength,
        defaultPeriodLength: defaultPeriodLength ?? this.defaultPeriodLength,
        activeSignal: activeSignal ?? this.activeSignal,
        signalReaction: signalReaction ?? this.signalReaction,
        customStickers: customStickers ?? this.customStickers,
        lastInteraction: lastInteraction ?? this.lastInteraction,
        selectedMascot: selectedMascot ?? this.selectedMascot,
        partnerAvatar: partnerAvatar ?? this.partnerAvatar,
        anniversaryDate: anniversaryDate ?? this.anniversaryDate,
      );

  factory CycleProfile.fromMap(String id, Map<String, dynamic> map) {
    final rawStickers = map['customStickers'];
    final customStickers = rawStickers is List
        ? rawStickers
            .whereType<Map>()
            .map((e) => CustomCoupleSticker.fromMap(Map<String, dynamic>.from(e)))
            .toList()
        : const <CustomCoupleSticker>[];

    final rawLastInteraction = map['lastInteraction'];
    final lastInteraction = rawLastInteraction is Map
        ? Map<String, dynamic>.from(rawLastInteraction)
        : null;

    DateTime? parsedAnniversary;
    final rawAnniversary = map['anniversaryDate'];
    if (rawAnniversary is String && rawAnniversary.isNotEmpty) {
      parsedAnniversary = DateTime.tryParse(rawAnniversary);
    } else if (rawAnniversary is DateTime) {
      parsedAnniversary = rawAnniversary;
    } else if (rawAnniversary != null) {
      try {
        final dynamic dt = (rawAnniversary as dynamic).toDate();
        if (dt is DateTime) parsedAnniversary = dt.toLocal();
      } catch (_) {
        parsedAnniversary = null;
      }
    }

    final rawMembers = map['memberUids'];
    final memberUids = rawMembers is List
        ? rawMembers.whereType<String>().toList()
        : const <String>[];

    final rawOwnerUid = map['ownerUid'];
    final rawName = map['name'];
    final rawPartnerName = map['partnerName'];
    final rawCycleLen = map['defaultCycleLength'];
    final rawPeriodLen = map['defaultPeriodLength'];

    return CycleProfile(
      id: id,
      ownerUid: rawOwnerUid is String ? rawOwnerUid : '',
      memberUids: memberUids,
      name: rawName is String ? rawName : '',
      partnerName: rawPartnerName is String ? rawPartnerName : '',
      defaultCycleLength:
          rawCycleLen is num ? rawCycleLen.toInt().clamp(15, 60) : 28,
      defaultPeriodLength:
          rawPeriodLen is num ? rawPeriodLen.toInt().clamp(1, 15) : 5,
      activeSignal: enumOrNull(CoupleSignal.values, map['activeSignal']),
      signalReaction:
          enumOrNull(PartnerReaction.values, map['signalReaction']),
      customStickers: customStickers,
      lastInteraction: lastInteraction,
      selectedMascot: MascotCharacter.fromStorageKey(map['selectedMascot']),
      partnerAvatar: PartnerAvatar.fromStorageKey(map['partnerAvatar']),
      anniversaryDate: parsedAnniversary,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CycleProfile &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          ownerUid == other.ownerUid &&
          listEquals(memberUids, other.memberUids) &&
          name == other.name &&
          partnerName == other.partnerName &&
          defaultCycleLength == other.defaultCycleLength &&
          defaultPeriodLength == other.defaultPeriodLength &&
          activeSignal == other.activeSignal &&
          signalReaction == other.signalReaction &&
          listEquals(customStickers, other.customStickers) &&
          mapEquals(lastInteraction, other.lastInteraction) &&
          selectedMascot == other.selectedMascot &&
          partnerAvatar == other.partnerAvatar &&
          anniversaryDate == other.anniversaryDate;

  @override
  int get hashCode => Object.hash(
        id,
        ownerUid,
        Object.hashAll(memberUids),
        name,
        partnerName,
        defaultCycleLength,
        defaultPeriodLength,
        activeSignal,
        signalReaction,
        Object.hashAll(customStickers),
        selectedMascot,
        partnerAvatar,
        anniversaryDate,
      );
}
