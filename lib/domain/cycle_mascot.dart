import 'cycle_phase.dart';
import 'day_entry.dart';

enum MascotCharacter {
  peachBob(
    emoji: '🧡',
    displayName: 'Mika',
    tagline: 'Bob peach hangat & penuh semangat',
    accentColorValue: 0xFF8B5CF6,
  ),
  lilacWave(
    emoji: '💜',
    displayName: 'Luna',
    tagline: 'Rambut lilac lembut & ceria',
    accentColorValue: 0xFFA855F7,
  ),
  sunnyBlonde(
    emoji: '✨',
    displayName: 'Chloe',
    tagline: 'Pirang manis & hangat menemani',
    accentColorValue: 0xFFF59E0B,
  ),
  twinBraids(
    emoji: '🌸',
    displayName: 'Sora',
    tagline: 'Kepang dua imut & ekspresif',
    accentColorValue: 0xFFF43F5E,
  );

  const MascotCharacter({
    required this.emoji,
    required this.displayName,
    required this.tagline,
    required this.accentColorValue,
  });

  final String emoji;
  final String displayName;
  final String tagline;
  final int accentColorValue;

  String assetPath(MascotMoodState mood) =>
      'assets/avatars/female/${name}_${mood.name}.webp';

  String get profileAssetPath => assetPath(MascotMoodState.sparklingHappy);

  static MascotCharacter fromStorageKey(Object? raw) {
    if (raw is! String) return MascotCharacter.peachBob;
    return switch (raw) {
      'peachBob' || 'mochiKitten' => MascotCharacter.peachBob,
      'lilacWave' || 'fluffyBunny' => MascotCharacter.lilacWave,
      'sunnyBlonde' || 'babyDino' => MascotCharacter.sunnyBlonde,
      'twinBraids' || 'chibiGirl' => MascotCharacter.twinBraids,
      _ => MascotCharacter.peachBob,
    };
  }
}

enum PartnerAvatar {
  skyBangs(
    emoji: '💙',
    displayName: 'Leo',
    tagline: 'Kalem, rapi & selalu perhatian',
    accentColorValue: 0xFF3B82F6,
  ),
  mochaCurly(
    emoji: '🌿',
    displayName: 'Kai',
    tagline: 'Rambut ikal santai & hangat',
    accentColorValue: 0xFF10B981,
  ),
  glassesNeat(
    emoji: '🤓',
    displayName: 'Raka',
    tagline: 'Berkacamata ramah & penyabar',
    accentColorValue: 0xFFD97706,
  ),
  beanieChill(
    emoji: '🧢',
    displayName: 'Bima',
    tagline: 'Gaya beanie santai & siap jaga',
    accentColorValue: 0xFF6366F1,
  );

  const PartnerAvatar({
    required this.emoji,
    required this.displayName,
    required this.tagline,
    required this.accentColorValue,
  });

  final String emoji;
  final String displayName;
  final String tagline;
  final int accentColorValue;

  String get assetPath => 'assets/avatars/male/$name.webp';

  static PartnerAvatar fromStorageKey(Object? raw) {
    if (raw is! String) return PartnerAvatar.skyBangs;
    return switch (raw) {
      'skyBangs' => PartnerAvatar.skyBangs,
      'mochaCurly' => PartnerAvatar.mochaCurly,
      'glassesNeat' => PartnerAvatar.glassesNeat,
      'beanieChill' => PartnerAvatar.beanieChill,
      _ => PartnerAvatar.skyBangs,
    };
  }
}

enum MascotMoodState {
  comfyRest(
    badgeEmoji: '🧸',
    statusLabel: 'Mode Istirahat',
  ),
  sparklingHappy(
    badgeEmoji: '✨',
    statusLabel: 'Mode Ceria',
  ),
  glowingLove(
    badgeEmoji: '💖',
    statusLabel: 'Mode Berbinar',
  ),
  cravingPouty(
    badgeEmoji: '🍫',
    statusLabel: 'Mode Manja',
  );

  const MascotMoodState({
    required this.badgeEmoji,
    required this.statusLabel,
  });

  final String badgeEmoji;
  final String statusLabel;
}

/// Gaya suara pesan maskot yang dipilih pengguna.
enum MascotVoiceStyle {
  sweetRomantic(
    label: 'Manis & Romantis',
    description: 'Lembut, penuh sayang, dan hangat memeluk hati',
  ),
  cheerfulBright(
    label: 'Ceria & Semangat',
    description: 'Lincah, penuh energi positif, dan bikin tersenyum',
  ),
  calmWarm(
    label: 'Tenang & Menenangkan',
    description: 'Sabar, teduh, dan bikin hati lebih rileks',
  );

  const MascotVoiceStyle({
    required this.label,
    required this.description,
  });

  final String label;
  final String description;

  /// Mengurai kunci penyimpanan menjadi [MascotVoiceStyle] dengan fallback aman.
  static MascotVoiceStyle fromStorageKey(Object? raw) =>
      enumOrNull(MascotVoiceStyle.values, raw) ??
      MascotVoiceStyle.sweetRomantic;
}

class CycleMascotAdvisor {
  const CycleMascotAdvisor._();

  static MascotMoodState resolveMoodState({
    required CyclePhase phase,
    DayEntry? todayEntry,
  }) {
    if (todayEntry != null) {
      if (todayEntry.flow != null ||
          todayEntry.symptoms.contains(Symptom.cramps) ||
          todayEntry.symptoms.contains(Symptom.backache) ||
          todayEntry.energy == Energy.low) {
        return MascotMoodState.comfyRest;
      }
      if (todayEntry.moods.contains(Mood.sensitive) ||
          todayEntry.moods.contains(Mood.anxious) ||
          todayEntry.moods.contains(Mood.irritable) ||
          todayEntry.moods.contains(Mood.sad)) {
        return MascotMoodState.cravingPouty;
      }
      if (todayEntry.moods.contains(Mood.happy) ||
          todayEntry.energy == Energy.high) {
        return MascotMoodState.sparklingHappy;
      }
    }

    switch (phase) {
      case CyclePhase.menstrual:
        return MascotMoodState.comfyRest;
      case CyclePhase.follicular:
        return MascotMoodState.sparklingHappy;
      case CyclePhase.ovulation:
        return MascotMoodState.glowingLove;
      case CyclePhase.luteal:
        return MascotMoodState.cravingPouty;
    }
  }

  static List<String> bubbleMessages({
    required MascotCharacter character,
    required MascotMoodState state,
    required bool isPartner,
    required String partnerName,
  }) {
    final targetName = partnerName.trim().isEmpty ? 'Sayang' : partnerName.trim();
    final prefix = character.emoji;

    if (isPartner) {
      switch (state) {
        case MascotMoodState.comfyRest:
          return [
            '$prefix Psst! $targetName lagi butuh istirahat ekstra & pelukan hangat darimu~',
            '$prefix Jangan lupa tanyain perut $targetName masih kram atau nggak yaa 🧸',
            '$prefix Kirim stiker kompres hangat atau boba pasti bikin $targetName senyum! 💖',
          ];
        case MascotMoodState.sparklingHappy:
          return [
            '$prefix Energi $targetName lagi cerah banget hari ini! Ajak ngobrol seru yuk ✨',
            '$prefix Hari yang pas buat jalan bareng atau kirim pujian manis ke $targetName 🌸',
            '$prefix Mood $targetName lagi bagus, jangan lupa kirim stiker cinta hari ini yaa 💕',
          ];
        case MascotMoodState.glowingLove:
          return [
            '$prefix $targetName lagi di fase paling glowing & penuh cinta! Kirim perhatian yuk 💖',
            '$prefix Waktu terbaik buat quality time romantis bareng $targetName 🥰',
            '$prefix Bilang ke $targetName kalau dia kelihatan cantik banget hari ini! ✨',
          ];
        case MascotMoodState.cravingPouty:
          return [
            '$prefix $targetName lagi mode sensitif & manja, sabar ekstra dan peluk erat yaa 🥺',
            '$prefix Sedia camilan manis atau cokelat buat $targetName biar anti-badmood 🍫',
            '$prefix Kalau $targetName tiba-tiba cemberut, itu hormonnya lagi naik turun~ usap kepalanya ya! 🫂',
          ];
      }
    }

    switch (state) {
      case MascotMoodState.comfyRest:
        return [
          '$prefix Tubuhmu lagi bekerja keras hari ini, rebahan & minum yang hangat dulu yaa 🧸',
          '$prefix Jangan paksakan diri! Minta pelukan atau kompres hangat ke pasanganmu yuk 💕',
          '$prefix Peluk hangat dari ${character.displayName}! Kamu hebat banget hari ini 🌸',
        ];
      case MascotMoodState.sparklingHappy:
        return [
          '$prefix Yay! Energimu lagi bersinar cerah hari ini, semangat jalani harimu yaa ✨',
          '$prefix ${character.displayName} ikut senang lihat aura positifmu hari ini! 🌟',
          '$prefix Jangan lupa bagi senyum manismu ke pasangan di Ruang Pasangan yaa 💌',
        ];
      case MascotMoodState.glowingLove:
        return [
          '$prefix Kamu lagi glowing banget hari ini! Saatnya kirim kode manja ke si dia 💖',
          '$prefix Rasanya hati lagi berbunga-bunga ya? ${character.displayName} siap nemenin kamu! 🥰',
          '$prefix Jangan lupa minum air putih yang cukup biar makin segar seharian ✨',
        ];
      case MascotMoodState.cravingPouty:
        return [
          '$prefix Lagi pengen yang manis-manis atau tiba-tiba baper? Wajar banget kok, sini peluk! 🍫',
          '$prefix Kalau lagi capek atau sensitif, langsung kirim stiker kode ke pasanganmu yaa 🥺',
          '$prefix Tarik napas pelan-pelan... kamu berhak istirahat & dimanja hari ini 🤍',
        ];
    }
  }
}
