import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:siklus/domain/avatar_config.dart';
import 'package:siklus/domain/cycle_mascot.dart';

import 'accessory_layers.dart';
import 'clay_palette.dart';
import 'expression_layers.dart';
import 'hair_layers.dart';
import 'outfit_layers.dart';

/// Melukis potret avatar modular bergaya soft-clay 2.5D dalam 8 lapisan terurut:
/// 1. Latar radial medali + vignette lembut
/// 2. Siluet rambut belakang (dengan penyesuaian beanie + cepol)
/// 3. Leher, bayangan dagu, dan bahu pakaian
/// 4. Kepala & telinga 3D soft-clay
/// 5. Detail wajah (perona pipi, bintik, tahi lalat, atau kumis tipis)
/// 6. Ekspresi mata, alis, hidung, dan mulut (termasuk animasi kedip)
/// 7. Poni, helaian depan, dan kilau mahkota rambut
/// 8. Aksesori modular di lapisan paling atas
class ClayAvatarPainter extends CustomPainter {
  const ClayAvatarPainter({
    required this.config,
    this.mood = MascotMoodState.sparklingHappy,
    this.blinkProgress = 0.0,
    this.isDark = false,
  });

  final AvatarConfig config;
  final MascotMoodState mood;
  final double blinkProgress;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || !size.isFinite) return;

    final backdropColors = ClayPalette.backdrop(config.backdrop, isDark: isDark);
    final skinRamp = ClayPalette.skin(config.skinTone);
    final hairRamp = ClayPalette.hair(config.hairColor);
    final outfitRamp = ClayPalette.outfit(config.outfitColor);

    // 1. Latar radial medali + vignette dalam lembut.
    _drawBackdrop(canvas, size, backdropColors, isDark: isDark);

    // 2. Siluet rambut belakang (tekan cepol/ikal/ekor atas saat memakai beanie agar rapi).
    final clipForBeanie = config.accessory == AvatarAccessory.beanieHat &&
        (config.hairStyle == AvatarHairStyle.cuteBun ||
            config.hairStyle == AvatarHairStyle.fluffyCurly ||
            config.hairStyle == AvatarHairStyle.highPonytail);
    if (clipForBeanie) {
      final clipTopY = config.hairStyle == AvatarHairStyle.highPonytail
          ? size.height * 0.255
          : size.height * 0.165;
      canvas.save();
      canvas.clipRect(
        Rect.fromLTRB(0, clipTopY, size.width, size.height),
      );
      drawBackHair(canvas, size, config, hairRamp);
      canvas.restore();
    } else {
      drawBackHair(canvas, size, config, hairRamp);
    }

    // 3. Leher, bayangan dagu, dan bahu/torso pakaian penuh hingga tepi bawah.
    drawOutfit(canvas, size, config, outfitRamp, skinRamp);

    // 4. Telinga & kepala 3D soft-clay selaras dengan seluruh jangkar koordinat.
    _drawHeadAndEars(canvas, size, skinRamp);

    // 5. Detail wajah opsional.
    drawFaceDetail(canvas, size, config, skinRamp);

    // 6. Ekspresi mata glossy, alis, hidung, dan mulut.
    drawExpression(
      canvas,
      size,
      gender: config.gender,
      mood: mood,
      blinkProgress: blinkProgress,
    );

    // 7. Poni, helaian samping, dan kilau rambut depan.
    drawFrontHair(canvas, size, config, hairRamp);

    // 8. Aksesori modular (termasuk anting mungil yang mengintip di tepi lobus
    // agar tidak tertutup 63-87% oleh helaian samping rambut default).
    drawAccessory(canvas, size, config, hairRamp);
  }

  @override
  bool shouldRepaint(covariant ClayAvatarPainter oldDelegate) =>
      oldDelegate.config != config ||
      oldDelegate.mood != mood ||
      oldDelegate.blinkProgress != blinkProgress ||
      oldDelegate.isDark != isDark;
}

void _drawBackdrop(
  Canvas canvas,
  Size size,
  ClayBackdropColors colors, {
  required bool isDark,
}) {
  final bounds = Offset.zero & size;

  canvas.drawRect(
    bounds,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, -0.16),
        radius: 0.86,
        colors: [colors.center, colors.edge],
        stops: const [0.0, 1.0],
      ).createShader(bounds),
  );

  // Sorotan atmosfer halus di sudut kiri-atas untuk kedalaman medali 2.5D.
  canvas.drawRect(
    bounds,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.36, -0.46),
        radius: 0.62,
        colors: [
          Colors.white.withValues(alpha: isDark ? 0.08 : 0.32),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(bounds),
  );

  // Vignette dalam lembut di sepanjang lingkar luar medali.
  final vignetteColor = (isDark ? Colors.black : colors.ring).withValues(
    alpha: isDark ? 0.28 : 0.20,
  );
  canvas.drawRect(
    bounds,
    Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 0.56,
        colors: [
          Colors.transparent,
          Colors.transparent,
          vignetteColor,
        ],
        stops: const [0.0, 0.72, 1.0],
      ).createShader(bounds),
  );
}

void _drawHeadAndEars(
  Canvas canvas,
  Size size,
  ClayColorRamp skinRamp,
) {
  final w = size.width;
  final h = size.height;
  final s = math.min(w, h);
  final isThumb = s <= 60;

  // Telinga kiri & kanan: bagian atas bertemu tangkai kacamata (~y=0.43),
  // bagian cuping menopang anting mungil di (0.245 / 0.755, 0.515).
  for (final side in const [-1, 1]) {
    final earCenter = Offset(w * (0.50 + side * 0.246), h * 0.485);
    final earRect = Rect.fromCenter(
      center: Offset.zero,
      width: w * 0.084,
      height: h * 0.112,
    );

    canvas.save();
    canvas.translate(earCenter.dx, earCenter.dy);
    canvas.rotate(side * 0.08);

    // Bayangan halus di belakang cuping telinga (bebas MaskFilter.blur).
    if (!isThumb) {
      final earShadowRect = earRect.shift(Offset(0, s * 0.008)).inflate(s * 0.010);
      canvas.drawOval(
        earShadowRect,
        Paint()
          ..shader = RadialGradient(
            colors: [
              skinRamp.shadow.withValues(alpha: 0.24),
              skinRamp.shadow.withValues(alpha: 0.0),
            ],
          ).createShader(earShadowRect),
      );
    }

    // Volume telinga 3D soft-clay.
    canvas.drawOval(
      earRect,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(-0.25 * side, -0.35),
          radius: 0.95,
          colors: [skinRamp.highlight, skinRamp.base, skinRamp.shadow],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(earRect),
    );

    // Cekungan lembut daun telinga bagian dalam.
    if (!isThumb) {
      final innerEarRect = Rect.fromCenter(
        center: Offset(-side * w * 0.008, h * 0.004),
        width: w * 0.046,
        height: h * 0.062,
      );
      canvas.drawOval(
        innerEarRect,
        Paint()
          ..shader = RadialGradient(
            colors: [
              skinRamp.shadow.withValues(alpha: 0.44),
              skinRamp.shadow.withValues(alpha: 0.0),
            ],
          ).createShader(innerEarRect),
      );
    }

    canvas.restore();
  }

  // Kepala oval soft-clay tepat di (0.50, 0.45) dengan rx=0.24, ry=0.255.
  final headRect = Rect.fromCenter(
    center: Offset(w * 0.50, h * 0.45),
    width: w * 0.48,
    height: h * 0.51,
  );
  final headPath = Path()..addOval(headRect);

  // Bayangan lembut kepala di atas pangkal leher (RadialGradient tanpa MaskFilter.blur).
  if (!isThumb) {
    final headShadowRect = headRect.shift(Offset(0, s * 0.016)).inflate(s * 0.018);
    canvas.drawOval(
      headShadowRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            skinRamp.shadow.withValues(alpha: 0.26),
            skinRamp.shadow.withValues(alpha: 0.14),
            skinRamp.shadow.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.72, 1.0],
        ).createShader(headShadowRect),
    );
  }

  // Shading utama 3D soft-clay dari arah sorotan kiri-atas ke bayangan hangat.
  canvas.drawPath(
    headPath,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.28, -0.36),
        radius: 1.02,
        colors: [skinRamp.highlight, skinRamp.base, skinRamp.shadow],
        stops: const [0.0, 0.56, 1.0],
      ).createShader(headRect),
  );

  // Kilau permukaan lembut & rim-light tepi di dalam siluet kepala (tanpa MaskFilter.blur).
  if (!isThumb) {
    canvas.save();
    canvas.clipPath(headPath);

    final specularRect = Rect.fromCenter(
      center: Offset(w * 0.43, h * 0.34),
      width: w * 0.22,
      height: h * 0.14,
    );
    canvas.drawOval(
      specularRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            skinRamp.highlight.withValues(alpha: 0.34),
            skinRamp.highlight.withValues(alpha: 0.0),
          ],
        ).createShader(specularRect),
    );

    canvas.drawPath(
      headPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.016
        ..color = skinRamp.rim.withValues(alpha: 0.22),
    );

    canvas.restore();
  }
}
