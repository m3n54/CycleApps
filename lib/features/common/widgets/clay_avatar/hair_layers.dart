import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:siklus/domain/avatar_config.dart';

import 'clay_palette.dart';

/// Menggambar siluet rambut bagian belakang untuk seluruh 12 gaya rambut.
void drawBackHair(
  Canvas canvas,
  Size size,
  AvatarConfig config,
  ClayColorRamp ramp,
) {
  final w = size.width;
  final h = size.height;
  final s = math.min(w, h);

  switch (config.hairStyle) {
    case AvatarHairStyle.bobWave:
      _drawBobWaveBack(canvas, w, h, s, ramp);
    case AvatarHairStyle.longFlow:
      _drawLongFlowBack(canvas, w, h, s, ramp);
    case AvatarHairStyle.twinBraids:
      _drawTwinBraidsBack(canvas, w, h, s, ramp);
    case AvatarHairStyle.highPonytail:
      _drawHighPonytailBack(canvas, w, h, s, ramp);
    case AvatarHairStyle.softCurtain:
      _drawSoftCurtainBack(canvas, w, h, s, ramp);
    case AvatarHairStyle.cuteBun:
      _drawCuteBunBack(canvas, w, h, s, ramp);
    case AvatarHairStyle.softBangs:
      _drawSoftBangsBack(canvas, w, h, s, ramp);
    case AvatarHairStyle.fluffyCurly:
      _drawFluffyCurlyBack(canvas, w, h, s, ramp);
    case AvatarHairStyle.neatPart:
      _drawNeatPartBack(canvas, w, h, s, ramp);
    case AvatarHairStyle.layeredShort:
      _drawLayeredShortBack(canvas, w, h, s, ramp);
    case AvatarHairStyle.beanieHair:
      _drawBeanieHairBack(canvas, w, h, s, ramp);
    case AvatarHairStyle.wavyMedium:
      _drawWavyMediumBack(canvas, w, h, s, ramp);
  }
}

/// Menggambar poni, helaian samping, bayangan dahi, dan kilau rambut depan.
void drawFrontHair(
  Canvas canvas,
  Size size,
  AvatarConfig config,
  ClayColorRamp ramp,
) {
  final w = size.width;
  final h = size.height;
  final s = math.min(w, h);

  switch (config.hairStyle) {
    case AvatarHairStyle.bobWave:
      _drawBobWaveFront(canvas, w, h, s, ramp);
    case AvatarHairStyle.longFlow:
      _drawLongFlowFront(canvas, w, h, s, ramp);
    case AvatarHairStyle.twinBraids:
      _drawTwinBraidsFront(canvas, w, h, s, ramp);
    case AvatarHairStyle.highPonytail:
      _drawHighPonytailFront(canvas, w, h, s, ramp);
    case AvatarHairStyle.softCurtain:
      _drawSoftCurtainFront(canvas, w, h, s, ramp);
    case AvatarHairStyle.cuteBun:
      _drawCuteBunFront(canvas, w, h, s, ramp);
    case AvatarHairStyle.softBangs:
      _drawSoftBangsFront(canvas, w, h, s, ramp);
    case AvatarHairStyle.fluffyCurly:
      _drawFluffyCurlyFront(canvas, w, h, s, ramp);
    case AvatarHairStyle.neatPart:
      _drawNeatPartFront(canvas, w, h, s, ramp);
    case AvatarHairStyle.layeredShort:
      _drawLayeredShortFront(canvas, w, h, s, ramp);
    case AvatarHairStyle.beanieHair:
      _drawBeanieHairFront(canvas, w, h, s, ramp);
    case AvatarHairStyle.wavyMedium:
      _drawWavyMediumFront(canvas, w, h, s, ramp);
  }
}

Paint _clayHairPaint(
  Rect bounds,
  ClayColorRamp ramp, {
  Alignment center = const Alignment(-0.28, -0.35),
  double radius = 0.95,
}) {
  return Paint()
    ..shader = RadialGradient(
      center: center,
      radius: radius,
      colors: [ramp.highlight, ramp.base, ramp.shadow],
      stops: const [0.0, 0.52, 1.0],
    ).createShader(bounds);
}

Paint _linearHairPaint(
  Rect bounds,
  ClayColorRamp ramp, {
  Alignment begin = const Alignment(-0.35, -0.85),
  Alignment end = const Alignment(0.55, 0.95),
}) {
  return Paint()
    ..shader = LinearGradient(
      begin: begin,
      end: end,
      colors: [ramp.highlight, ramp.base, ramp.shadow],
      stops: const [0.0, 0.5, 1.0],
    ).createShader(bounds);
}

Path _headOvalPath(double w, double h) => Path()
  ..addOval(
    Rect.fromCenter(
      center: Offset(w * 0.50, h * 0.45),
      width: w * 0.48,
      height: h * 0.51,
    ),
  );

/// Menjatuhkan bayangan lembut dari poni ke permukaan dahi tanpa keluar kepala
/// (tanpa MaskFilter.blur agar bebas offscreen RenderTarget di Impeller).
void _drawForeheadShadow(Canvas canvas, Path bangsPath, double w, double h, double s) {
  if (s <= 60) return;
  canvas.save();
  canvas.clipPath(_headOvalPath(w, h));
  canvas.save();
  canvas.translate(s * 0.005, s * 0.024);
  canvas.drawPath(
    bangsPath,
    Paint()..color = const Color(0xFF4B2822).withValues(alpha: 0.07),
  );
  canvas.restore();
  canvas.translate(s * 0.003, s * 0.015);
  canvas.drawPath(
    bangsPath,
    Paint()..color = const Color(0xFF4B2822).withValues(alpha: 0.11),
  );
  canvas.restore();
}

void _drawHairRim(Canvas canvas, Path path, double s, ClayColorRamp ramp, {double alpha = 0.34}) {
  if (s <= 60) return;
  canvas.save();
  canvas.clipPath(path);
  canvas.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.015
      ..color = ramp.rim.withValues(alpha: alpha * 0.58),
  );
  canvas.restore();
}

/// Kilau lengkung "angel ring" khas soft-clay di bagian atas mahkota rambut.
void _drawSpecularCrownArc(
  Canvas canvas,
  double w,
  double h,
  double s,
  ClayColorRamp ramp, {
  double cx = 0.48,
  double cy = 0.255,
  double rx = 0.155,
  double ry = 0.028,
  double rotation = -0.10,
  double alpha = 0.46,
}) {
  canvas.save();
  canvas.translate(w * cx, h * cy);
  canvas.rotate(rotation);

  final softBand = Rect.fromCenter(
    center: Offset.zero,
    width: w * rx * 1.9,
    height: h * ry * 1.5,
  );
  final arcPath = Path()
    ..moveTo(-w * rx * 0.92, h * ry * 0.22)
    ..quadraticBezierTo(0, -h * ry * 1.15, w * rx * 0.88, h * ry * 0.18)
    ..quadraticBezierTo(0, -h * ry * 0.20, -w * rx * 0.92, h * ry * 0.22)
    ..close();

  canvas.drawPath(
    arcPath,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Colors.white.withValues(alpha: 0.0),
          Color.lerp(ramp.rim, Colors.white, 0.58)!.withValues(alpha: alpha * 0.85),
          Color.lerp(ramp.rim, Colors.white, 0.42)!.withValues(alpha: alpha * 0.70),
          Colors.white.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.30, 0.72, 1.0],
      ).createShader(softBand),
  );

  // Puncak kilau kecil di kiri atas agar tampak kenyal seperti tanah liat halus.
  if (s > 60) {
    final peakRect = Rect.fromCenter(
      center: Offset(-w * rx * 0.32, -h * ry * 0.22),
      width: w * rx * 0.52,
      height: h * ry * 0.58,
    );
    canvas.drawOval(
      peakRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: alpha * 0.52),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(peakRect),
    );
  }
  canvas.restore();
}

void _drawStrandGrooves(
  Canvas canvas,
  List<Path> grooves,
  double s,
  ClayColorRamp ramp, {
  double alpha = 0.24,
  double strokeFactor = 0.006,
}) {
  final paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = s * strokeFactor
    ..strokeCap = StrokeCap.round
    ..color = ramp.shadow.withValues(alpha: alpha);
  for (final path in grooves) {
    canvas.drawPath(path, paint);
  }
}

void _drawBackCrownBase(Canvas canvas, double w, double h, double s, ClayColorRamp ramp, {double widthScale = 1.0}) {
  final rx = 0.285 * widthScale;
  final rect = Rect.fromCenter(
    center: Offset(w * 0.50, h * 0.415),
    width: w * rx * 2,
    height: h * 0.535,
  );
  final crown = Path()..addOval(rect);
  canvas.drawPath(crown, _clayHairPaint(rect, ramp, radius: 1.05));
  _drawHairRim(canvas, crown, s, ramp, alpha: 0.24);
}

void _drawHairTieBand(Canvas canvas, Offset center, double rx, double ry, double angle, double s) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.rotate(angle);
  final rect = Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2);
  if (s > 60) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.shift(Offset(0, s * 0.005)).inflate(s * 0.004), Radius.circular(ry)),
      Paint()..color = const Color(0xFF3E1C28).withValues(alpha: 0.16),
    );
  }
  final rrect = RRect.fromRectAndRadius(rect, Radius.circular(ry));
  canvas.drawRRect(
    rrect,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFC8D7), Color(0xFFEC7C9C), Color(0xFFBE4D6E)],
      ).createShader(rect),
  );
  canvas.drawOval(
    Rect.fromCenter(center: Offset(-rx * 0.30, -ry * 0.32), width: rx * 0.65, height: ry * 0.42),
    Paint()..color = Colors.white.withValues(alpha: 0.52),
  );
  canvas.restore();
}

// =============================================================================
// FEMALE BACK HAIR
// =============================================================================

void _drawBobWaveBack(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  final path = Path()
    ..moveTo(w * 0.20, h * 0.44)
    ..cubicTo(w * 0.17, h * 0.22, w * 0.34, h * 0.135, w * 0.50, h * 0.135)
    ..cubicTo(w * 0.66, h * 0.135, w * 0.83, h * 0.22, w * 0.80, h * 0.44)
    ..cubicTo(w * 0.83, h * 0.59, w * 0.82, h * 0.72, w * 0.73, h * 0.76)
    ..quadraticBezierTo(w * 0.62, h * 0.81, w * 0.50, h * 0.79)
    ..quadraticBezierTo(w * 0.38, h * 0.81, w * 0.27, h * 0.76)
    ..cubicTo(w * 0.18, h * 0.72, w * 0.17, h * 0.59, w * 0.20, h * 0.44)
    ..close();
  final bounds = path.getBounds();
  canvas.drawPath(path, _clayHairPaint(bounds, ramp, radius: 1.0));
  _drawHairRim(canvas, path, s, ramp, alpha: 0.28);

  // Bayangan dalam lembut di belakang leher (RadialGradient tanpa MaskFilter.blur).
  if (s > 60) {
    final neckShadowRect = Rect.fromCenter(
      center: Offset(w * 0.50, h * 0.715),
      width: w * 0.44,
      height: h * 0.18,
    );
    canvas.drawOval(
      neckShadowRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            ramp.shadow.withValues(alpha: 0.38),
            ramp.shadow.withValues(alpha: 0.0),
          ],
        ).createShader(neckShadowRect),
    );
  }
}

void _drawLongFlowBack(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  final path = Path()
    ..moveTo(w * 0.20, h * 0.42)
    ..cubicTo(w * 0.18, h * 0.21, w * 0.33, h * 0.13, w * 0.50, h * 0.13)
    ..cubicTo(w * 0.67, h * 0.13, w * 0.82, h * 0.21, w * 0.80, h * 0.42)
    ..cubicTo(w * 0.85, h * 0.58, w * 0.89, h * 0.72, w * 0.86, h * 0.86)
    ..cubicTo(w * 0.84, h * 0.96, w * 0.90, h * 1.02, w * 0.84, h * 1.06)
    ..lineTo(w * 0.16, h * 1.06)
    ..cubicTo(w * 0.10, h * 1.02, w * 0.16, h * 0.96, w * 0.14, h * 0.86)
    ..cubicTo(w * 0.11, h * 0.72, w * 0.15, h * 0.58, w * 0.20, h * 0.42)
    ..close();
  final bounds = path.getBounds();
  canvas.drawPath(path, _linearHairPaint(bounds, ramp));
  _drawHairRim(canvas, path, s, ramp, alpha: 0.30);

  _drawStrandGrooves(
    canvas,
    [
      Path()
        ..moveTo(w * 0.24, h * 0.56)
        ..cubicTo(w * 0.19, h * 0.72, w * 0.24, h * 0.88, w * 0.20, h * 1.03),
      Path()
        ..moveTo(w * 0.76, h * 0.56)
        ..cubicTo(w * 0.81, h * 0.72, w * 0.76, h * 0.88, w * 0.80, h * 1.03),
    ],
    s,
    ramp,
    alpha: 0.28,
    strokeFactor: 0.008,
  );
}

void _drawTwinBraidsBack(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  _drawBackCrownBase(canvas, w, h, s, ramp, widthScale: 1.02);
}

void _drawBraid(
  Canvas canvas,
  double w,
  double h,
  double s,
  ClayColorRamp ramp, {
  required int side,
}) {
  // Bayangan tipis kepangan di atas bahu.
  final spineX = side < 0 ? 0.245 : 0.755;
  final startY = 0.56;
  const segments = 5;
  const stepY = 0.068;

  for (var i = 0; i < segments; i++) {
    final t = i / (segments - 1);
    final cx = w * (spineX - side * t * 0.018);
    final cy = h * (startY + i * stepY);
    final tilt = (i.isEven ? 0.36 : -0.36) * side;
    final segW = w * (0.098 - t * 0.016);
    final segH = h * (0.074 - t * 0.006);

    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(tilt);

    // Bayangan celah di bawah tiap ruas kepang (RadialGradient tanpa MaskFilter.blur).
    if (s > 60) {
      final segShadowRect = Rect.fromCenter(
        center: Offset(0, s * 0.009),
        width: segW * 1.18,
        height: segH * 1.18,
      );
      canvas.drawOval(
        segShadowRect,
        Paint()
          ..shader = RadialGradient(
            colors: [
              ramp.shadow.withValues(alpha: 0.34),
              ramp.shadow.withValues(alpha: 0.0),
            ],
          ).createShader(segShadowRect),
      );
    }

    final rect = Rect.fromCenter(center: Offset.zero, width: segW, height: segH);
    canvas.drawOval(rect, _clayHairPaint(rect, ramp, radius: 0.85));

    // Sorotan mungil di tiap bantal kepang agar terlihat 3D kenyal.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(-segW * 0.18, -segH * 0.20),
        width: segW * 0.42,
        height: segH * 0.26,
      ),
      Paint()..color = ramp.rim.withValues(alpha: 0.36),
    );
    canvas.restore();
  }

  // Ikat rambut pastel dan ujung rumbai imut.
  final tieX = w * (spineX - side * 0.020);
  final tieY = h * (startY + segments * stepY - 0.016);
  final tailPath = Path()
    ..moveTo(tieX - w * 0.022, tieY)
    ..quadraticBezierTo(tieX - w * 0.048, tieY + h * 0.068, tieX, tieY + h * 0.096)
    ..quadraticBezierTo(tieX + w * 0.048, tieY + h * 0.068, tieX + w * 0.022, tieY)
    ..close();
  canvas.drawPath(tailPath, _clayHairPaint(tailPath.getBounds(), ramp, radius: 0.9));
  _drawHairTieBand(canvas, Offset(tieX, tieY), w * 0.036, h * 0.016, side * -0.06, s);
}

void _drawHighPonytailBack(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  // Ekor kuncir melambai ke kanan belakang mahkota.
  final tailPath = Path()
    ..moveTo(w * 0.60, h * 0.19)
    ..cubicTo(w * 0.78, h * 0.12, w * 0.91, h * 0.26, w * 0.87, h * 0.48)
    ..cubicTo(w * 0.84, h * 0.62, w * 0.89, h * 0.72, w * 0.80, h * 0.77)
    ..cubicTo(w * 0.72, h * 0.68, w * 0.74, h * 0.50, w * 0.70, h * 0.36)
    ..cubicTo(w * 0.66, h * 0.28, w * 0.61, h * 0.25, w * 0.56, h * 0.23)
    ..close();
  canvas.drawPath(tailPath, _clayHairPaint(tailPath.getBounds(), ramp, radius: 0.95));
  _drawHairRim(canvas, tailPath, s, ramp, alpha: 0.38);

  // Kilau kecil pada lengkung ekor kuncir (RadialGradient tanpa MaskFilter.blur).
  if (s > 60) {
    canvas.save();
    canvas.translate(w * 0.77, h * 0.28);
    canvas.rotate(0.55);
    final sheenRect = Rect.fromCenter(center: Offset.zero, width: w * 0.14, height: h * 0.038);
    final sheenColor = Color.lerp(ramp.rim, Colors.white, 0.48)!;
    canvas.drawOval(
      sheenRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            sheenColor.withValues(alpha: 0.40),
            sheenColor.withValues(alpha: 0.0),
          ],
        ).createShader(sheenRect),
    );
    canvas.restore();
  }

  _drawBackCrownBase(canvas, w, h, s, ramp, widthScale: 0.96);
}

void _drawSoftCurtainBack(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  final path = Path()
    ..moveTo(w * 0.20, h * 0.42)
    ..cubicTo(w * 0.17, h * 0.21, w * 0.33, h * 0.135, w * 0.50, h * 0.135)
    ..cubicTo(w * 0.67, h * 0.135, w * 0.83, h * 0.21, w * 0.80, h * 0.42)
    ..cubicTo(w * 0.84, h * 0.58, w * 0.88, h * 0.74, w * 0.83, h * 0.84)
    ..quadraticBezierTo(w * 0.74, h * 0.88, w * 0.65, h * 0.83)
    ..quadraticBezierTo(w * 0.50, h * 0.86, w * 0.35, h * 0.83)
    ..quadraticBezierTo(w * 0.26, h * 0.88, w * 0.17, h * 0.84)
    ..cubicTo(w * 0.12, h * 0.74, w * 0.16, h * 0.58, w * 0.20, h * 0.42)
    ..close();
  canvas.drawPath(path, _clayHairPaint(path.getBounds(), ramp, radius: 1.0));
  _drawHairRim(canvas, path, s, ramp, alpha: 0.30);
}

void _drawCuteBunBack(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  // Cepol tinggi kenyal di puncak kepala + pita ikat mungil.
  final bunRect = Rect.fromCenter(
    center: Offset(w * 0.50, h * 0.125),
    width: w * 0.26,
    height: h * 0.20,
  );
  if (s > 60) {
    final bunShadowRect = bunRect.shift(Offset(0, s * 0.015)).inflate(s * 0.014);
    canvas.drawOval(
      bunShadowRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            ramp.shadow.withValues(alpha: 0.30),
            ramp.shadow.withValues(alpha: 0.0),
          ],
        ).createShader(bunShadowRect),
    );
  }
  final bunPath = Path()..addOval(bunRect);
  canvas.drawPath(bunPath, _clayHairPaint(bunRect, ramp, radius: 0.85));
  _drawHairRim(canvas, bunPath, s, ramp, alpha: 0.34);

  // Sorotan bulat lembut di cepol (RadialGradient tanpa MaskFilter.blur).
  if (s > 60) {
    final bunHlRect = Rect.fromCenter(
      center: Offset(w * 0.455, h * 0.088),
      width: w * 0.115,
      height: h * 0.056,
    );
    final hlColor = Color.lerp(ramp.rim, Colors.white, 0.50)!;
    canvas.drawOval(
      bunHlRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            hlColor.withValues(alpha: 0.44),
            hlColor.withValues(alpha: 0.0),
          ],
        ).createShader(bunHlRect),
    );
  }

  _drawBackCrownBase(canvas, w, h, s, ramp, widthScale: 0.95);
}

// =============================================================================
// MALE BACK HAIR
// =============================================================================

void _drawSoftBangsBack(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  _drawBackCrownBase(canvas, w, h, s, ramp, widthScale: 0.94);
}

void _drawFluffyCurlyBack(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  final path = Path();
  const puffs = <List<double>>[
    [0.50, 0.175, 0.115],
    [0.37, 0.20, 0.105],
    [0.63, 0.20, 0.105],
    [0.275, 0.295, 0.10],
    [0.725, 0.295, 0.10],
    [0.24, 0.415, 0.085],
    [0.76, 0.415, 0.085],
    [0.275, 0.515, 0.068],
    [0.725, 0.515, 0.068],
  ];
  for (final puff in puffs) {
    path.addOval(
      Rect.fromCircle(center: Offset(w * puff[0], h * puff[1]), radius: s * puff[2]),
    );
  }
  path.addOval(
    Rect.fromCenter(center: Offset(w * 0.50, h * 0.40), width: w * 0.50, height: h * 0.44),
  );
  canvas.drawPath(path, _clayHairPaint(path.getBounds(), ramp, radius: 1.0));
  _drawHairRim(canvas, path, s, ramp, alpha: 0.30);
}

void _drawNeatPartBack(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  final rect = Rect.fromCenter(
    center: Offset(w * 0.50, h * 0.375),
    width: w * 0.555,
    height: h * 0.50,
  );
  final path = Path()..addOval(rect);
  canvas.drawPath(path, _clayHairPaint(rect, ramp, radius: 0.95));
  _drawHairRim(canvas, path, s, ramp, alpha: 0.30);
}

void _drawLayeredShortBack(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  final path = Path()
    ..moveTo(w * 0.225, h * 0.43)
    ..cubicTo(w * 0.205, h * 0.215, w * 0.355, h * 0.14, w * 0.50, h * 0.14)
    ..cubicTo(w * 0.645, h * 0.14, w * 0.795, h * 0.215, w * 0.775, h * 0.43)
    ..quadraticBezierTo(w * 0.795, h * 0.49, w * 0.745, h * 0.535)
    ..quadraticBezierTo(w * 0.74, h * 0.58, w * 0.695, h * 0.595)
    ..lineTo(w * 0.305, h * 0.595)
    ..quadraticBezierTo(w * 0.26, h * 0.58, w * 0.255, h * 0.535)
    ..quadraticBezierTo(w * 0.205, h * 0.49, w * 0.225, h * 0.43)
    ..close();
  canvas.drawPath(path, _clayHairPaint(path.getBounds(), ramp, radius: 1.0));
  _drawHairRim(canvas, path, s, ramp, alpha: 0.26);
}

void _drawBeanieHairBack(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  final path = Path()
    ..moveTo(w * 0.235, h * 0.44)
    ..cubicTo(w * 0.225, h * 0.26, w * 0.355, h * 0.185, w * 0.50, h * 0.185)
    ..cubicTo(w * 0.645, h * 0.185, w * 0.775, h * 0.26, w * 0.765, h * 0.44)
    ..quadraticBezierTo(w * 0.78, h * 0.54, w * 0.71, h * 0.595)
    ..lineTo(w * 0.29, h * 0.595)
    ..quadraticBezierTo(w * 0.22, h * 0.54, w * 0.235, h * 0.44)
    ..close();
  canvas.drawPath(path, _clayHairPaint(path.getBounds(), ramp, radius: 1.0));
}

void _drawWavyMediumBack(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  final path = Path()
    ..moveTo(w * 0.21, h * 0.42)
    ..cubicTo(w * 0.18, h * 0.21, w * 0.34, h * 0.14, w * 0.50, h * 0.14)
    ..cubicTo(w * 0.66, h * 0.14, w * 0.82, h * 0.21, w * 0.79, h * 0.42)
    ..cubicTo(w * 0.84, h * 0.52, w * 0.83, h * 0.61, w * 0.74, h * 0.65)
    ..quadraticBezierTo(w * 0.62, h * 0.68, w * 0.50, h * 0.66)
    ..quadraticBezierTo(w * 0.38, h * 0.68, w * 0.26, h * 0.65)
    ..cubicTo(w * 0.17, h * 0.61, w * 0.16, h * 0.52, w * 0.21, h * 0.42)
    ..close();
  canvas.drawPath(path, _clayHairPaint(path.getBounds(), ramp, radius: 1.0));
  _drawHairRim(canvas, path, s, ramp, alpha: 0.28);
}

// =============================================================================
// FEMALE FRONT HAIR
// =============================================================================

void _drawBobWaveFront(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  final path = Path()
    ..moveTo(w * 0.22, h * 0.46)
    ..cubicTo(w * 0.20, h * 0.24, w * 0.35, h * 0.145, w * 0.50, h * 0.145)
    ..cubicTo(w * 0.66, h * 0.145, w * 0.80, h * 0.24, w * 0.78, h * 0.46)
    ..quadraticBezierTo(w * 0.74, h * 0.60, w * 0.685, h * 0.635)
    ..cubicTo(w * 0.715, h * 0.51, w * 0.725, h * 0.39, w * 0.68, h * 0.335)
    ..quadraticBezierTo(w * 0.61, h * 0.388, w * 0.535, h * 0.338)
    ..lineTo(w * 0.515, h * 0.312)
    ..quadraticBezierTo(w * 0.455, h * 0.402, w * 0.35, h * 0.358)
    ..cubicTo(w * 0.285, h * 0.41, w * 0.285, h * 0.52, w * 0.315, h * 0.635)
    ..quadraticBezierTo(w * 0.26, h * 0.60, w * 0.22, h * 0.46)
    ..close();

  _drawForeheadShadow(canvas, path, w, h, s);
  canvas.drawPath(path, _clayHairPaint(path.getBounds(), ramp, radius: 0.95));
  _drawHairRim(canvas, path, s, ramp);
  _drawSpecularCrownArc(canvas, w, h, s, ramp);
  _drawStrandGrooves(canvas, [
    Path()
      ..moveTo(w * 0.525, h * 0.195)
      ..quadraticBezierTo(w * 0.445, h * 0.265, w * 0.43, h * 0.35),
    Path()
      ..moveTo(w * 0.555, h * 0.20)
      ..quadraticBezierTo(w * 0.62, h * 0.265, w * 0.66, h * 0.335),
  ], s, ramp, alpha: 0.28);
}

void _drawLongFlowFront(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  final path = Path()
    ..moveTo(w * 0.22, h * 0.44)
    ..cubicTo(w * 0.20, h * 0.23, w * 0.34, h * 0.14, w * 0.50, h * 0.14)
    ..cubicTo(w * 0.66, h * 0.14, w * 0.80, h * 0.23, w * 0.78, h * 0.44)
    ..cubicTo(w * 0.77, h * 0.56, w * 0.74, h * 0.65, w * 0.71, h * 0.70)
    ..cubicTo(w * 0.725, h * 0.55, w * 0.725, h * 0.40, w * 0.685, h * 0.33)
    ..quadraticBezierTo(w * 0.635, h * 0.39, w * 0.585, h * 0.345)
    ..quadraticBezierTo(w * 0.53, h * 0.39, w * 0.485, h * 0.335)
    ..quadraticBezierTo(w * 0.425, h * 0.39, w * 0.375, h * 0.345)
    ..quadraticBezierTo(w * 0.325, h * 0.385, w * 0.31, h * 0.33)
    ..cubicTo(w * 0.275, h * 0.40, w * 0.275, h * 0.55, w * 0.29, h * 0.70)
    ..cubicTo(w * 0.26, h * 0.65, w * 0.23, h * 0.56, w * 0.22, h * 0.44)
    ..close();

  _drawForeheadShadow(canvas, path, w, h, s);
  canvas.drawPath(path, _clayHairPaint(path.getBounds(), ramp, radius: 0.92));
  _drawHairRim(canvas, path, s, ramp);
  _drawSpecularCrownArc(canvas, w, h, s, ramp, cy: 0.248);
  _drawStrandGrooves(canvas, [
    Path()
      ..moveTo(w * 0.485, h * 0.19)
      ..quadraticBezierTo(w * 0.43, h * 0.27, w * 0.40, h * 0.345),
    Path()
      ..moveTo(w * 0.515, h * 0.19)
      ..quadraticBezierTo(w * 0.57, h * 0.27, w * 0.59, h * 0.34),
  ], s, ramp);
}

void _drawTwinBraidsFront(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  // Kepangan digambar di depan bahu agar seluruh ruas, ikat rambut, dan ujungnya
  // terlihat jelas sementara pangkalnya terselip rapi di balik helaian samping.
  _drawBraid(canvas, w, h, s, ramp, side: -1);
  _drawBraid(canvas, w, h, s, ramp, side: 1);

  final path = Path()
    ..moveTo(w * 0.22, h * 0.46)
    ..cubicTo(w * 0.21, h * 0.235, w * 0.35, h * 0.145, w * 0.50, h * 0.145)
    ..cubicTo(w * 0.65, h * 0.145, w * 0.79, h * 0.235, w * 0.78, h * 0.46)
    ..quadraticBezierTo(w * 0.75, h * 0.56, w * 0.715, h * 0.59)
    ..cubicTo(w * 0.725, h * 0.47, w * 0.715, h * 0.39, w * 0.68, h * 0.345)
    ..quadraticBezierTo(w * 0.62, h * 0.38, w * 0.565, h * 0.35)
    ..lineTo(w * 0.545, h * 0.325)
    ..quadraticBezierTo(w * 0.50, h * 0.38, w * 0.455, h * 0.325)
    ..lineTo(w * 0.435, h * 0.35)
    ..quadraticBezierTo(w * 0.38, h * 0.38, w * 0.32, h * 0.345)
    ..cubicTo(w * 0.285, h * 0.39, w * 0.275, h * 0.47, w * 0.285, h * 0.59)
    ..quadraticBezierTo(w * 0.25, h * 0.56, w * 0.22, h * 0.46)
    ..close();

  _drawForeheadShadow(canvas, path, w, h, s);
  canvas.drawPath(path, _clayHairPaint(path.getBounds(), ramp, radius: 0.92));
  _drawHairRim(canvas, path, s, ramp);
  _drawSpecularCrownArc(canvas, w, h, s, ramp, cy: 0.255, rx: 0.16);
}

void _drawHighPonytailFront(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  final path = Path()
    ..moveTo(w * 0.23, h * 0.42)
    ..cubicTo(w * 0.22, h * 0.23, w * 0.36, h * 0.145, w * 0.50, h * 0.145)
    ..cubicTo(w * 0.65, h * 0.145, w * 0.78, h * 0.23, w * 0.77, h * 0.42)
    ..quadraticBezierTo(w * 0.75, h * 0.51, w * 0.72, h * 0.545)
    ..cubicTo(w * 0.715, h * 0.43, w * 0.70, h * 0.35, w * 0.65, h * 0.315)
    ..quadraticBezierTo(w * 0.56, h * 0.365, w * 0.47, h * 0.30)
    ..quadraticBezierTo(w * 0.41, h * 0.37, w * 0.32, h * 0.345)
    ..cubicTo(w * 0.285, h * 0.39, w * 0.28, h * 0.47, w * 0.28, h * 0.545)
    ..quadraticBezierTo(w * 0.25, h * 0.51, w * 0.23, h * 0.42)
    ..close();

  _drawForeheadShadow(canvas, path, w, h, s);
  canvas.drawPath(path, _clayHairPaint(path.getBounds(), ramp, radius: 0.9));
  _drawHairRim(canvas, path, s, ramp);
  _drawSpecularCrownArc(canvas, w, h, s, ramp, cy: 0.235, rotation: -0.14);
  _drawHairTieBand(canvas, Offset(w * 0.675, h * 0.195), w * 0.048, h * 0.022, 0.52, s);
}

void _drawSoftCurtainFront(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  final path = Path()
    ..moveTo(w * 0.22, h * 0.45)
    ..cubicTo(w * 0.20, h * 0.23, w * 0.34, h * 0.145, w * 0.50, h * 0.145)
    ..cubicTo(w * 0.66, h * 0.145, w * 0.80, h * 0.23, w * 0.78, h * 0.45)
    ..cubicTo(w * 0.77, h * 0.56, w * 0.75, h * 0.63, w * 0.71, h * 0.65)
    ..cubicTo(w * 0.715, h * 0.50, w * 0.68, h * 0.36, w * 0.515, h * 0.285)
    ..lineTo(w * 0.50, h * 0.255)
    ..lineTo(w * 0.485, h * 0.285)
    ..cubicTo(w * 0.32, h * 0.36, w * 0.285, h * 0.50, w * 0.29, h * 0.65)
    ..cubicTo(w * 0.25, h * 0.63, w * 0.23, h * 0.56, w * 0.22, h * 0.45)
    ..close();

  _drawForeheadShadow(canvas, path, w, h, s);
  canvas.drawPath(path, _clayHairPaint(path.getBounds(), ramp, radius: 0.94));
  _drawHairRim(canvas, path, s, ramp);
  _drawSpecularCrownArc(canvas, w, h, s, ramp, cx: 0.38, cy: 0.245, rx: 0.085, rotation: -0.35, alpha: 0.44);
  _drawSpecularCrownArc(canvas, w, h, s, ramp, cx: 0.62, cy: 0.245, rx: 0.085, rotation: 0.35, alpha: 0.38);
  _drawStrandGrooves(canvas, [
    Path()
      ..moveTo(w * 0.49, h * 0.205)
      ..quadraticBezierTo(w * 0.39, h * 0.275, w * 0.32, h * 0.39),
    Path()
      ..moveTo(w * 0.51, h * 0.205)
      ..quadraticBezierTo(w * 0.61, h * 0.275, w * 0.68, h * 0.39),
  ], s, ramp, alpha: 0.26);
}

void _drawCuteBunFront(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  final path = Path()
    ..moveTo(w * 0.235, h * 0.42)
    ..cubicTo(w * 0.225, h * 0.24, w * 0.35, h * 0.16, w * 0.50, h * 0.16)
    ..cubicTo(w * 0.65, h * 0.16, w * 0.775, h * 0.24, w * 0.765, h * 0.42)
    ..quadraticBezierTo(w * 0.75, h * 0.52, w * 0.72, h * 0.545)
    ..cubicTo(w * 0.715, h * 0.43, w * 0.70, h * 0.36, w * 0.655, h * 0.325)
    ..quadraticBezierTo(w * 0.60, h * 0.375, w * 0.535, h * 0.345)
    ..quadraticBezierTo(w * 0.50, h * 0.315, w * 0.465, h * 0.345)
    ..quadraticBezierTo(w * 0.40, h * 0.375, w * 0.345, h * 0.325)
    ..cubicTo(w * 0.30, h * 0.36, w * 0.285, h * 0.43, w * 0.28, h * 0.545)
    ..quadraticBezierTo(w * 0.25, h * 0.52, w * 0.235, h * 0.42)
    ..close();

  _drawForeheadShadow(canvas, path, w, h, s);
  canvas.drawPath(path, _clayHairPaint(path.getBounds(), ramp, radius: 0.90));
  _drawHairRim(canvas, path, s, ramp);
  _drawSpecularCrownArc(canvas, w, h, s, ramp, cy: 0.245, rx: 0.145);
  _drawHairTieBand(canvas, Offset(w * 0.50, h * 0.175), w * 0.082, h * 0.019, 0.0, s);
}

// =============================================================================
// MALE FRONT HAIR
// =============================================================================

void _drawSoftBangsFront(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  final path = Path()
    ..moveTo(w * 0.24, h * 0.44)
    ..cubicTo(w * 0.22, h * 0.24, w * 0.35, h * 0.15, w * 0.50, h * 0.15)
    ..cubicTo(w * 0.65, h * 0.15, w * 0.78, h * 0.24, w * 0.76, h * 0.44)
    ..lineTo(w * 0.73, h * 0.44)
    ..quadraticBezierTo(w * 0.70, h * 0.35, w * 0.655, h * 0.325)
    ..quadraticBezierTo(w * 0.62, h * 0.39, w * 0.56, h * 0.35)
    ..quadraticBezierTo(w * 0.515, h * 0.405, w * 0.46, h * 0.34)
    ..quadraticBezierTo(w * 0.405, h * 0.395, w * 0.355, h * 0.345)
    ..quadraticBezierTo(w * 0.30, h * 0.365, w * 0.27, h * 0.44)
    ..close();

  _drawForeheadShadow(canvas, path, w, h, s);
  canvas.drawPath(path, _clayHairPaint(path.getBounds(), ramp, radius: 0.92));
  _drawHairRim(canvas, path, s, ramp);
  _drawSpecularCrownArc(canvas, w, h, s, ramp, cy: 0.25, rx: 0.15);
}

void _drawFluffyCurlyFront(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  final path = Path();
  const curls = <List<double>>[
    [0.50, 0.20, 0.095],
    [0.37, 0.23, 0.090],
    [0.63, 0.23, 0.090],
    [0.295, 0.315, 0.078],
    [0.705, 0.315, 0.078],
    [0.43, 0.30, 0.068],
    [0.565, 0.305, 0.066],
    [0.335, 0.355, 0.048],
    [0.665, 0.355, 0.048],
  ];
  for (final c in curls) {
    path.addOval(
      Rect.fromCircle(center: Offset(w * c[0], h * c[1]), radius: s * c[2]),
    );
  }
  _drawForeheadShadow(canvas, path, w, h, s);
  canvas.drawPath(path, _clayHairPaint(path.getBounds(), ramp, radius: 0.95));
  _drawHairRim(canvas, path, s, ramp, alpha: 0.30);

  // Sorotan ikal lembut di tiap gumpalan atas (RadialGradient tanpa MaskFilter.blur).
  if (s > 60) {
    final curlHlColor = Color.lerp(ramp.rim, Colors.white, 0.42)!;
    for (final spot in const [
      [0.46, 0.165, 0.056],
      [0.34, 0.20, 0.044],
      [0.59, 0.20, 0.042],
    ]) {
      final center = Offset(w * spot[0], h * spot[1]);
      final r = s * spot[2];
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              curlHlColor.withValues(alpha: 0.26),
              curlHlColor.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: r)),
      );
    }
  }
}

void _drawNeatPartFront(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  final path = Path()
    ..moveTo(w * 0.24, h * 0.445)
    ..cubicTo(w * 0.215, h * 0.225, w * 0.335, h * 0.135, w * 0.49, h * 0.135)
    ..cubicTo(w * 0.68, h * 0.13, w * 0.785, h * 0.225, w * 0.76, h * 0.445)
    ..lineTo(w * 0.728, h * 0.445)
    ..cubicTo(w * 0.72, h * 0.345, w * 0.655, h * 0.305, w * 0.405, h * 0.272)
    ..quadraticBezierTo(w * 0.34, h * 0.345, w * 0.292, h * 0.348)
    ..quadraticBezierTo(w * 0.278, h * 0.39, w * 0.272, h * 0.445)
    ..close();

  _drawForeheadShadow(canvas, path, w, h, s);
  canvas.drawPath(path, _clayHairPaint(path.getBounds(), ramp, radius: 0.90));
  _drawHairRim(canvas, path, s, ramp, alpha: 0.38);
  _drawSpecularCrownArc(canvas, w, h, s, ramp, cx: 0.555, cy: 0.215, rx: 0.145, rotation: 0.10, alpha: 0.50);
  _drawStrandGrooves(canvas, [
    Path()
      ..moveTo(w * 0.38, h * 0.165)
      ..quadraticBezierTo(w * 0.378, h * 0.225, w * 0.402, h * 0.272),
    Path()
      ..moveTo(w * 0.44, h * 0.165)
      ..quadraticBezierTo(w * 0.57, h * 0.205, w * 0.685, h * 0.305),
  ], s, ramp, alpha: 0.30);
}

void _drawLayeredShortFront(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  final path = Path()
    ..moveTo(w * 0.24, h * 0.435)
    ..cubicTo(w * 0.22, h * 0.245, w * 0.335, h * 0.155, w * 0.47, h * 0.145)
    ..quadraticBezierTo(w * 0.505, h * 0.118, w * 0.545, h * 0.145)
    ..quadraticBezierTo(w * 0.645, h * 0.155, w * 0.725, h * 0.225)
    ..quadraticBezierTo(w * 0.785, h * 0.305, w * 0.76, h * 0.435)
    ..lineTo(w * 0.73, h * 0.435)
    ..quadraticBezierTo(w * 0.70, h * 0.335, w * 0.642, h * 0.315)
    ..quadraticBezierTo(w * 0.618, h * 0.355, w * 0.598, h * 0.372)
    ..quadraticBezierTo(w * 0.555, h * 0.322, w * 0.515, h * 0.318)
    ..quadraticBezierTo(w * 0.492, h * 0.355, w * 0.472, h * 0.382)
    ..quadraticBezierTo(w * 0.425, h * 0.322, w * 0.382, h * 0.318)
    ..quadraticBezierTo(w * 0.362, h * 0.352, w * 0.342, h * 0.372)
    ..quadraticBezierTo(w * 0.295, h * 0.34, w * 0.27, h * 0.435)
    ..close();

  _drawForeheadShadow(canvas, path, w, h, s);
  canvas.drawPath(path, _clayHairPaint(path.getBounds(), ramp, radius: 0.92));
  _drawHairRim(canvas, path, s, ramp);
  _drawSpecularCrownArc(canvas, w, h, s, ramp, cy: 0.238, rx: 0.145);
}

void _drawBeanieHairFront(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  final path = Path()
    ..moveTo(w * 0.235, h * 0.45)
    ..cubicTo(w * 0.225, h * 0.29, w * 0.34, h * 0.20, w * 0.50, h * 0.20)
    ..cubicTo(w * 0.66, h * 0.20, w * 0.775, h * 0.29, w * 0.765, h * 0.45)
    ..lineTo(w * 0.725, h * 0.45)
    ..quadraticBezierTo(w * 0.70, h * 0.36, w * 0.64, h * 0.345)
    ..quadraticBezierTo(w * 0.58, h * 0.385, w * 0.525, h * 0.34)
    ..quadraticBezierTo(w * 0.47, h * 0.39, w * 0.41, h * 0.34)
    ..quadraticBezierTo(w * 0.33, h * 0.365, w * 0.275, h * 0.45)
    ..close();

  _drawForeheadShadow(canvas, path, w, h, s);
  canvas.drawPath(path, _clayHairPaint(path.getBounds(), ramp, radius: 0.92));
  _drawHairRim(canvas, path, s, ramp, alpha: 0.26);
  _drawSpecularCrownArc(canvas, w, h, s, ramp, cy: 0.275, rx: 0.14, alpha: 0.32);
}

void _drawWavyMediumFront(Canvas canvas, double w, double h, double s, ClayColorRamp ramp) {
  final path = Path()
    ..moveTo(w * 0.225, h * 0.46)
    ..cubicTo(w * 0.20, h * 0.24, w * 0.34, h * 0.15, w * 0.50, h * 0.15)
    ..cubicTo(w * 0.66, h * 0.15, w * 0.80, h * 0.24, w * 0.775, h * 0.46)
    ..quadraticBezierTo(w * 0.76, h * 0.56, w * 0.72, h * 0.575)
    ..cubicTo(w * 0.73, h * 0.44, w * 0.69, h * 0.34, w * 0.555, h * 0.295)
    ..quadraticBezierTo(w * 0.515, h * 0.33, w * 0.495, h * 0.27)
    ..cubicTo(w * 0.38, h * 0.32, w * 0.29, h * 0.39, w * 0.28, h * 0.575)
    ..quadraticBezierTo(w * 0.24, h * 0.56, w * 0.225, h * 0.46)
    ..close();

  _drawForeheadShadow(canvas, path, w, h, s);
  canvas.drawPath(path, _clayHairPaint(path.getBounds(), ramp, radius: 0.94));
  _drawHairRim(canvas, path, s, ramp);
  _drawSpecularCrownArc(canvas, w, h, s, ramp, cy: 0.245, rx: 0.155, rotation: -0.06);
  _drawStrandGrooves(canvas, [
    Path()
      ..moveTo(w * 0.495, h * 0.20)
      ..quadraticBezierTo(w * 0.39, h * 0.28, w * 0.33, h * 0.35),
    Path()
      ..moveTo(w * 0.53, h * 0.205)
      ..quadraticBezierTo(w * 0.62, h * 0.27, w * 0.67, h * 0.34),
  ], s, ramp);
}
