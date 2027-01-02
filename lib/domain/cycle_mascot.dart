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
          todayEntry.symptoms.contains(Symptom.headache) ||
          todayEntry.symptoms.contains(Symptom.nausea) ||
          todayEntry.symptoms.contains(Symptom.bloating) ||
          todayEntry.symptoms.contains(Symptom.breastTenderness) ||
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
    String? customMascotName,
    MascotVoiceStyle voiceStyle = MascotVoiceStyle.sweetRomantic,
  }) {
    final targetName = partnerName.trim().isEmpty ? 'Sayang' : partnerName.trim();
    final trimmedCustom = customMascotName?.trim();
    final resolvedMascotName =
        (trimmedCustom != null && trimmedCustom.isNotEmpty)
            ? trimmedCustom
            : character.displayName;
    final prefix = character.emoji;

    return switch (voiceStyle) {
      MascotVoiceStyle.sweetRomantic => _sweetRomanticMessages(
          prefix: prefix,
          mascotName: resolvedMascotName,
          targetName: targetName,
          state: state,
          isPartner: isPartner,
        ),
      MascotVoiceStyle.cheerfulBright => _cheerfulBrightMessages(
          prefix: prefix,
          mascotName: resolvedMascotName,
          targetName: targetName,
          state: state,
          isPartner: isPartner,
        ),
      MascotVoiceStyle.calmWarm => _calmWarmMessages(
          prefix: prefix,
          mascotName: resolvedMascotName,
          targetName: targetName,
          state: state,
          isPartner: isPartner,
        ),
    };
  }

  static List<String> _sweetRomanticMessages({
    required String prefix,
    required String mascotName,
    required String targetName,
    required MascotMoodState state,
    required bool isPartner,
  }) {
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
          '$prefix Peluk hangat dari $mascotName! Kamu hebat banget hari ini 🌸',
        ];
      case MascotMoodState.sparklingHappy:
        return [
          '$prefix Yay! Energimu lagi bersinar cerah hari ini, semangat jalani harimu yaa ✨',
          '$prefix $mascotName ikut senang lihat aura positifmu hari ini! 🌟',
          '$prefix Jangan lupa bagi senyum manismu ke pasangan di Ruang Pasangan yaa 💌',
        ];
      case MascotMoodState.glowingLove:
        return [
          '$prefix Kamu lagi glowing banget hari ini! Saatnya kirim kode manja ke si dia 💖',
          '$prefix Rasanya hati lagi berbunga-bunga ya? $mascotName siap nemenin kamu! 🥰',
          '$prefix Jangan lupa minum air putih yang cukup biar makin segar seharian ✨',
        ];
      case MascotMoodState.cravingPouty:
        return [
          '$prefix Lagi pengen yang manis-manis atau tiba-tiba baper? Wajar banget kok, sini peluk dari $mascotName! 🍫',
          '$prefix Kalau lagi capek atau sensitif, langsung kirim stiker kode ke pasanganmu yaa 🥺',
          '$prefix Tarik napas pelan-pelan... kamu berhak istirahat & dimanja hari ini 🤍',
        ];
    }
  }

  static List<String> _cheerfulBrightMessages({
    required String prefix,
    required String mascotName,
    required String targetName,
    required MascotMoodState state,
    required bool isPartner,
  }) {
    if (isPartner) {
      switch (state) {
        case MascotMoodState.comfyRest:
          return [
            '$prefix Ayo jadi tim siaga buat $targetName hari ini! Siapin minuman hangat & selimut empuk yuk! 🧸',
            '$prefix Misi hari ini: kirim semangat ceria plus stiker peluk biar $targetName makin nyaman! 🌈',
            '$prefix Cek kabar $targetName sekarang yuk, perhatian kecilmu bisa jadi booster mood tercepatnya! ⚡',
          ];
        case MascotMoodState.sparklingHappy:
          return [
            '$prefix Wih, $targetName lagi penuh energi positif nih! Saatnya ajak seru-seruan bareng! 🎉',
            '$prefix Gas kirim pesan lucu atau ajak $targetName jajan favoritnya hari ini! ✨',
            '$prefix Vibe $targetName lagi cerah maksimal, ayo tambahin keceriaannya dengan stiker seru! 🌟',
          ];
        case MascotMoodState.glowingLove:
          return [
            '$prefix Wah, aura $targetName lagi bersinar banget nih! Buruan kasih kejutan kecil yang bikin senyum! 💖',
            '$prefix Hari yang super pas buat ngedate seru atau foto bareng $targetName! 📸',
            '$prefix Jangan sampai kelewatan, puji $targetName hari ini dan bikin harinya makin berwarna! 🎈',
          ];
        case MascotMoodState.cravingPouty:
          return [
            '$prefix Siaga camilan! $targetName lagi pengen yang enak-enak nih, yuk kirim jajanan favoritnya! 🍫',
            '$prefix Mood $targetName lagi gampang goyang, kasih candaan ringan & perhatian ekstra biar ceria lagi! 🧋',
            '$prefix Kirim stiker manis buat $targetName sekarang, dijamin langsung bikin hatinya meleleh! 💛',
          ];
      }
    }

    switch (state) {
      case MascotMoodState.comfyRest:
        return [
          '$prefix Semangat pelan-pelan ya! $mascotName siap nemenin kamu rebahan santai sambil isi ulang energi! 🔋',
          '$prefix Hari ini waktunya mode hemat tenaga—minum air hangat dan kasih dirimu hadiah istirahat! 🧸',
          '$prefix Yuk kirim kode ke pasangan di Ruang Pasangan biar dapat kiriman semangat ekstra! 💌',
        ];
      case MascotMoodState.sparklingHappy:
        return [
          '$prefix Yeay! $mascotName ikut lompat kegirangan lihat energimu lagi full charge hari ini! 🚀',
          '$prefix Harimu cerah banget nih! Ayo tandai momen seru dan bagi keceriaan ke pasanganmu! ✨',
          '$prefix Terus bawa senyum cerahmu hari ini, kamu siap menaklukkan semua rencana seru! 🌟',
        ];
      case MascotMoodState.glowingLove:
        return [
          '$prefix Wow, pesonamu lagi bersinar maksimal nih! $mascotName kasih dua jempol buat aura positifmu! ✨',
          '$prefix Saatnya sebar energi cinta dan kirim sapaan ceria ke si dia hari ini! 💖',
          '$prefix Minum air putih yang cukup biar badan tetap segar dan semangatmu nggak kendor! 💧',
        ];
      case MascotMoodState.cravingPouty:
        return [
          '$prefix Lagi ngidam camilan manis atau butuh hiburan? $mascotName dukung kamu jajan yang bikin happy! 🍩',
          '$prefix Kalau mood agak mendung, langsung lempar stiker kode ke pasangan biar langsung dicerahkan! 🌈',
          '$prefix Nggak apa-apa kok kalau hari ini pengen lebih santai—yang penting hatimu tetap nyaman! 💛',
        ];
    }
  }

  static List<String> _calmWarmMessages({
    required String prefix,
    required String mascotName,
    required String targetName,
    required MascotMoodState state,
    required bool isPartner,
  }) {
    if (isPartner) {
      switch (state) {
        case MascotMoodState.comfyRest:
          return [
            '$prefix Hari ini $targetName membutuhkan ruang yang tenang dan kehangatan darimu, temani perlahan ya 🤍',
            '$prefix Tanyakan dengan lembut apakah $targetName butuh minum hangat atau waktu istirahat lebih lama 🍵',
            '$prefix Kehadiranmu yang tenang sudah cukup membuat $targetName merasa aman dan dijaga hari ini 🌿',
          ];
        case MascotMoodState.sparklingHappy:
          return [
            '$prefix Hati $targetName terasa ringan dan damai hari ini, nikmati momen tenang berdua ya 🌿',
            '$prefix Sapaan hangat darimu akan menyempurnakan hari $targetName yang sedang berjalan baik ☀️',
            '$prefix Ajak $targetName berbagi cerita santai sore ini sambil menikmati suasana yang teduh ☕',
          ];
        case MascotMoodState.glowingLove:
          return [
            '$prefix Hari ini $targetName memancarkan kehangatan yang tulus, luangkan waktu tenang untuk mengapresiasinya 💖',
            '$prefix Pesan sederhana yang penuh ketulusan darimu akan sangat berarti bagi $targetName hari ini 🌷',
            '$prefix Jaga koneksi hangat kalian dengan obrolan lembut dari hati ke hati bersama $targetName 🕊️',
          ];
        case MascotMoodState.cravingPouty:
          return [
            '$prefix Perasaan $targetName sedang lebih peka dari biasanya, dengarkan dengan sabar dan tanpa menghakimi ya 🫂',
            '$prefix Bawakan camilan atau teh hangat untuk $targetName agar harinya terasa lebih ringan 🍵',
            '$prefix Pelukan tenang dan kata-kata lembut darimu bisa menjadi tempat pulang terbaik bagi $targetName 🤍',
          ];
      }
    }

    switch (state) {
      case MascotMoodState.comfyRest:
        return [
          '$prefix Tidak perlu terburu-buru hari ini; $mascotName menemanimu beristirahat dengan tenang 🌿',
          '$prefix Dengarkan kebutuhan tubuhmu, tarik napas dalam, dan biarkan dirimu pulih perlahan 🍵',
          '$prefix Kamu boleh melambat hari ini—izinkan pasanganmu ikut menjaga kenyamananmu ya 🤍',
        ];
      case MascotMoodState.sparklingHappy:
        return [
          '$prefix Langkahmu terasa mantap dan tenang hari ini; $mascotName senang melihatmu berada di ritme yang baik ☀️',
          '$prefix Nikmati kejernihan pikiran dan energi stabilmu dengan melakukan hal-hal yang kamu sukai 🌱',
          '$prefix Bagikan rasa syukur dan kabar hangatmu ke pasangan di Ruang Pasangan hari ini 💌',
        ];
      case MascotMoodState.glowingLove:
        return [
          '$prefix Kamu memancarkan ketenangan dan kehangatan yang indah hari ini, dan $mascotName ikut merasakannya 🌷',
          '$prefix Rawat keseimbangan tubuhmu dengan cukup minum dan jeda singkat di tengah aktivitas 💧',
          '$prefix Waktu yang lembut untuk saling menyapa dan menguatkan ikatan dengan orang tersayang 🕊️',
        ];
      case MascotMoodState.cravingPouty:
        return [
          '$prefix Jika hati terasa lebih sensitif hari ini, $mascotName di sini untuk menemanimu tanpa syarat 🫂',
          '$prefix Tarik napas perlahan, nikmati camilan hangat favoritmu, dan beri ruang lembut untuk emosimu 🍫',
          '$prefix Jangan ragu memberi tahu pasanganmu apa yang sedang kamu butuhkan agar hatimu lebih lega 🤍',
        ];
    }
  }
}
