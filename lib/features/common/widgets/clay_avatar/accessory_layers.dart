import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:siklus/domain/avatar_config.dart';

import 'clay_palette.dart';

/// Menggambar aksesori modular 2.5D di atas rambut/wajah/telinga untuk seluruh
/// 7 nilai [AvatarAccessory].
void drawAccessory(
  Canvas canvas,
  Size size,
  AvatarConfig config,
  ClayColorRamp hairRamp,
) {
  final w = size.width;
  final h = size.height;
  final s = math.min(w, h);

  switch (config.accessory) {
    case AvatarAccessory.none:
      return;
    case AvatarAccessory.roundGlasses:
      _drawRoundGlasses(canvas, w, h, s);
    case AvatarAccessory.squareGlasses:
      _drawSquareGlasses(canvas, w, h, s);
    case AvatarAccessory.hairRibbon:
      _drawHairRibbon(canvas, w, h, s, hairRamp);
    case AvatarAccessory.beanieHat:
      _drawBeanieHat(canvas, w, h, s, hairRamp);
    case AvatarAccessory.headband:
      _drawHeadband(canvas, w, h, s, hairRamp);
    case AvatarAccessory.tinyEarrings:
      _drawTinyEarrings(canvas, w, h, s);
  }
}

void _drawSoftStrokeShadow(
  Canvas canvas,
  void Function(Paint paint) draw, {
  required double strokeWidth,
  required Color color,
  required double alpha,
  StrokeCap strokeCap = StrokeCap.round,
}) {
  draw(
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * 1.45
      ..strokeCap = strokeCap
      ..color = color.withValues(alpha: alpha * 0.42),
  );
  draw(
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = strokeCap
      ..color = color.withValues(alpha: alpha * 0.72),
  );
}

void _drawSoftOvalShadow(
  Canvas canvas,
  Rect rect, {
  required Color color,
  required double alpha,
}) {
  final expanded = rect.inflate(math.min(rect.width, rect.height) * 0.16);
  canvas.drawOval(
    expanded,
    Paint()
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: alpha),
          color.withValues(alpha: alpha * 0.42),
          color.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.58, 1.0],
      ).createShader(expanded),
  );
}

void _drawRoundGlasses(Canvas canvas, double w, double h, double s) {
  final isThumb = s <= 60;
  final leftCenter = Offset(w * 0.405, h * 0.46);
  final rightCenter = Offset(w * 0.595, h * 0.46);
  final radius = s * 0.088;

  // Tangkai kacamata menuju telinga.
  final armPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = s * 0.011
    ..strokeCap = StrokeCap.round
    ..color = const Color(0xFF6B4C3B);
  canvas.drawLine(Offset(leftCenter.dx - radius, h * 0.448), Offset(w * 0.25, h * 0.432), armPaint);
  canvas.drawLine(Offset(rightCenter.dx + radius, h * 0.448), Offset(w * 0.75, h * 0.432), armPaint);

  // Bayangan lembut bingkai di atas pipi (bebas MaskFilter.blur agar aman di Impeller).
  if (!isThumb) {
    final leftShadowCenter = leftCenter.translate(0, s * 0.010);
    final rightShadowCenter = rightCenter.translate(0, s * 0.010);
    _drawSoftStrokeShadow(
      canvas,
      (paint) {
        canvas.drawCircle(leftShadowCenter, radius, paint);
        canvas.drawCircle(rightShadowCenter, radius, paint);
      },
      strokeWidth: s * 0.016,
      color: const Color(0xFF3E261E),
      alpha: 0.16,
    );
  }

  // Lensa tipis frosted dan kilau kaca diagonal.
  final lensTintPaint = Paint()
    ..color = const Color(0xFFEAF4FF).withValues(alpha: 0.14);
  for (final center in [leftCenter, rightCenter]) {
    final lensRect = Rect.fromCircle(center: center, radius: radius);
    if (isThumb) {
      canvas.drawCircle(center, radius, lensTintPaint);
    } else {
      canvas.save();
      canvas.clipPath(Path()..addOval(lensRect));
      canvas.drawCircle(center, radius, lensTintPaint);
      _drawLensSheen(canvas, lensRect);
      canvas.restore();
    }
  }

  // Jembatan hidung dan bingkai perunggu hangat 3D.
  final frameRect = Rect.fromLTRB(w * 0.30, h * 0.36, w * 0.70, h * 0.56);
  final frameShader = const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFC99B78), Color(0xFF7B533E), Color(0xFF4A3124)],
  ).createShader(frameRect);
  final framePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = s * 0.0135
    ..strokeCap = StrokeCap.round
    ..shader = frameShader;

  final leftInnerX = leftCenter.dx + radius;
  final rightInnerX = rightCenter.dx - radius;
  if (rightInnerX > leftInnerX) {
    final bridgePath = Path()
      ..moveTo(leftInnerX, h * 0.458)
      ..quadraticBezierTo(
        (leftInnerX + rightInnerX) * 0.5,
        h * 0.440,
        rightInnerX,
        h * 0.458,
      );
    canvas.drawPath(
      bridgePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.0135
        ..strokeCap = StrokeCap.butt
        ..shader = frameShader,
    );
  }
  canvas.drawCircle(leftCenter, radius, framePaint);
  canvas.drawCircle(rightCenter, radius, framePaint);
}

void _drawSquareGlasses(Canvas canvas, double w, double h, double s) {
  final isThumb = s <= 60;
  final leftRect = Rect.fromCenter(center: Offset(w * 0.405, h * 0.46), width: s * 0.172, height: s * 0.142);
  final rightRect = Rect.fromCenter(center: Offset(w * 0.595, h * 0.46), width: s * 0.172, height: s * 0.142);
  final corner = Radius.circular(s * 0.038);
  final leftRRect = RRect.fromRectAndRadius(leftRect, corner);
  final rightRRect = RRect.fromRectAndRadius(rightRect, corner);

  // Tangkai kacamata.
  final armPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = s * 0.012
    ..strokeCap = StrokeCap.round
    ..color = const Color(0xFF3E3B46);
  canvas.drawLine(Offset(leftRect.left, h * 0.440), Offset(w * 0.25, h * 0.428), armPaint);
  canvas.drawLine(Offset(rightRect.right, h * 0.440), Offset(w * 0.75, h * 0.428), armPaint);

  if (!isThumb) {
    final shiftedLeft = leftRRect.shift(Offset(0, s * 0.010));
    final shiftedRight = rightRRect.shift(Offset(0, s * 0.010));
    _drawSoftStrokeShadow(
      canvas,
      (paint) {
        canvas.drawRRect(shiftedLeft, paint);
        canvas.drawRRect(shiftedRight, paint);
      },
      strokeWidth: s * 0.018,
      color: const Color(0xFF282026),
      alpha: 0.16,
    );
  }

  final lensTintPaint = Paint()
    ..color = const Color(0xFFEEF6FF).withValues(alpha: 0.14);
  for (final rrect in [leftRRect, rightRRect]) {
    if (isThumb) {
      canvas.drawRRect(rrect, lensTintPaint);
    } else {
      canvas.save();
      canvas.clipRRect(rrect);
      canvas.drawRRect(rrect, lensTintPaint);
      _drawLensSheen(canvas, rrect.outerRect);
      canvas.restore();
    }
  }

  final framePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = s * 0.0145
    ..strokeCap = StrokeCap.round
    ..shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF7B7787), Color(0xFF423F4D), Color(0xFF26232D)],
    ).createShader(Rect.fromLTRB(w * 0.30, h * 0.38, w * 0.70, h * 0.54));

  canvas.drawLine(
    Offset(leftRect.right, h * 0.455),
    Offset(rightRect.left, h * 0.455),
    framePaint,
  );
  canvas.drawRRect(leftRRect, framePaint);
  canvas.drawRRect(rightRRect, framePaint);
}

void _drawLensSheen(Canvas canvas, Rect rect) {
  canvas.save();
  canvas.translate(rect.center.dx, rect.center.dy);
  canvas.rotate(-0.62);
  canvas.drawRect(
    Rect.fromCenter(center: Offset(-rect.width * 0.18, 0), width: rect.width * 0.16, height: rect.height * 1.8),
    Paint()..color = Colors.white.withValues(alpha: 0.30),
  );
  canvas.drawRect(
    Rect.fromCenter(center: Offset(rect.width * 0.06, 0), width: rect.width * 0.065, height: rect.height * 1.8),
    Paint()..color = Colors.white.withValues(alpha: 0.22),
  );
  canvas.restore();
}

void _drawHairRibbon(
  Canvas canvas,
  double w,
  double h,
  double s,
  ClayColorRamp hairRamp,
) {
  final isHairPinkish = hairRamp.base.r > 0.72 && hairRamp.base.g < 0.68;
  final ramp = isHairPinkish
      ? const ClayColorRamp(
          base: Color(0xFFF6E7CC),
          highlight: Color(0xFFFFF8E8),
          shadow: Color(0xFFCBB189),
          rim: Color(0xFFFFFBF2),
        )
      : const ClayColorRamp(
          base: Color(0xFFF087A8),
          highlight: Color(0xFFFFBBD0),
          shadow: Color(0xFFBA4E72),
          rim: Color(0xFFFFD6E3),
        );

  canvas.save();
  canvas.translate(w * 0.675, h * 0.235);
  canvas.rotate(0.42);

  // Bayangan lembut di atas rambut (RadialGradient tanpa MaskFilter.blur).
  if (s > 60) {
    _drawSoftOvalShadow(
      canvas,
      Rect.fromCenter(center: Offset(0, s * 0.015), width: w * 0.19, height: h * 0.115),
      color: const Color(0xFF2E1720),
      alpha: 0.24,
    );
  }

  // Ekor pita melambai lembut.
  for (final side in const [-1, 1]) {
    final tail = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(side * w * 0.032, h * 0.065, side * w * 0.056, h * 0.105)
      ..lineTo(side * w * 0.025, h * 0.095)
      ..quadraticBezierTo(side * w * 0.012, h * 0.055, 0, h * 0.012)
      ..close();
    canvas.drawPath(
      tail,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [ramp.highlight, ramp.base, ramp.shadow],
        ).createShader(tail.getBounds()),
    );
  }

  // Sepasang sayap pita gembung 3D.
  for (final side in const [-1, 1]) {
    final loop = Path()
      ..moveTo(0, 0)
      ..cubicTo(
        side * w * 0.048,
        -h * 0.072,
        side * w * 0.115,
        -h * 0.048,
        side * w * 0.105,
        h * 0.010,
      )
      ..cubicTo(
        side * w * 0.102,
        h * 0.058,
        side * w * 0.042,
        h * 0.056,
        0,
        h * 0.012,
      )
      ..close();
    canvas.drawPath(
      loop,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(-0.28 + side * 0.2, -0.35),
          radius: 1.0,
          colors: [ramp.highlight, ramp.base, ramp.shadow],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(loop.getBounds()),
    );
    // Garis lipatan kecil di pangkal sayap pita.
    canvas.drawLine(
      Offset(side * w * 0.014, 0),
      Offset(side * w * 0.046, -h * 0.008),
      Paint()
        ..strokeWidth = s * 0.006
        ..strokeCap = StrokeCap.round
        ..color = ramp.shadow.withValues(alpha: 0.45),
    );
  }

  // Simpul tengah bantal dengan sorotan mengilap.
  final knotRect = Rect.fromCenter(center: Offset.zero, width: w * 0.048, height: h * 0.042);
  canvas.drawRRect(
    RRect.fromRectAndRadius(knotRect, Radius.circular(s * 0.018)),
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.35),
        colors: [ramp.highlight, ramp.base, ramp.shadow],
      ).createShader(knotRect),
  );
  canvas.drawOval(
    Rect.fromCenter(center: Offset(-s * 0.007, -s * 0.008), width: s * 0.018, height: s * 0.010),
    Paint()..color = Colors.white.withValues(alpha: 0.55),
  );

  canvas.restore();
}

void _drawBeanieHat(
  Canvas canvas,
  double w,
  double h,
  double s,
  ClayColorRamp hairRamp,
) {
  final isHairDark = hairRamp.base.computeLuminance() < 0.24;
  final ramp = isHairDark
      ? const ClayColorRamp(
          base: Color(0xFFDDC8B8),
          highlight: Color(0xFFF6EBE1),
          shadow: Color(0xFFA98E7C),
          rim: Color(0xFFFFF5EC),
        )
      : const ClayColorRamp(
          base: Color(0xFF9C6978),
          highlight: Color(0xFFC998A7),
          shadow: Color(0xFF6B3E4C),
          rim: Color(0xFFDAB0BD),
        );

  // Kubah beanie rajut bulat lembut.
  final dome = Path()
    ..moveTo(w * 0.228, h * 0.302)
    ..cubicTo(w * 0.225, h * 0.165, w * 0.325, h * 0.088, w * 0.50, h * 0.088)
    ..cubicTo(w * 0.675, h * 0.088, w * 0.775, h * 0.165, w * 0.772, h * 0.302)
    ..close();

  canvas.drawPath(
    dome,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.28, -0.35),
        radius: 1.0,
        colors: [ramp.highlight, ramp.base, ramp.shadow],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(dome.getBounds()),
  );

  final isThumb = s <= 60;
  if (!isThumb) {
    canvas.save();
    canvas.clipPath(dome);
    final domeRibPaint = Paint()
      ..strokeWidth = s * 0.006
      ..color = ramp.shadow.withValues(alpha: 0.22);
    for (var i = 0; i < 10; i++) {
      final x = w * (0.27 + i * 0.051);
      canvas.drawLine(Offset(x, h * 0.105), Offset(x, h * 0.31), domeRibPaint);
    }
    canvas.restore();
  }

  // Bayangan kontak lipatan beanie ke rambut dan dahi (tanpa MaskFilter.blur).
  final cuffRect = RRect.fromRectAndRadius(
    Rect.fromLTRB(w * 0.205, h * 0.262, w * 0.795, h * 0.342),
    Radius.circular(s * 0.036),
  );
  if (!isThumb) {
    canvas.drawRRect(
      cuffRect.shift(Offset(0, s * 0.016)).inflate(s * 0.008),
      Paint()..color = const Color(0xFF281918).withValues(alpha: 0.10),
    );
    canvas.drawRRect(
      cuffRect.shift(Offset(0, s * 0.012)),
      Paint()..color = const Color(0xFF281918).withValues(alpha: 0.16),
    );
  }
  canvas.drawRRect(
    cuffRect,
    Paint()
      ..shader = LinearGradient(
        begin: const Alignment(-0.5, -0.9),
        end: const Alignment(0.6, 0.9),
        colors: [ramp.highlight, ramp.base, ramp.shadow],
        stops: const [0.0, 0.52, 1.0],
      ).createShader(cuffRect.outerRect),
  );

  // Garis rajut vertikal pada lipatan cuff.
  if (!isThumb) {
    canvas.save();
    canvas.clipRRect(cuffRect);
    final cuffRibPaint = Paint()
      ..strokeWidth = s * 0.0055
      ..color = ramp.shadow.withValues(alpha: 0.26);
    for (var i = 0; i < 15; i++) {
      final x = w * (0.235 + i * 0.038);
      canvas.drawLine(Offset(x, h * 0.260), Offset(x, h * 0.344), cuffRibPaint);
    }
    canvas.restore();
  }

  // Label kain mungil di sisi kanan cuff.
  final tagRect = RRect.fromRectAndRadius(
    Rect.fromCenter(center: Offset(w * 0.65, h * 0.305), width: w * 0.068, height: h * 0.032),
    Radius.circular(s * 0.008),
  );
  canvas.drawRRect(tagRect, Paint()..color = const Color(0xFFFFF8EE));
  canvas.drawRRect(
    tagRect,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.004
      ..color = ramp.shadow.withValues(alpha: 0.45),
  );
}

void _drawHeadband(
  Canvas canvas,
  double w,
  double h,
  double s,
  ClayColorRamp hairRamp,
) {
  final isHairPinkish = hairRamp.base.r > 0.72 && hairRamp.base.g < 0.68;
  final ramp = isHairPinkish
      ? const ClayColorRamp(
          base: Color(0xFFE7D3F5),
          highlight: Color(0xFFF7EFFE),
          shadow: Color(0xFFAE90C4),
          rim: Color(0xFFFCF7FF),
        )
      : const ClayColorRamp(
          base: Color(0xFFF2B5C7),
          highlight: Color(0xFFFFDAE6),
          shadow: Color(0xFFC27990),
          rim: Color(0xFFFFECF2),
        );

  final isThumb = s <= 60;
  final bandArc = Path()
    ..moveTo(w * 0.245, h * 0.415)
    ..cubicTo(w * 0.265, h * 0.16, w * 0.735, h * 0.16, w * 0.755, h * 0.415);

  // Bayangan lembut di atas rambut (2 lapis stroke halus tanpa MaskFilter.blur).
  if (!isThumb) {
    final shadowArc = bandArc.shift(Offset(0, s * 0.014));
    _drawSoftStrokeShadow(
      canvas,
      (paint) => canvas.drawPath(shadowArc, paint),
      strokeWidth: s * 0.056,
      color: const Color(0xFF2E1720),
      alpha: 0.20,
    );
  }

  // Tubuh bando empuk 3D.
  canvas.drawPath(
    bandArc,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.050
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        begin: const Alignment(-0.7, -0.8),
        end: const Alignment(0.7, 0.9),
        colors: [ramp.highlight, ramp.base, ramp.shadow],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromLTRB(w * 0.22, h * 0.15, w * 0.78, h * 0.42)),
  );

  // Lipatan simpul lembut di puncak bando.
  final twistCenter = Offset(w * 0.50, h * 0.214);
  if (!isThumb) {
    _drawSoftOvalShadow(
      canvas,
      Rect.fromCenter(center: twistCenter.translate(0, s * 0.006), width: w * 0.078, height: h * 0.048),
      color: ramp.shadow,
      alpha: 0.28,
    );
  }
  canvas.drawOval(
    Rect.fromCenter(center: twistCenter, width: w * 0.074, height: h * 0.044),
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.35),
        colors: [ramp.highlight, ramp.base, ramp.shadow],
      ).createShader(Rect.fromCenter(center: twistCenter, width: w * 0.074, height: h * 0.044)),
  );

  // Sorotan kilau melengkung di puncak kiri bando (bebas MaskFilter.blur).
  if (!isThumb) {
    final sheenArc = Path()
      ..moveTo(w * 0.34, h * 0.238)
      ..quadraticBezierTo(w * 0.46, h * 0.176, w * 0.58, h * 0.204);
    canvas.drawPath(
      sheenArc,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.014
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.24),
    );
    canvas.drawPath(
      sheenArc,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.008
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.46),
    );
  }
}

void _drawTinyEarrings(Canvas canvas, double w, double h, double s) {
  final isThumb = s <= 60;
  for (final cx in const [0.236, 0.764]) {
    final center = Offset(w * cx, h * 0.522);
    final pearlR = s * 0.021;

    // Bayangan tipis pada cuping telinga (RadialGradient tanpa MaskFilter.blur).
    if (!isThumb) {
      _drawSoftOvalShadow(
        canvas,
        Rect.fromCircle(center: center.translate(0, s * 0.006), radius: pearlR * 1.24),
        color: const Color(0xFF47251D),
        alpha: 0.26,
      );
    }
    // Dudukan emas hangat.
    canvas.drawCircle(
      center,
      pearlR * 1.16,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFE6A8), Color(0xFFD9A443), Color(0xFF9C6E21)],
        ).createShader(Rect.fromCircle(center: center, radius: pearlR * 1.16)),
    );
    // Mutiara krem berkilau.
    final pearlRect = Rect.fromCircle(center: center, radius: pearlR * 0.88);
    canvas.drawCircle(
      center,
      pearlR * 0.88,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.35),
          radius: 0.95,
          colors: [Color(0xFFFFFFFF), Color(0xFFFFF5EE), Color(0xFFDCC9BF)],
          stops: [0.0, 0.55, 1.0],
        ).createShader(pearlRect),
    );
    canvas.drawCircle(
      center.translate(-pearlR * 0.30, -pearlR * 0.30),
      pearlR * 0.28,
      Paint()..color = Colors.white.withValues(alpha: 0.92),
    );
  }
}
