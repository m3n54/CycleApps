import 'package:flutter/material.dart';
import 'package:siklus/domain/avatar_config.dart';

/// Kumpulan empat warna untuk shading soft-clay 2.5D (sorotan, dasar, bayangan, rim).
class ClayColorRamp {
  const ClayColorRamp({
    required this.base,
    required this.highlight,
    required this.shadow,
    required this.rim,
  });

  final Color base;
  final Color highlight;
  final Color shadow;
  final Color rim;
}

/// Warna latar belakang radial dan cincin tepi medali avatar untuk mode terang/gelap.
class ClayBackdropColors {
  const ClayBackdropColors({
    required this.center,
    required this.edge,
    required this.ring,
  });

  final Color center;
  final Color edge;
  final Color ring;
}

/// Palet warna soft-clay 2.5D bergaya Pixar-chibi untuk seluruh elemen avatar Siklus.
class ClayPalette {
  const ClayPalette._();

  /// Mengembalikan ramp warna kulit dengan kehangatan subsurface pada bayangan.
  static ClayColorRamp skin(AvatarSkinTone tone) => switch (tone) {
        AvatarSkinTone.porcelain => const ClayColorRamp(
            base: Color(0xFFFCE5D8),
            highlight: Color(0xFFFFF5EE),
            shadow: Color(0xFFE3BAA9),
            rim: Color(0xFFFFE8DA),
          ),
        AvatarSkinTone.peachWarm => const ClayColorRamp(
            base: Color(0xFFF7CEB5),
            highlight: Color(0xFFFFE9D7),
            shadow: Color(0xFFD49C82),
            rim: Color(0xFFFFE0C8),
          ),
        AvatarSkinTone.honey => const ClayColorRamp(
            base: Color(0xFFE9B48C),
            highlight: Color(0xFFFAD4B3),
            shadow: Color(0xFFBF815C),
            rim: Color(0xFFF6C8A0),
          ),
        AvatarSkinTone.caramel => const ClayColorRamp(
            base: Color(0xFFC98C62),
            highlight: Color(0xFFE4B089),
            shadow: Color(0xFF995F3C),
            rim: Color(0xFFDDA076),
          ),
        AvatarSkinTone.mocha => const ClayColorRamp(
            base: Color(0xFF8E5B3E),
            highlight: Color(0xFFB47E5E),
            shadow: Color(0xFF603824),
            rim: Color(0xFFAE7858),
          ),
      };

  /// Mengembalikan ramp warna rambut dengan kilau satin dan bayangan kromatik.
  static ClayColorRamp hair(AvatarHairColor color) => switch (color) {
        AvatarHairColor.espresso => const ClayColorRamp(
            base: Color(0xFF3E2A25),
            highlight: Color(0xFF6B4E46),
            shadow: Color(0xFF221513),
            rim: Color(0xFF7C5C54),
          ),
        AvatarHairColor.chestnut => const ClayColorRamp(
            base: Color(0xFF6B4230),
            highlight: Color(0xFF9C6A50),
            shadow: Color(0xFF432519),
            rim: Color(0xFFAC7A5F),
          ),
        AvatarHairColor.caramel => const ClayColorRamp(
            base: Color(0xFFA86D3E),
            highlight: Color(0xFFD49B68),
            shadow: Color(0xFF724321),
            rim: Color(0xFFE0AA76),
          ),
        AvatarHairColor.sunnyBlonde => const ClayColorRamp(
            base: Color(0xFFEAC46E),
            highlight: Color(0xFFFCE29E),
            shadow: Color(0xFFBD8F3B),
            rim: Color(0xFFFFF0BC),
          ),
        AvatarHairColor.peachCoral => const ClayColorRamp(
            base: Color(0xFFE68872),
            highlight: Color(0xFFFBB6A3),
            shadow: Color(0xFFB45646),
            rim: Color(0xFFFFC7B8),
          ),
        AvatarHairColor.lilacPastel => const ClayColorRamp(
            base: Color(0xFFA88AD1),
            highlight: Color(0xFFD1BBEF),
            shadow: Color(0xFF73579B),
            rim: Color(0xFFDFCCFA),
          ),
        AvatarHairColor.midnightBlue => const ClayColorRamp(
            base: Color(0xFF2E3A5C),
            highlight: Color(0xFF576A97),
            shadow: Color(0xFF182038),
            rim: Color(0xFF6F82B0),
          ),
        AvatarHairColor.roseBrown => const ClayColorRamp(
            base: Color(0xFF7E4D54),
            highlight: Color(0xFFB27A82),
            shadow: Color(0xFF4E2A31),
            rim: Color(0xFFC48E96),
          ),
      };

  /// Mengembalikan ramp warna pakaian bernuansa matte-plush yang lembut.
  static ClayColorRamp outfit(AvatarOutfitColor color) => switch (color) {
        AvatarOutfitColor.blushRose => const ClayColorRamp(
            base: Color(0xFFEE9CAE),
            highlight: Color(0xFFFAC4D0),
            shadow: Color(0xFFBC6478),
            rim: Color(0xFFFFD4DE),
          ),
        AvatarOutfitColor.lavender => const ClayColorRamp(
            base: Color(0xFFA78CE0),
            highlight: Color(0xFFCEBBF5),
            shadow: Color(0xFF7258AE),
            rim: Color(0xFFDDD0FA),
          ),
        AvatarOutfitColor.skyBlue => const ClayColorRamp(
            base: Color(0xFF76B5E8),
            highlight: Color(0xFFACD8F8),
            shadow: Color(0xFF4782B6),
            rim: Color(0xFFC3E4FC),
          ),
        AvatarOutfitColor.sageMint => const ClayColorRamp(
            base: Color(0xFF7EB99D),
            highlight: Color(0xFFB0DEC7),
            shadow: Color(0xFF4F876D),
            rim: Color(0xFFC6E8D6),
          ),
        AvatarOutfitColor.butterCream => const ClayColorRamp(
            base: Color(0xFFF1DFB6),
            highlight: Color(0xFFFCF1D8),
            shadow: Color(0xFFC6AE7B),
            rim: Color(0xFFFFF7E6),
          ),
        AvatarOutfitColor.charcoal => const ClayColorRamp(
            base: Color(0xFF4A4F5C),
            highlight: Color(0xFF757C8E),
            shadow: Color(0xFF2B2F39),
            rim: Color(0xFF8D94A6),
          ),
        AvatarOutfitColor.terracotta => const ClayColorRamp(
            base: Color(0xFFCB7356),
            highlight: Color(0xFFE9A086),
            shadow: Color(0xFF954932),
            rim: Color(0xFFF2B49C),
          ),
        AvatarOutfitColor.berryPink => const ClayColorRamp(
            base: Color(0xFFD25B84),
            highlight: Color(0xFFF092B3),
            shadow: Color(0xFF973357),
            rim: Color(0xFFF8AEC7),
          ),
      };

  /// Mengembalikan warna latar belakang pastel (Light) atau velvet hangat (Dark).
  static ClayBackdropColors backdrop(
    AvatarBackdrop theme, {
    required bool isDark,
  }) =>
      switch ((theme, isDark)) {
        (AvatarBackdrop.blushPink, false) => const ClayBackdropColors(
            center: Color(0xFFFFF1F5),
            edge: Color(0xFFF9D1DE),
            ring: Color(0xFFEBA9C0),
          ),
        (AvatarBackdrop.blushPink, true) => const ClayBackdropColors(
            center: Color(0xFF442636),
            edge: Color(0xFF2A1722),
            ring: Color(0xFF693C53),
          ),
        (AvatarBackdrop.lilacDream, false) => const ClayBackdropColors(
            center: Color(0xFFF5F0FF),
            edge: Color(0xFFDDD0F9),
            ring: Color(0xFFC3AFE9),
          ),
        (AvatarBackdrop.lilacDream, true) => const ClayBackdropColors(
            center: Color(0xFF36284F),
            edge: Color(0xFF201831),
            ring: Color(0xFF57427E),
          ),
        (AvatarBackdrop.peachSun, false) => const ClayBackdropColors(
            center: Color(0xFFFFF6EB),
            edge: Color(0xFFFCD8BC),
            ring: Color(0xFFEBB793),
          ),
        (AvatarBackdrop.peachSun, true) => const ClayBackdropColors(
            center: Color(0xFF462C22),
            edge: Color(0xFF2B1B15),
            ring: Color(0xFF6F4738),
          ),
        (AvatarBackdrop.skyMist, false) => const ClayBackdropColors(
            center: Color(0xFFEFF8FF),
            edge: Color(0xFFCBE6FC),
            ring: Color(0xFFA1CDEF),
          ),
        (AvatarBackdrop.skyMist, true) => const ClayBackdropColors(
            center: Color(0xFF213548),
            edge: Color(0xFF14212E),
            ring: Color(0xFF395875),
          ),
        (AvatarBackdrop.sageCalm, false) => const ClayBackdropColors(
            center: Color(0xFFEFFAF4),
            edge: Color(0xFFC9EAD7),
            ring: Color(0xFF9ED1B5),
          ),
        (AvatarBackdrop.sageCalm, true) => const ClayBackdropColors(
            center: Color(0xFF223B32),
            edge: Color(0xFF15251F),
            ring: Color(0xFF3A6153),
          ),
        (AvatarBackdrop.midnightVelvet, false) => const ClayBackdropColors(
            center: Color(0xFFECEFF8),
            edge: Color(0xFFC8D0E8),
            ring: Color(0xFF9CA8CC),
          ),
        (AvatarBackdrop.midnightVelvet, true) => const ClayBackdropColors(
            center: Color(0xFF262D47),
            edge: Color(0xFF151A2C),
            ring: Color(0xFF444F7A),
          ),
      };
}
