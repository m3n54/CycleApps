import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:siklus/domain/avatar_config.dart';

import 'clay_palette.dart';

/// Menggambar leher, bayangan dagu, bahu/torso yang menempel penuh hingga tepi
/// bawah medali (`y = 1.06 * h`), serta detail kelima gaya pakaian soft-clay.
void drawOutfit(
  Canvas canvas,
  Size size,
  AvatarConfig config,
  ClayColorRamp outfitRamp,
  ClayColorRamp skinRamp,
) {
  final w = size.width;
  final h = size.height;
  final s = math.min(w, h);
  final isMale = config.gender == AvatarGender.male;

  _drawNeck(canvas, w, h, s, skinRamp);

  // Untuk hoodie, lipatan tudung bagian belakang digambar di belakang bahu/kerah.
  if (config.outfitStyle == AvatarOutfitStyle.cozyHoodie) {
    _drawHoodBackRoll(canvas, w, h, s, outfitRamp);
  }

  final torsoPath = _buildTorsoPath(w, h, isMale: isMale);
  _drawTorsoVolume(canvas, torsoPath, w, h, s, outfitRamp);

  switch (config.outfitStyle) {
    case AvatarOutfitStyle.knitSweater:
      _drawKnitSweaterDetail(canvas, torsoPath, w, h, s, outfitRamp);
    case AvatarOutfitStyle.casualTee:
      _drawCasualTeeDetail(canvas, w, h, s, outfitRamp, skinRamp);
    case AvatarOutfitStyle.cozyHoodie:
      _drawCozyHoodieDetail(canvas, torsoPath, w, h, s, outfitRamp, skinRamp);
    case AvatarOutfitStyle.cardigan:
      _drawCardiganDetail(canvas, torsoPath, w, h, s, outfitRamp, skinRamp);
    case AvatarOutfitStyle.collaredShirt:
      _drawCollaredShirtDetail(canvas, w, h, s, outfitRamp, skinRamp);
  }
}

void _drawNeck(Canvas canvas, double w, double h, double s, ClayColorRamp skinRamp) {
  final neckRect = Rect.fromLTRB(w * 0.43, h * 0.655, w * 0.57, h * 0.785);
  final neckPath = Path()
    ..addRRect(
      RRect.fromRectAndCorners(
        neckRect,
        bottomLeft: Radius.circular(s * 0.045),
        bottomRight: Radius.circular(s * 0.045),
      ),
    );
  canvas.drawPath(
    neckPath,
    Paint()
      ..shader = LinearGradient(
        begin: const Alignment(-0.8, -0.2),
        end: const Alignment(0.9, 0.5),
        colors: [skinRamp.highlight, skinRamp.base, skinRamp.shadow],
        stops: const [0.0, 0.48, 1.0],
      ).createShader(neckRect),
  );

  // Bayangan kontak lembut dari dagu ke permukaan leher (RadialGradient tanpa MaskFilter.blur).
  canvas.save();
  canvas.clipPath(neckPath);
  final chinShadowRect = Rect.fromCenter(
    center: Offset(w * 0.505, h * 0.688),
    width: w * 0.25,
    height: h * 0.135,
  );
  canvas.drawOval(
    chinShadowRect,
    Paint()
      ..shader = RadialGradient(
        colors: [
          skinRamp.shadow.withValues(alpha: 0.72),
          skinRamp.shadow.withValues(alpha: 0.34),
          skinRamp.shadow.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.60, 1.0],
      ).createShader(chinShadowRect),
  );
  canvas.restore();
}

Path _buildTorsoPath(double w, double h, {required bool isMale}) {
  final shoulderOuter = isMale ? 0.125 : 0.145;
  final shoulderRight = 1.0 - shoulderOuter;
  final neckMeetLeft = isMale ? 0.405 : 0.415;
  final neckMeetRight = 1.0 - neckMeetLeft;
  final shoulderDropY = isMale ? 0.755 : 0.768;

  return Path()
    ..moveTo(w * shoulderOuter, h * 1.06)
    ..cubicTo(
      w * (shoulderOuter - 0.012),
      h * 0.895,
      w * (shoulderOuter + 0.055),
      h * shoulderDropY,
      w * neckMeetLeft,
      h * 0.735,
    )
    ..quadraticBezierTo(w * 0.50, h * 0.755, w * neckMeetRight, h * 0.735)
    ..cubicTo(
      w * (shoulderRight - 0.055),
      h * shoulderDropY,
      w * (shoulderRight + 0.012),
      h * 0.895,
      w * shoulderRight,
      h * 1.06,
    )
    ..close();
}

void _drawTorsoVolume(
  Canvas canvas,
  Path torsoPath,
  double w,
  double h,
  double s,
  ClayColorRamp outfitRamp,
) {
  final bounds = torsoPath.getBounds();
  canvas.drawPath(
    torsoPath,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.28, -0.35),
        radius: 1.05,
        colors: [outfitRamp.highlight, outfitRamp.base, outfitRamp.shadow],
        stops: const [0.0, 0.56, 1.0],
      ).createShader(bounds),
  );

  // Kontur bayangan lengan dan rim-light halus agar torso terasa bulat 3D (tanpa MaskFilter.blur).
  if (s > 60) {
    canvas.save();
    canvas.clipPath(torsoPath);
    final leftCrease = Path()
      ..moveTo(w * 0.285, h * 0.885)
      ..quadraticBezierTo(w * 0.275, h * 0.96, w * 0.285, h * 1.06);
    final rightCrease = Path()
      ..moveTo(w * 0.715, h * 0.885)
      ..quadraticBezierTo(w * 0.725, h * 0.96, w * 0.715, h * 1.06);
    final creaseOuter = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.022
      ..strokeCap = StrokeCap.round
      ..color = outfitRamp.shadow.withValues(alpha: 0.11);
    final creaseInner = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.012
      ..strokeCap = StrokeCap.round
      ..color = outfitRamp.shadow.withValues(alpha: 0.20);
    canvas.drawPath(leftCrease, creaseOuter);
    canvas.drawPath(rightCrease, creaseOuter);
    canvas.drawPath(leftCrease, creaseInner);
    canvas.drawPath(rightCrease, creaseInner);
    canvas.drawPath(
      torsoPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.016
        ..color = outfitRamp.rim.withValues(alpha: 0.18),
    );
    canvas.restore();
  }
}

void _drawExposedCollarSkin(
  Canvas canvas,
  Path skinPatch,
  double s,
  ClayColorRamp skinRamp,
) {
  final bounds = skinPatch.getBounds();
  canvas.drawPath(
    skinPatch,
    Paint()
      ..shader = LinearGradient(
        begin: const Alignment(-0.4, -0.8),
        end: const Alignment(0.5, 0.9),
        colors: [skinRamp.highlight, skinRamp.base, skinRamp.shadow],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(bounds),
  );
  // Bayangan lembut di tepi atas kulit leher terbuka (RadialGradient tanpa MaskFilter.blur).
  if (s > 60) {
    canvas.save();
    canvas.clipPath(skinPatch);
    final topShadowRect = Rect.fromCenter(
      center: Offset(bounds.center.dx, bounds.top - s * 0.010),
      width: bounds.width * 1.30,
      height: bounds.height * 0.92,
    );
    canvas.drawOval(
      topShadowRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            skinRamp.shadow.withValues(alpha: 0.45),
            skinRamp.shadow.withValues(alpha: 0.0),
          ],
        ).createShader(topShadowRect),
    );
    canvas.restore();
  }
}

void _drawKnitSweaterDetail(
  Canvas canvas,
  Path torsoPath,
  double w,
  double h,
  double s,
  ClayColorRamp outfitRamp,
) {
  // Alur rajutan vertikal halus di tubuh sweter.
  final isThumb = s <= 60;
  if (!isThumb) {
    canvas.save();
    canvas.clipPath(torsoPath);
    final ribShadow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.0055
      ..color = outfitRamp.shadow.withValues(alpha: 0.20);
    final ribLight = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.004
      ..color = outfitRamp.rim.withValues(alpha: 0.22);
    for (var i = 0; i < 11; i++) {
      final x = w * (0.19 + i * 0.062);
      canvas.drawLine(Offset(x, h * 0.76), Offset(x, h * 1.06), ribShadow);
      canvas.drawLine(Offset(x + s * 0.007, h * 0.76), Offset(x + s * 0.007, h * 1.06), ribLight);
    }
    canvas.restore();
  }

  // Kerah turtleneck lipat tebal dengan bayangan bawah (tanpa MaskFilter.blur).
  final collarRect = RRect.fromRectAndRadius(
    Rect.fromCenter(center: Offset(w * 0.50, h * 0.752), width: w * 0.215, height: h * 0.095),
    Radius.circular(s * 0.042),
  );
  if (!isThumb) {
    canvas.drawRRect(
      collarRect.shift(Offset(0, s * 0.013)).inflate(s * 0.007),
      Paint()..color = outfitRamp.shadow.withValues(alpha: 0.14),
    );
    canvas.drawRRect(
      collarRect.shift(Offset(0, s * 0.010)),
      Paint()..color = outfitRamp.shadow.withValues(alpha: 0.24),
    );
  }
  canvas.drawRRect(
    collarRect,
    Paint()
      ..shader = LinearGradient(
        begin: const Alignment(-0.4, -0.9),
        end: const Alignment(0.6, 0.9),
        colors: [outfitRamp.highlight, outfitRamp.base, outfitRamp.shadow],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(collarRect.outerRect),
  );

  // Garis rajut kerah.
  if (!isThumb) {
    canvas.save();
    canvas.clipRRect(collarRect);
    final collarRibPaint = Paint()
      ..strokeWidth = s * 0.0045
      ..color = outfitRamp.shadow.withValues(alpha: 0.24);
    for (var i = 0; i < 9; i++) {
      final x = w * (0.415 + i * 0.021);
      canvas.drawLine(Offset(x, h * 0.705), Offset(x, h * 0.805), collarRibPaint);
    }
    canvas.restore();
  }
}

void _drawCasualTeeDetail(
  Canvas canvas,
  double w,
  double h,
  double s,
  ClayColorRamp outfitRamp,
  ClayColorRamp skinRamp,
) {
  final neckCut = Path()
    ..moveTo(w * 0.405, h * 0.730)
    ..quadraticBezierTo(w * 0.50, h * 0.845, w * 0.595, h * 0.730)
    ..close();
  _drawExposedCollarSkin(canvas, neckCut, s, skinRamp);

  // Lis kerah crew neck dengan sorotan rim.
  final rimArc = Path()
    ..moveTo(w * 0.398, h * 0.734)
    ..quadraticBezierTo(w * 0.50, h * 0.858, w * 0.602, h * 0.734);
  canvas.drawPath(
    rimArc,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.026
      ..strokeCap = StrokeCap.round
      ..color = outfitRamp.shadow.withValues(alpha: 0.45),
  );
  canvas.drawPath(
    rimArc,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.017
      ..strokeCap = StrokeCap.round
      ..color = outfitRamp.highlight,
  );
}

void _drawHoodBackRoll(
  Canvas canvas,
  double w,
  double h,
  double s,
  ClayColorRamp outfitRamp,
) {
  final rollRect = Rect.fromCenter(
    center: Offset(w * 0.50, h * 0.742),
    width: w * 0.38,
    height: h * 0.145,
  );
  if (s > 60) {
    final rollShadowRect = rollRect.shift(Offset(0, s * 0.008)).inflate(s * 0.014);
    canvas.drawOval(
      rollShadowRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            outfitRamp.shadow.withValues(alpha: 0.32),
            outfitRamp.shadow.withValues(alpha: 0.0),
          ],
        ).createShader(rollShadowRect),
    );
  }
  canvas.drawOval(
    rollRect,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.25, -0.35),
        radius: 0.95,
        colors: [outfitRamp.highlight, outfitRamp.base, outfitRamp.shadow],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(rollRect),
  );
}

void _drawCozyHoodieDetail(
  Canvas canvas,
  Path torsoPath,
  double w,
  double h,
  double s,
  ClayColorRamp outfitRamp,
  ClayColorRamp skinRamp,
) {
  final neckV = Path()
    ..moveTo(w * 0.415, h * 0.732)
    ..quadraticBezierTo(w * 0.50, h * 0.825, w * 0.585, h * 0.732)
    ..close();
  _drawExposedCollarSkin(canvas, neckV, s, skinRamp);

  // Lipatan silang hood depan yang empuk.
  final foldPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = s * 0.036
    ..strokeCap = StrokeCap.round
    ..color = outfitRamp.base;
  final leftFold = Path()
    ..moveTo(w * 0.39, h * 0.742)
    ..quadraticBezierTo(w * 0.46, h * 0.835, w * 0.525, h * 0.825);
  final rightFold = Path()
    ..moveTo(w * 0.61, h * 0.742)
    ..quadraticBezierTo(w * 0.54, h * 0.835, w * 0.475, h * 0.825);

  if (s > 60) {
    final foldShadowOuter = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.056
      ..strokeCap = StrokeCap.round
      ..color = outfitRamp.shadow.withValues(alpha: 0.14);
    final foldShadowInner = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.044
      ..strokeCap = StrokeCap.round
      ..color = outfitRamp.shadow.withValues(alpha: 0.24);
    final shiftedLeft = leftFold.shift(Offset(0, s * 0.008));
    final shiftedRight = rightFold.shift(Offset(0, s * 0.008));
    canvas.drawPath(shiftedLeft, foldShadowOuter);
    canvas.drawPath(shiftedRight, foldShadowOuter);
    canvas.drawPath(shiftedLeft, foldShadowInner);
    canvas.drawPath(shiftedRight, foldShadowInner);
  }
  canvas.drawPath(rightFold, foldPaint..color = Color.lerp(outfitRamp.base, outfitRamp.highlight, 0.22)!);
  canvas.drawPath(leftFold, foldPaint..color = Color.lerp(outfitRamp.base, outfitRamp.highlight, 0.38)!);

  // Jahitan saku kanguru tipis dekat bawah.
  canvas.save();
  canvas.clipPath(torsoPath);
  canvas.drawPath(
    Path()
      ..moveTo(w * 0.31, h * 1.06)
      ..quadraticBezierTo(w * 0.34, h * 0.96, w * 0.38, h * 0.955)
      ..lineTo(w * 0.62, h * 0.955)
      ..quadraticBezierTo(w * 0.66, h * 0.96, w * 0.69, h * 1.06),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.007
      ..color = outfitRamp.shadow.withValues(alpha: 0.28),
  );
  canvas.restore();

  // Sepasang tali serut 3D dengan bayangan lembut dan aglet bulat.
  for (final side in const [-1, 1]) {
    final startX = w * (0.50 + side * 0.055);
    final endX = w * (0.50 + side * 0.068);
    final endY = h * (side < 0 ? 0.945 : 0.922);
    final cord = Path()
      ..moveTo(startX, h * 0.805)
      ..quadraticBezierTo(
        startX + side * w * 0.012,
        h * 0.87,
        endX,
        endY,
      );
    if (s > 60) {
      canvas.drawPath(
        cord.shift(Offset(s * 0.004, s * 0.006)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.018
          ..strokeCap = StrokeCap.round
          ..color = outfitRamp.shadow.withValues(alpha: 0.18),
      );
    }
    canvas.drawPath(
      cord,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.012
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFFAF5EE),
    );
    // Ujung aglet.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(endX, endY), width: s * 0.017, height: s * 0.028),
        Radius.circular(s * 0.008),
      ),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFD5CCC2)],
        ).createShader(
          Rect.fromCenter(center: Offset(endX, endY), width: s * 0.017, height: s * 0.028),
        ),
    );
  }
}

void _drawCardiganDetail(
  Canvas canvas,
  Path torsoPath,
  double w,
  double h,
  double s,
  ClayColorRamp outfitRamp,
  ClayColorRamp skinRamp,
) {
  // Kaus dalam krem hangat yang terlihat melalui bukaan V kardigan.
  canvas.save();
  canvas.clipPath(torsoPath);
  final innerPath = Path()
    ..moveTo(w * 0.38, h * 0.725)
    ..lineTo(w * 0.62, h * 0.725)
    ..lineTo(w * 0.56, h * 1.06)
    ..lineTo(w * 0.44, h * 1.06)
    ..close();
  final innerBounds = innerPath.getBounds();
  canvas.drawPath(
    innerPath,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment(-0.3, -0.6),
        end: Alignment(0.5, 0.9),
        colors: [Color(0xFFFFFCF6), Color(0xFFF6ECDD), Color(0xFFDCCBB4)],
        stops: [0.0, 0.58, 1.0],
      ).createShader(innerBounds),
  );

  final innerSkin = Path()
    ..moveTo(w * 0.415, h * 0.725)
    ..quadraticBezierTo(w * 0.50, h * 0.815, w * 0.585, h * 0.725)
    ..close();
  _drawExposedCollarSkin(canvas, innerSkin, s, skinRamp);

  // Bayangan tepi lipatan kardigan menimpa kaus dalam.
  final leftEdge = Path()
    ..moveTo(w * 0.38, h * 0.725)
    ..quadraticBezierTo(w * 0.435, h * 0.86, w * 0.455, h * 1.06);
  final rightEdge = Path()
    ..moveTo(w * 0.62, h * 0.725)
    ..quadraticBezierTo(w * 0.565, h * 0.86, w * 0.545, h * 1.06);
  if (s > 60) {
    final shadowOuter = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.040
      ..strokeCap = StrokeCap.round
      ..color = outfitRamp.shadow.withValues(alpha: 0.12);
    final shadowInner = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.032
      ..strokeCap = StrokeCap.round
      ..color = outfitRamp.shadow.withValues(alpha: 0.22);
    canvas.drawPath(leftEdge, shadowOuter);
    canvas.drawPath(rightEdge, shadowOuter);
    canvas.drawPath(leftEdge, shadowInner);
    canvas.drawPath(rightEdge, shadowInner);
  }
  final placketPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = s * 0.026
    ..strokeCap = StrokeCap.round
    ..color = Color.lerp(outfitRamp.base, outfitRamp.highlight, 0.30)!;
  canvas.drawPath(leftEdge, placketPaint);
  canvas.drawPath(rightEdge, placketPaint);
  canvas.restore();

  // Dua kancing clay imut pada sisi kardigan.
  _drawClayButton(canvas, Offset(w * 0.478, h * 0.905), s * 0.017, const Color(0xFF7B5744));
  _drawClayButton(canvas, Offset(w * 0.476, h * 0.978), s * 0.017, const Color(0xFF7B5744));
}

void _drawCollaredShirtDetail(
  Canvas canvas,
  double w,
  double h,
  double s,
  ClayColorRamp outfitRamp,
  ClayColorRamp skinRamp,
) {
  final neckV = Path()
    ..moveTo(w * 0.425, h * 0.730)
    ..quadraticBezierTo(w * 0.50, h * 0.805, w * 0.575, h * 0.730)
    ..close();
  _drawExposedCollarSkin(canvas, neckV, s, skinRamp);

  // Placket kancing tengah kemeja.
  final placketRect = Rect.fromLTRB(w * 0.475, h * 0.775, w * 0.525, h * 1.06);
  canvas.drawRect(
    placketRect,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          outfitRamp.shadow.withValues(alpha: 0.25),
          outfitRamp.highlight.withValues(alpha: 0.45),
          outfitRamp.shadow.withValues(alpha: 0.25),
        ],
      ).createShader(placketRect),
  );

  // Sayap kerah kiri dan kanan dengan bayangan lembut di bawahnya.
  final leftCollar = Path()
    ..moveTo(w * 0.425, h * 0.728)
    ..lineTo(w * 0.495, h * 0.775)
    ..lineTo(w * 0.428, h * 0.832)
    ..lineTo(w * 0.375, h * 0.770)
    ..close();
  final rightCollar = Path()
    ..moveTo(w * 0.575, h * 0.728)
    ..lineTo(w * 0.505, h * 0.775)
    ..lineTo(w * 0.572, h * 0.832)
    ..lineTo(w * 0.625, h * 0.770)
    ..close();

  if (s > 60) {
    final collarShadowOuter = Paint()
      ..color = outfitRamp.shadow.withValues(alpha: 0.16);
    final collarShadowInner = Paint()
      ..color = outfitRamp.shadow.withValues(alpha: 0.28);
    canvas.drawPath(leftCollar.shift(Offset(0, s * 0.015)), collarShadowOuter);
    canvas.drawPath(rightCollar.shift(Offset(0, s * 0.015)), collarShadowOuter);
    canvas.drawPath(leftCollar.shift(Offset(0, s * 0.009)), collarShadowInner);
    canvas.drawPath(rightCollar.shift(Offset(0, s * 0.009)), collarShadowInner);
  }

  final collarFill = Color.lerp(outfitRamp.highlight, Colors.white, 0.26)!;
  final collarEdge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = s * 0.0045
    ..strokeJoin = StrokeJoin.round
    ..color = outfitRamp.shadow.withValues(alpha: 0.30);
  canvas.drawPath(
    leftCollar,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [collarFill, outfitRamp.base],
      ).createShader(leftCollar.getBounds()),
  );
  canvas.drawPath(leftCollar, collarEdge);
  canvas.drawPath(
    rightCollar,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [collarFill, outfitRamp.base],
      ).createShader(rightCollar.getBounds()),
  );
  canvas.drawPath(rightCollar, collarEdge);

  // Dua kancing mutiara rapi di sepanjang placket.
  _drawClayButton(canvas, Offset(w * 0.50, h * 0.848), s * 0.013, const Color(0xFFF6EFE6));
  _drawClayButton(canvas, Offset(w * 0.50, h * 0.935), s * 0.013, const Color(0xFFF6EFE6));
}

void _drawClayButton(Canvas canvas, Offset center, double radius, Color color) {
  if (radius >= 1.0) {
    final shadowCenter = center.translate(0, radius * 0.35);
    final shadowR = radius * 1.32;
    canvas.drawCircle(
      shadowCenter,
      shadowR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF2B1B15).withValues(alpha: 0.26),
            const Color(0xFF2B1B15).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: shadowCenter, radius: shadowR)),
    );
  }
  final rect = Rect.fromCircle(center: center, radius: radius);
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.4),
        radius: 0.95,
        colors: [
          Color.lerp(color, Colors.white, 0.42)!,
          color,
          Color.lerp(color, const Color(0xFF231612), 0.35)!,
        ],
        stops: const [0.0, 0.58, 1.0],
      ).createShader(rect),
  );
  // Dua lubang benang kecil.
  final holePaint = Paint()..color = const Color(0xFF3E2920).withValues(alpha: 0.45);
  canvas.drawCircle(center.translate(-radius * 0.26, 0), radius * 0.14, holePaint);
  canvas.drawCircle(center.translate(radius * 0.26, 0), radius * 0.14, holePaint);
}
