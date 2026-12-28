import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:siklus/domain/avatar_config.dart';
import 'package:siklus/domain/cycle_mascot.dart';

import 'clay_palette.dart';

/// Menggambar detail wajah opsional (perona pipi, bintik imut, tahi lalat, atau
/// kumis tipis) di atas kulit wajah yang telah dirender.
void drawFaceDetail(
  Canvas canvas,
  Size size,
  AvatarConfig config,
  ClayColorRamp skinRamp,
) {
  final w = size.width;
  final h = size.height;
  final s = math.min(w, h);

  switch (config.faceDetail) {
    case AvatarFaceDetail.none:
      return;
    case AvatarFaceDetail.softBlush:
      _drawBlush(canvas, w, h, s, const Color(0xFFF2918B), alpha: 0.34, scale: 1.0);
    case AvatarFaceDetail.rosyBlush:
      _drawBlush(canvas, w, h, s, const Color(0xFFEE7389), alpha: 0.48, scale: 1.12);
      // Kilau mungil di atas pipi merona cerah (bebas MaskFilter.blur).
      if (s > 60) {
        for (final cx in const [0.325, 0.645]) {
          final sheenRect = Rect.fromCenter(
            center: Offset(w * cx, h * 0.508),
            width: w * 0.028,
            height: h * 0.015,
          );
          canvas.drawOval(
            sheenRect,
            Paint()
              ..shader = RadialGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.42),
                  Colors.white.withValues(alpha: 0.0),
                ],
              ).createShader(sheenRect),
          );
        }
      }
    case AvatarFaceDetail.cuteFreckles:
      _drawBlush(canvas, w, h, s, const Color(0xFFF09184), alpha: 0.32, scale: 1.0);
      final dotPaint = Paint()..color = const Color(0xFF9C5E44).withValues(alpha: 0.58);
      for (final offset in const [
        Offset(0.322, 0.520),
        Offset(0.345, 0.534),
        Offset(0.362, 0.517),
        Offset(0.678, 0.520),
        Offset(0.655, 0.534),
        Offset(0.638, 0.517),
      ]) {
        canvas.drawCircle(Offset(w * offset.dx, h * offset.dy), s * 0.0058, dotPaint);
      }
    case AvatarFaceDetail.beautyMark:
      _drawBlush(canvas, w, h, s, const Color(0xFFF2918B), alpha: 0.30, scale: 0.96);
      final markCenter = Offset(w * 0.632, h * 0.522);
      canvas.drawCircle(
        markCenter,
        s * 0.0082,
        Paint()..color = const Color(0xFF472B24).withValues(alpha: 0.85),
      );
      canvas.drawCircle(
        markCenter.translate(-s * 0.0022, -s * 0.0022),
        s * 0.0022,
        Paint()..color = Colors.white.withValues(alpha: 0.35),
      );
    case AvatarFaceDetail.lightStubble:
      _drawLightStubble(canvas, w, h, s, skinRamp);
  }
}

/// Menggambar mata glossy 2.5D, alis, hidung mungil, dan ekspresi mulut sesuai
/// [gender], [mood], dan progres kedipan [blinkProgress] (`0.0..1.0`).
void drawExpression(
  Canvas canvas,
  Size size, {
  required AvatarGender gender,
  required MascotMoodState mood,
  required double blinkProgress,
}) {
  final w = size.width;
  final h = size.height;
  final s = math.min(w, h);
  final clampedBlink = blinkProgress.clamp(0.0, 1.0);
  final easedBlink = clampedBlink * clampedBlink * (3.0 - 2.0 * clampedBlink);
  final isFemale = gender == AvatarGender.female;

  _drawNose(canvas, w, h, s);
  _drawEyebrows(canvas, w, h, s, isFemale: isFemale, mood: mood);
  _drawEyes(
    canvas,
    w,
    h,
    s,
    isFemale: isFemale,
    mood: mood,
    blink: easedBlink,
  );
  _drawMouth(canvas, w, h, s, isFemale: isFemale, mood: mood);
}

void _drawBlush(
  Canvas canvas,
  double w,
  double h,
  double s,
  Color color, {
  required double alpha,
  required double scale,
}) {
  for (final cx in const [0.34, 0.66]) {
    final rect = Rect.fromCenter(
      center: Offset(w * cx, h * 0.525),
      width: w * 0.132 * scale,
      height: h * 0.078 * scale,
    );
    canvas.drawOval(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: alpha * 0.42),
            color.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(rect),
    );
  }
}

void _drawLightStubble(
  Canvas canvas,
  double w,
  double h,
  double s,
  ClayColorRamp skinRamp,
) {
  final headPath = Path()
    ..addOval(
      Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.45),
        width: w * 0.48,
        height: h * 0.51,
      ),
    );
  canvas.save();
  canvas.clipPath(headPath);

  final washColor = Color.lerp(skinRamp.shadow, const Color(0xFF3E302C), 0.36)!;
  final chinRect = Rect.fromCenter(
    center: Offset(w * 0.50, h * 0.645),
    width: w * 0.36,
    height: h * 0.16,
  );
  canvas.drawOval(
    chinRect,
    Paint()
      ..shader = RadialGradient(
        colors: [
          washColor.withValues(alpha: 0.18),
          washColor.withValues(alpha: 0.08),
          washColor.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.62, 1.0],
      ).createShader(chinRect),
  );

  // Bayangan kumis tipis lembut di atas bibir (RadialGradient tanpa MaskFilter.blur).
  final mustacheRect = Rect.fromCenter(
    center: Offset(w * 0.50, h * 0.548),
    width: w * 0.145,
    height: h * 0.030,
  );
  canvas.drawOval(
    mustacheRect,
    Paint()
      ..shader = RadialGradient(
        colors: [
          washColor.withValues(alpha: 0.18),
          washColor.withValues(alpha: 0.0),
        ],
      ).createShader(mustacheRect),
  );
  // Titik halus mikro di dagu agar tekstur terlihat alami.
  final dotPaint = Paint()..color = washColor.withValues(alpha: 0.30);
  for (var i = 0; i < 15; i++) {
    final angle = math.pi * (0.14 + i * 0.051);
    final dx = 0.50 + math.cos(angle) * 0.118;
    final dy = 0.585 + math.sin(angle) * 0.088;
    canvas.drawCircle(Offset(w * dx, h * dy), s * 0.0030, dotPaint);
  }

  canvas.restore();
}

void _drawNose(Canvas canvas, double w, double h, double s) {
  final center = Offset(w * 0.50, h * 0.515);
  final isThumb = s <= 60;
  // Bayangan lembut di bawah hidung mungil (RadialGradient tanpa MaskFilter.blur).
  if (!isThumb) {
    final shadowRect = Rect.fromCenter(
      center: center.translate(0, s * 0.007),
      width: w * 0.044,
      height: h * 0.024,
    );
    canvas.drawOval(
      shadowRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF9B5A48).withValues(alpha: 0.22),
            const Color(0xFF9B5A48).withValues(alpha: 0.0),
          ],
        ).createShader(shadowRect),
    );
  }
  // Lengkung ujung hidung lembut + titik sorotan atas-kiri.
  canvas.drawArc(
    Rect.fromCenter(center: center, width: w * 0.034, height: h * 0.020),
    0.25,
    math.pi - 0.50,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.007
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFB5725E).withValues(alpha: 0.45),
  );
  if (!isThumb) {
    final hlCenter = center.translate(-s * 0.006, -s * 0.003);
    canvas.drawCircle(
      hlCenter,
      s * 0.0055,
      Paint()..color = Colors.white.withValues(alpha: 0.30),
    );
  }
}

void _drawEyebrows(
  Canvas canvas,
  double w,
  double h,
  double s, {
  required bool isFemale,
  required MascotMoodState mood,
}) {
  final stroke = s * (isFemale ? 0.011 : 0.016);
  final browColor = const Color(0xFF4B322C).withValues(alpha: isFemale ? 0.72 : 0.78);
  final paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = stroke
    ..strokeCap = StrokeCap.round
    ..color = browColor;

  for (final side in const [-1, 1]) {
    final cx = w * (0.50 + side * 0.095);
    final halfW = w * (isFemale ? 0.038 : 0.042);
    late final Offset p0;
    late final Offset cp;
    late final Offset p1;

    switch (mood) {
      case MascotMoodState.comfyRest:
        p0 = Offset(cx - side * halfW, h * 0.392);
        cp = Offset(cx, h * 0.382);
        p1 = Offset(cx + side * halfW, h * 0.396);
      case MascotMoodState.sparklingHappy:
        p0 = Offset(cx - side * halfW, h * 0.380);
        cp = Offset(cx, h * 0.366);
        p1 = Offset(cx + side * halfW, h * 0.382);
      case MascotMoodState.glowingLove:
        p0 = Offset(cx - side * halfW, h * 0.383);
        cp = Offset(cx, h * 0.369);
        p1 = Offset(cx + side * halfW, h * 0.386);
      case MascotMoodState.cravingPouty:
        // Ujung dalam alis sedikit terangkat agar ekspresi manja menggemaskan.
        p0 = Offset(cx - side * halfW, h * 0.378);
        cp = Offset(cx, h * 0.384);
        p1 = Offset(cx + side * halfW, h * 0.399);
    }

    canvas.drawPath(
      Path()
        ..moveTo(p0.dx, p0.dy)
        ..quadraticBezierTo(cp.dx, cp.dy, p1.dx, p1.dy),
      paint,
    );
  }
}

void _drawEyes(
  Canvas canvas,
  double w,
  double h,
  double s, {
  required bool isFemale,
  required MascotMoodState mood,
  required double blink,
}) {
  final openness = (1.0 - blink).clamp(0.0, 1.0);
  final moodScaleY = switch (mood) {
    MascotMoodState.comfyRest => 0.72,
    MascotMoodState.sparklingHappy => 1.06,
    MascotMoodState.glowingLove => 1.02,
    MascotMoodState.cravingPouty => 1.04,
  };

  for (final side in const [-1, 1]) {
    final center = Offset(w * (0.50 + side * 0.095), h * 0.46);
    if (openness < 0.22) {
      _drawClosedEye(canvas, center, w, h, s, side: side, isFemale: isFemale);
      continue;
    }

    final rx = w * (isFemale ? 0.044 : 0.039);
    final ry = h * (isFemale ? 0.052 : 0.045) * moodScaleY * openness;
    final eyeRect = Rect.fromCenter(center: center, width: rx * 2, height: ry * 2);

    // Bayangan soket mata atas lembut (RadialGradient tanpa MaskFilter.blur).
    if (s > 60) {
      final socketRect = Rect.fromCenter(
        center: center.translate(0, -ry * 0.14),
        width: rx * 2.55,
        height: ry * 2.40,
      );
      canvas.drawOval(
        socketRect,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFF8C5343).withValues(alpha: 0.15),
              const Color(0xFF8C5343).withValues(alpha: 0.0),
            ],
          ).createShader(socketRect),
      );
    }

    // Iris gelap bergradien lembut dengan pantulan cahaya hangat di bagian bawah.
    canvas.save();
    canvas.clipPath(Path()..addOval(eyeRect));
    canvas.drawRect(
      eyeRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1E1418), Color(0xFF3A2426), Color(0xFF634039)],
          stops: [0.0, 0.52, 1.0],
        ).createShader(eyeRect),
    );

    // Pupil dalam agar mata tampak berdimensi.
    canvas.drawOval(
      Rect.fromCenter(center: center.translate(0, -ry * 0.06), width: rx * 1.15, height: ry * 1.10),
      Paint()..color = const Color(0xFF191014).withValues(alpha: 0.65),
    );

    // Pantulan cahaya bawah (bounce light) khas mata Pixar-chibi.
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, ry * 0.62),
        width: rx * 1.48,
        height: ry * 0.62,
      ),
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFD8C4).withValues(alpha: 0.62),
            const Color(0xFF9F6B5D).withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCenter(center: center.translate(0, ry * 0.62), width: rx * 1.5, height: ry * 0.68),
        ),
    );

    // Catchlight utama kiri-atas dan titik sekunder kanan-bawah.
    if (mood == MascotMoodState.glowingLove) {
      _drawHeartCatchlight(
        canvas,
        center.translate(-rx * 0.30, -ry * 0.30),
        s * (isFemale ? 0.023 : 0.017),
        const Color(0xFFFFEEF4),
      );
      canvas.drawCircle(
        center.translate(rx * 0.34, ry * 0.30),
        s * 0.0085,
        Paint()..color = Colors.white.withValues(alpha: 0.90),
      );
    } else {
      canvas.save();
      canvas.translate(center.dx - rx * 0.28, center.dy - ry * 0.32);
      canvas.rotate(-0.32);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: rx * 0.62, height: ry * 0.44),
        Paint()..color = Colors.white.withValues(alpha: 0.96),
      );
      canvas.restore();
      canvas.drawCircle(
        center.translate(rx * 0.33, ry * 0.31),
        s * (isFemale ? 0.0085 : 0.007),
        Paint()..color = Colors.white.withValues(alpha: 0.88),
      );
    }
    canvas.restore();

    // Garis bulu mata atas simetris (lebih lentik untuk perempuan, rapi untuk laki-laki).
    final leftFactor = side < 0 && isFemale ? 1.12 : 1.06;
    final rightFactor = side > 0 && isFemale ? 1.12 : 1.06;
    final leftEndY = center.dy - ry * (side < 0 && isFemale ? 0.28 : 0.20);
    final rightEndY = center.dy - ry * (side > 0 && isFemale ? 0.28 : 0.20);
    final lash = Path()
      ..moveTo(center.dx - rx * leftFactor, leftEndY)
      ..quadraticBezierTo(
        center.dx,
        center.dy - ry * 1.24,
        center.dx + rx * rightFactor,
        rightEndY,
      );
    canvas.drawPath(
      lash,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * (isFemale ? 0.0135 : 0.0115)
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF231618),
    );
    if (isFemale) {
      // Lentik kecil melengkung halus di sudut luar mata.
      final outerX = center.dx + side * rx * 1.02;
      final flick = Path()
        ..moveTo(outerX, center.dy - ry * 0.26)
        ..quadraticBezierTo(
          outerX + side * s * 0.011,
          center.dy - ry * 0.34,
          outerX + side * s * 0.018,
          center.dy - ry * 0.56,
        );
      canvas.drawPath(
        flick,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.009
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF231618),
      );
    }

    // Kilau bintang mungil di luar mata untuk mode ceria.
    if (mood == MascotMoodState.sparklingHappy && isFemale && side == 1) {
      _drawSparkleStar(canvas, center.translate(rx * 1.28, -ry * 0.90), s * 0.020);
    }
  }
}

void _drawClosedEye(
  Canvas canvas,
  Offset center,
  double w,
  double h,
  double s, {
  required int side,
  required bool isFemale,
}) {
  final rx = w * (isFemale ? 0.044 : 0.040);
  final lidPath = Path()
    ..moveTo(center.dx - rx, center.dy + h * 0.004)
    ..quadraticBezierTo(center.dx, center.dy + h * 0.030, center.dx + rx, center.dy + h * 0.004);
  if (s > 60) {
    canvas.drawPath(
      lidPath.shift(Offset(0, s * 0.006)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.014
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF8C5343).withValues(alpha: 0.12),
    );
  }
  canvas.drawPath(
    lidPath,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * (isFemale ? 0.0135 : 0.0115)
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF2C1B1E),
  );
  if (isFemale) {
    final outerX = center.dx + side * rx;
    canvas.drawLine(
      Offset(outerX, center.dy + h * 0.004),
      Offset(outerX + side * s * 0.013, center.dy + h * 0.015),
      Paint()
        ..strokeWidth = s * 0.0085
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF2C1B1E),
    );
  }
}

void _drawHeartCatchlight(Canvas canvas, Offset center, double size, Color color) {
  final path = Path()
    ..moveTo(center.dx, center.dy + size * 0.42)
    ..cubicTo(
      center.dx - size * 0.68,
      center.dy - size * 0.06,
      center.dx - size * 0.36,
      center.dy - size * 0.62,
      center.dx,
      center.dy - size * 0.18,
    )
    ..cubicTo(
      center.dx + size * 0.36,
      center.dy - size * 0.62,
      center.dx + size * 0.68,
      center.dy - size * 0.06,
      center.dx,
      center.dy + size * 0.42,
    )
    ..close();
  canvas.drawPath(path, Paint()..color = color);
}

void _drawSparkleStar(Canvas canvas, Offset center, double r) {
  final path = Path()
    ..moveTo(center.dx, center.dy - r)
    ..quadraticBezierTo(center.dx + r * 0.22, center.dy - r * 0.22, center.dx + r, center.dy)
    ..quadraticBezierTo(center.dx + r * 0.22, center.dy + r * 0.22, center.dx, center.dy + r)
    ..quadraticBezierTo(center.dx - r * 0.22, center.dy + r * 0.22, center.dx - r, center.dy)
    ..quadraticBezierTo(center.dx - r * 0.22, center.dy - r * 0.22, center.dx, center.dy - r)
    ..close();
  if (r >= 1.2) {
    final haloRect = Rect.fromCircle(center: center, radius: r * 1.45);
    canvas.drawCircle(
      center,
      r * 1.45,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFCA45).withValues(alpha: 0.42),
            const Color(0xFFFFCA45).withValues(alpha: 0.0),
          ],
        ).createShader(haloRect),
    );
  }
  canvas.drawPath(path, Paint()..color = const Color(0xFFFFE58F));
}

void _drawMouth(
  Canvas canvas,
  double w,
  double h,
  double s, {
  required bool isFemale,
  required MascotMoodState mood,
}) {
  final cx = w * 0.50;
  final cy = h * 0.575;
  final linePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = s * 0.0115
    ..strokeCap = StrokeCap.round
    ..color = const Color(0xFF7B4340);

  // Bayangan tipis bibir bawah untuk efek 2.5D lembut (tanpa MaskFilter.blur).
  if (s > 60) {
    final lipShadowRect = Rect.fromCenter(
      center: Offset(cx, cy + h * 0.025),
      width: w * 0.068,
      height: h * 0.022,
    );
    canvas.drawOval(
      lipShadowRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF9C5E4E).withValues(alpha: 0.18),
            const Color(0xFF9C5E4E).withValues(alpha: 0.0),
          ],
        ).createShader(lipShadowRect),
    );
  }

  switch (mood) {
    case MascotMoodState.comfyRest:
      canvas.drawPath(
        Path()
          ..moveTo(cx - w * 0.040, cy - h * 0.002)
          ..quadraticBezierTo(cx, cy + h * 0.022, cx + w * 0.040, cy - h * 0.002),
        linePaint,
      );
    case MascotMoodState.sparklingHappy:
      final halfW = w * (isFemale ? 0.052 : 0.048);
      final openPath = Path()
        ..moveTo(cx - halfW, cy - h * 0.008)
        ..quadraticBezierTo(cx, cy + h * 0.004, cx + halfW, cy - h * 0.008)
        ..quadraticBezierTo(cx + halfW * 0.72, cy + h * 0.052, cx, cy + h * 0.050)
        ..quadraticBezierTo(cx - halfW * 0.72, cy + h * 0.052, cx - halfW, cy - h * 0.008)
        ..close();
      canvas.drawPath(
        openPath,
        Paint()..color = const Color(0xFF9D3F4F),
      );
      canvas.save();
      canvas.clipPath(openPath);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, cy + h * 0.046), width: halfW * 1.45, height: h * 0.042),
        Paint()..color = const Color(0xFFF38DA1),
      );
      canvas.restore();
      canvas.drawPath(openPath, linePaint..strokeWidth = s * 0.009);
    case MascotMoodState.glowingLove:
      final halfW = w * 0.048;
      canvas.drawPath(
        Path()
          ..moveTo(cx - halfW, cy - h * 0.004)
          ..quadraticBezierTo(cx, cy + h * 0.036, cx + halfW, cy - h * 0.004),
        linePaint,
      );
      // Lesung pipi senyum lembut.
      final dimplePaint = Paint()..color = const Color(0xFFCB6F6C).withValues(alpha: 0.42);
      canvas.drawCircle(Offset(cx - halfW * 1.08, cy - h * 0.006), s * 0.0055, dimplePaint);
      canvas.drawCircle(Offset(cx + halfW * 1.08, cy - h * 0.006), s * 0.0055, dimplePaint);
    case MascotMoodState.cravingPouty:
      if (isFemale) {
        // Cemberut manja berbentuk w mungil.
        canvas.drawPath(
          Path()
            ..moveTo(cx - w * 0.036, cy + h * 0.008)
            ..quadraticBezierTo(cx - w * 0.018, cy - h * 0.006, cx, cy + h * 0.010)
            ..quadraticBezierTo(cx + w * 0.018, cy - h * 0.006, cx + w * 0.036, cy + h * 0.008),
          linePaint,
        );
      } else {
        // Senyum empatik lembut untuk pasangan laki-laki.
        canvas.drawPath(
          Path()
            ..moveTo(cx - w * 0.042, cy + h * 0.002)
            ..quadraticBezierTo(cx, cy + h * 0.020, cx + w * 0.042, cy - h * 0.002),
          linePaint,
        );
      }
  }
}
