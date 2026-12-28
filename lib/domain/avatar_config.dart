import 'dart:math';

import 'cycle_mascot.dart';
import 'day_entry.dart';

export 'cycle_mascot.dart' show MascotVoiceStyle;

/// Jenis kelamin avatar modular 2.5D.
enum AvatarGender { female, male }

/// Pilihan warna kulit lembut bergaya soft-clay.
enum AvatarSkinTone {
  porcelain(label: 'Porselen'),
  peachWarm(label: 'Peach Hangat'),
  honey(label: 'Madu'),
  caramel(label: 'Karamel'),
  mocha(label: 'Moka');

  const AvatarSkinTone({required this.label});

  final String label;
}

/// Pilihan gaya rambut yang dikelompokkan berdasarkan [AvatarGender].
enum AvatarHairStyle {
  bobWave(label: 'Bob Bergelombang', gender: AvatarGender.female),
  longFlow(label: 'Panjang Mengalun', gender: AvatarGender.female),
  twinBraids(label: 'Kepang Dua', gender: AvatarGender.female),
  highPonytail(label: 'Kuncir Tinggi', gender: AvatarGender.female),
  softCurtain(label: 'Poni Tirai Lembut', gender: AvatarGender.female),
  cuteBun(label: 'Cepol Imut', gender: AvatarGender.female),
  softBangs(label: 'Poni Lembut', gender: AvatarGender.male),
  fluffyCurly(label: 'Ikal Mengembang', gender: AvatarGender.male),
  neatPart(label: 'Belah Rapi', gender: AvatarGender.male),
  layeredShort(label: 'Pendek Berlapis', gender: AvatarGender.male),
  beanieHair(label: 'Rambut Santai Beanie', gender: AvatarGender.male),
  wavyMedium(label: 'Bergelombang Sedang', gender: AvatarGender.male);

  const AvatarHairStyle({
    required this.label,
    required this.gender,
  });

  final String label;
  final AvatarGender gender;

  /// Mengembalikan daftar gaya rambut yang sesuai dengan [gender].
  static List<AvatarHairStyle> forGender(AvatarGender gender) => values
      .where((style) => style.gender == gender)
      .toList(growable: false);
}

/// Pilihan warna rambut avatar.
enum AvatarHairColor {
  espresso(label: 'Espresso'),
  chestnut(label: 'Cokelat Chestnut'),
  caramel(label: 'Karamel'),
  sunnyBlonde(label: 'Pirang Cerah'),
  peachCoral(label: 'Peach Koral'),
  lilacPastel(label: 'Lilac Pastel'),
  midnightBlue(label: 'Biru Malam'),
  roseBrown(label: 'Cokelat Mawar');

  const AvatarHairColor({required this.label});

  final String label;
}

/// Pilihan model pakaian avatar.
enum AvatarOutfitStyle {
  knitSweater(label: 'Sweter Rajut'),
  casualTee(label: 'Kaus Kasual'),
  cozyHoodie(label: 'Hoodie Hangat'),
  cardigan(label: 'Kardigan Lembut'),
  collaredShirt(label: 'Kemeja Kerah');

  const AvatarOutfitStyle({required this.label});

  final String label;
}

/// Pilihan warna pakaian avatar.
enum AvatarOutfitColor {
  blushRose(label: 'Merah Muda Lembut'),
  lavender(label: 'Lavender'),
  skyBlue(label: 'Biru Langit'),
  sageMint(label: 'Hijau Sage'),
  butterCream(label: 'Krem Mentega'),
  charcoal(label: 'Abu Arang'),
  terracotta(label: 'Terakota'),
  berryPink(label: 'Berry Pink');

  const AvatarOutfitColor({required this.label});

  final String label;
}

/// Detail wajah opsional dengan penyaringan khusus gender untuk [lightStubble].
enum AvatarFaceDetail {
  none(label: 'Polos'),
  softBlush(label: 'Pipi Merona Lembut'),
  rosyBlush(label: 'Pipi Merona Cerah'),
  cuteFreckles(label: 'Bintik Imut'),
  beautyMark(label: 'Tahi Lalat Manis'),
  lightStubble(label: 'Kumis Tipis', maleOnly: true);

  const AvatarFaceDetail({
    required this.label,
    this.maleOnly = false,
  });

  final String label;
  final bool maleOnly;

  /// Mengembalikan detail wajah yang tersedia untuk [gender].
  static List<AvatarFaceDetail> forGender(AvatarGender gender) {
    if (gender == AvatarGender.male) {
      return List<AvatarFaceDetail>.unmodifiable(values);
    }
    return values
        .where((detail) => !detail.maleOnly)
        .toList(growable: false);
  }
}

/// Pilihan aksesori avatar.
enum AvatarAccessory {
  none(label: 'Tanpa Aksesori'),
  roundGlasses(label: 'Kacamata Bulat'),
  squareGlasses(label: 'Kacamata Kotak'),
  hairRibbon(label: 'Pita Rambut'),
  beanieHat(label: 'Topi Beanie'),
  headband(label: 'Bando Lembut'),
  tinyEarrings(label: 'Anting Mungil');

  const AvatarAccessory({required this.label});

  final String label;
}

/// Pilihan latar belakang pastel avatar.
enum AvatarBackdrop {
  blushPink(label: 'Merah Muda Lembut'),
  lilacDream(label: 'Mimpi Lilac'),
  peachSun(label: 'Mentari Peach'),
  skyMist(label: 'Kabut Langit'),
  sageCalm(label: 'Sage Tenang'),
  midnightVelvet(label: 'Beludru Malam');

  const AvatarBackdrop({required this.label});

  final String label;
}

/// Konfigurasi avatar modular 2.5D yang bersifat immutable.
class AvatarConfig {
  const AvatarConfig({
    required this.gender,
    required this.basePreset,
    required this.skinTone,
    required this.hairStyle,
    required this.hairColor,
    required this.outfitStyle,
    required this.outfitColor,
    required this.faceDetail,
    required this.accessory,
    required this.backdrop,
  });

  final AvatarGender gender;
  final String basePreset;
  final AvatarSkinTone skinTone;
  final AvatarHairStyle hairStyle;
  final AvatarHairColor hairColor;
  final AvatarOutfitStyle outfitStyle;
  final AvatarOutfitColor outfitColor;
  final AvatarFaceDetail faceDetail;
  final AvatarAccessory accessory;
  final AvatarBackdrop backdrop;

  /// Membangun konfigurasi bawaan dari preset maskot perempuan [MascotCharacter].
  factory AvatarConfig.fromFemalePreset(MascotCharacter character) {
    return switch (character) {
      MascotCharacter.peachBob => AvatarConfig(
          gender: AvatarGender.female,
          basePreset: character.name,
          skinTone: AvatarSkinTone.peachWarm,
          hairStyle: AvatarHairStyle.bobWave,
          hairColor: AvatarHairColor.peachCoral,
          outfitStyle: AvatarOutfitStyle.knitSweater,
          outfitColor: AvatarOutfitColor.lavender,
          faceDetail: AvatarFaceDetail.softBlush,
          accessory: AvatarAccessory.none,
          backdrop: AvatarBackdrop.lilacDream,
        ),
      MascotCharacter.lilacWave => AvatarConfig(
          gender: AvatarGender.female,
          basePreset: character.name,
          skinTone: AvatarSkinTone.porcelain,
          hairStyle: AvatarHairStyle.longFlow,
          hairColor: AvatarHairColor.lilacPastel,
          outfitStyle: AvatarOutfitStyle.knitSweater,
          outfitColor: AvatarOutfitColor.butterCream,
          faceDetail: AvatarFaceDetail.softBlush,
          accessory: AvatarAccessory.none,
          backdrop: AvatarBackdrop.lilacDream,
        ),
      MascotCharacter.sunnyBlonde => AvatarConfig(
          gender: AvatarGender.female,
          basePreset: character.name,
          skinTone: AvatarSkinTone.porcelain,
          hairStyle: AvatarHairStyle.longFlow,
          hairColor: AvatarHairColor.sunnyBlonde,
          outfitStyle: AvatarOutfitStyle.casualTee,
          outfitColor: AvatarOutfitColor.butterCream,
          faceDetail: AvatarFaceDetail.softBlush,
          accessory: AvatarAccessory.none,
          backdrop: AvatarBackdrop.peachSun,
        ),
      MascotCharacter.twinBraids => AvatarConfig(
          gender: AvatarGender.female,
          basePreset: character.name,
          skinTone: AvatarSkinTone.peachWarm,
          hairStyle: AvatarHairStyle.twinBraids,
          hairColor: AvatarHairColor.espresso,
          outfitStyle: AvatarOutfitStyle.knitSweater,
          outfitColor: AvatarOutfitColor.blushRose,
          faceDetail: AvatarFaceDetail.rosyBlush,
          accessory: AvatarAccessory.hairRibbon,
          backdrop: AvatarBackdrop.blushPink,
        ),
    };
  }

  /// Membangun konfigurasi bawaan dari preset pasangan laki-laki [PartnerAvatar].
  factory AvatarConfig.fromMalePreset(PartnerAvatar avatar) {
    return switch (avatar) {
      PartnerAvatar.skyBangs => AvatarConfig(
          gender: AvatarGender.male,
          basePreset: avatar.name,
          skinTone: AvatarSkinTone.peachWarm,
          hairStyle: AvatarHairStyle.softBangs,
          hairColor: AvatarHairColor.midnightBlue,
          outfitStyle: AvatarOutfitStyle.knitSweater,
          outfitColor: AvatarOutfitColor.skyBlue,
          faceDetail: AvatarFaceDetail.none,
          accessory: AvatarAccessory.none,
          backdrop: AvatarBackdrop.skyMist,
        ),
      PartnerAvatar.mochaCurly => AvatarConfig(
          gender: AvatarGender.male,
          basePreset: avatar.name,
          skinTone: AvatarSkinTone.honey,
          hairStyle: AvatarHairStyle.fluffyCurly,
          hairColor: AvatarHairColor.chestnut,
          outfitStyle: AvatarOutfitStyle.cozyHoodie,
          outfitColor: AvatarOutfitColor.sageMint,
          faceDetail: AvatarFaceDetail.none,
          accessory: AvatarAccessory.none,
          backdrop: AvatarBackdrop.sageCalm,
        ),
      PartnerAvatar.glassesNeat => AvatarConfig(
          gender: AvatarGender.male,
          basePreset: avatar.name,
          skinTone: AvatarSkinTone.peachWarm,
          hairStyle: AvatarHairStyle.neatPart,
          hairColor: AvatarHairColor.espresso,
          outfitStyle: AvatarOutfitStyle.collaredShirt,
          outfitColor: AvatarOutfitColor.butterCream,
          faceDetail: AvatarFaceDetail.none,
          accessory: AvatarAccessory.roundGlasses,
          backdrop: AvatarBackdrop.peachSun,
        ),
      PartnerAvatar.beanieChill => AvatarConfig(
          gender: AvatarGender.male,
          basePreset: avatar.name,
          skinTone: AvatarSkinTone.caramel,
          hairStyle: AvatarHairStyle.beanieHair,
          hairColor: AvatarHairColor.caramel,
          outfitStyle: AvatarOutfitStyle.cozyHoodie,
          outfitColor: AvatarOutfitColor.charcoal,
          faceDetail: AvatarFaceDetail.none,
          accessory: AvatarAccessory.beanieHat,
          backdrop: AvatarBackdrop.midnightVelvet,
        ),
    };
  }

  /// Mengurai peta mentah secara defensif dan memvalidasi kecocokan [gender].
  factory AvatarConfig.fromMap(
    Map<String, dynamic>? raw, {
    required AvatarGender gender,
    required AvatarConfig fallback,
  }) {
    final safeFallbackHair = fallback.hairStyle.gender == gender
        ? fallback.hairStyle
        : AvatarHairStyle.forGender(gender).first;
    final allowedDetails = AvatarFaceDetail.forGender(gender);
    final safeFallbackDetail = allowedDetails.contains(fallback.faceDetail)
        ? fallback.faceDetail
        : AvatarFaceDetail.none;

    if (raw == null || raw.isEmpty) {
      return fallback.copyWith(
        gender: gender,
        hairStyle: safeFallbackHair,
        faceDetail: safeFallbackDetail,
      );
    }

    final rawBasePreset = raw['basePreset'];
    final basePreset = rawBasePreset is String && rawBasePreset.trim().isNotEmpty
        ? rawBasePreset.trim()
        : fallback.basePreset;

    final parsedHair = enumOrNull(AvatarHairStyle.values, raw['hairStyle']);
    final hairStyle =
        parsedHair != null && parsedHair.gender == gender
            ? parsedHair
            : safeFallbackHair;

    final parsedDetail = enumOrNull(AvatarFaceDetail.values, raw['faceDetail']);
    final faceDetail =
        parsedDetail != null && allowedDetails.contains(parsedDetail)
            ? parsedDetail
            : safeFallbackDetail;

    return AvatarConfig(
      gender: gender,
      basePreset: basePreset,
      skinTone:
          enumOrNull(AvatarSkinTone.values, raw['skinTone']) ??
          fallback.skinTone,
      hairStyle: hairStyle,
      hairColor:
          enumOrNull(AvatarHairColor.values, raw['hairColor']) ??
          fallback.hairColor,
      outfitStyle:
          enumOrNull(AvatarOutfitStyle.values, raw['outfitStyle']) ??
          fallback.outfitStyle,
      outfitColor:
          enumOrNull(AvatarOutfitColor.values, raw['outfitColor']) ??
          fallback.outfitColor,
      faceDetail: faceDetail,
      accessory:
          enumOrNull(AvatarAccessory.values, raw['accessory']) ??
          fallback.accessory,
      backdrop:
          enumOrNull(AvatarBackdrop.values, raw['backdrop']) ??
          fallback.backdrop,
    );
  }

  /// Mengekspor konfigurasi menjadi 9 kunci penyimpanan Firestore.
  Map<String, String> toMap() => {
        'basePreset': basePreset,
        'skinTone': skinTone.name,
        'hairStyle': hairStyle.name,
        'hairColor': hairColor.name,
        'outfitStyle': outfitStyle.name,
        'outfitColor': outfitColor.name,
        'faceDetail': faceDetail.name,
        'accessory': accessory.name,
        'backdrop': backdrop.name,
      };

  /// Membuat salinan dengan nilai baru pada atribut tertentu.
  AvatarConfig copyWith({
    AvatarGender? gender,
    String? basePreset,
    AvatarSkinTone? skinTone,
    AvatarHairStyle? hairStyle,
    AvatarHairColor? hairColor,
    AvatarOutfitStyle? outfitStyle,
    AvatarOutfitColor? outfitColor,
    AvatarFaceDetail? faceDetail,
    AvatarAccessory? accessory,
    AvatarBackdrop? backdrop,
  }) =>
      AvatarConfig(
        gender: gender ?? this.gender,
        basePreset: basePreset ?? this.basePreset,
        skinTone: skinTone ?? this.skinTone,
        hairStyle: hairStyle ?? this.hairStyle,
        hairColor: hairColor ?? this.hairColor,
        outfitStyle: outfitStyle ?? this.outfitStyle,
        outfitColor: outfitColor ?? this.outfitColor,
        faceDetail: faceDetail ?? this.faceDetail,
        accessory: accessory ?? this.accessory,
        backdrop: backdrop ?? this.backdrop,
      );

  /// Mengacak tampilan avatar sesuai batasan [gender] sambil menjaga [basePreset].
  AvatarConfig randomized(Random random) {
    final hairChoices = AvatarHairStyle.forGender(gender);
    final detailChoices = AvatarFaceDetail.forGender(gender);
    return AvatarConfig(
      gender: gender,
      basePreset: basePreset,
      skinTone: AvatarSkinTone.values[random.nextInt(AvatarSkinTone.values.length)],
      hairStyle: hairChoices[random.nextInt(hairChoices.length)],
      hairColor: AvatarHairColor.values[random.nextInt(AvatarHairColor.values.length)],
      outfitStyle:
          AvatarOutfitStyle.values[random.nextInt(AvatarOutfitStyle.values.length)],
      outfitColor:
          AvatarOutfitColor.values[random.nextInt(AvatarOutfitColor.values.length)],
      faceDetail: detailChoices[random.nextInt(detailChoices.length)],
      accessory:
          AvatarAccessory.values[random.nextInt(AvatarAccessory.values.length)],
      backdrop: AvatarBackdrop.values[random.nextInt(AvatarBackdrop.values.length)],
    );
  }

  /// Menyamakan warna pakaian dengan avatar pasangan [other].
  AvatarConfig matchOutfitColorFrom(AvatarConfig other) =>
      copyWith(outfitColor: other.outfitColor);

  /// Menyamakan latar belakang dengan avatar pasangan [other].
  AvatarConfig matchBackdropFrom(AvatarConfig other) =>
      copyWith(backdrop: other.backdrop);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AvatarConfig &&
          runtimeType == other.runtimeType &&
          gender == other.gender &&
          basePreset == other.basePreset &&
          skinTone == other.skinTone &&
          hairStyle == other.hairStyle &&
          hairColor == other.hairColor &&
          outfitStyle == other.outfitStyle &&
          outfitColor == other.outfitColor &&
          faceDetail == other.faceDetail &&
          accessory == other.accessory &&
          backdrop == other.backdrop;

  @override
  int get hashCode => Object.hash(
        gender,
        basePreset,
        skinTone,
        hairStyle,
        hairColor,
        outfitStyle,
        outfitColor,
        faceDetail,
        accessory,
        backdrop,
      );
}
