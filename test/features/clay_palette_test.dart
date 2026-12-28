import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/domain/avatar_config.dart';
import 'package:siklus/domain/cycle_mascot.dart';
import 'package:siklus/features/common/widgets/clay_avatar/accessory_layers.dart';
import 'package:siklus/features/common/widgets/clay_avatar/clay_palette.dart';
import 'package:siklus/features/common/widgets/clay_avatar/expression_layers.dart';
import 'package:siklus/features/common/widgets/clay_avatar/hair_layers.dart';
import 'package:siklus/features/common/widgets/clay_avatar/outfit_layers.dart';

AvatarConfig _config({
  AvatarGender gender = AvatarGender.female,
  AvatarSkinTone skinTone = AvatarSkinTone.peachWarm,
  AvatarHairStyle hairStyle = AvatarHairStyle.bobWave,
  AvatarHairColor hairColor = AvatarHairColor.espresso,
  AvatarOutfitStyle outfitStyle = AvatarOutfitStyle.knitSweater,
  AvatarOutfitColor outfitColor = AvatarOutfitColor.lavender,
  AvatarFaceDetail faceDetail = AvatarFaceDetail.softBlush,
  AvatarAccessory accessory = AvatarAccessory.none,
  AvatarBackdrop backdrop = AvatarBackdrop.lilacDream,
}) {
  return AvatarConfig(
    gender: gender,
    basePreset: 'test',
    skinTone: skinTone,
    hairStyle: hairStyle,
    hairColor: hairColor,
    outfitStyle: outfitStyle,
    outfitColor: outfitColor,
    faceDetail: faceDetail,
    accessory: accessory,
    backdrop: backdrop,
  );
}

Future<Uint8List> _renderBytes(
  void Function(Canvas canvas, Size size) painter, {
  int dimension = 128,
}) async {
  final recorder = ui.PictureRecorder();
  final size = Size(dimension.toDouble(), dimension.toDouble());
  final canvas = Canvas(recorder, Offset.zero & size);
  painter(canvas, size);
  final picture = recorder.endRecording();
  final image = await picture.toImage(dimension, dimension);
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  picture.dispose();
  return data!.buffer.asUint8List();
}

bool _bytesEqual(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

void _expectOpaqueRamp(ClayColorRamp ramp, String label) {
  expect(ramp.base.a, 1.0, reason: '$label base must be opaque');
  expect(ramp.highlight.a, 1.0, reason: '$label highlight must be opaque');
  expect(ramp.shadow.a, 1.0, reason: '$label shadow must be opaque');
  expect(ramp.rim.a, 1.0, reason: '$label rim must be opaque');

  expect(
    ramp.highlight,
    isNot(equals(ramp.base)),
    reason: '$label highlight must differ from base',
  );
  expect(
    ramp.shadow,
    isNot(equals(ramp.base)),
    reason: '$label shadow must differ from base',
  );
  expect(
    ramp.highlight,
    isNot(equals(ramp.shadow)),
    reason: '$label highlight must differ from shadow',
  );
  expect(
    ramp.highlight.computeLuminance(),
    greaterThan(ramp.base.computeLuminance()),
    reason: '$label highlight should be brighter than base',
  );
  expect(
    ramp.base.computeLuminance(),
    greaterThan(ramp.shadow.computeLuminance()),
    reason: '$label base should be brighter than shadow',
  );
}

void main() {
  group('ClayPalette', () {
    test('returns opaque 3-tone+rim ClayColorRamp for every AvatarSkinTone', () {
      for (final tone in AvatarSkinTone.values) {
        _expectOpaqueRamp(ClayPalette.skin(tone), 'skin.$tone');
      }
    });

    test('returns opaque 3-tone+rim ClayColorRamp for every AvatarHairColor', () {
      for (final color in AvatarHairColor.values) {
        _expectOpaqueRamp(ClayPalette.hair(color), 'hair.$color');
      }
    });

    test('returns opaque 3-tone+rim ClayColorRamp for every AvatarOutfitColor', () {
      for (final color in AvatarOutfitColor.values) {
        _expectOpaqueRamp(ClayPalette.outfit(color), 'outfit.$color');
      }
    });

    test('returns distinct Light vs Dark backdrops for every AvatarBackdrop', () {
      for (final theme in AvatarBackdrop.values) {
        final light = ClayPalette.backdrop(theme, isDark: false);
        final dark = ClayPalette.backdrop(theme, isDark: true);

        expect(light.center.a, 1.0, reason: '$theme light center opaque');
        expect(light.edge.a, 1.0, reason: '$theme light edge opaque');
        expect(light.ring.a, 1.0, reason: '$theme light ring opaque');

        expect(dark.center.a, 1.0, reason: '$theme dark center opaque');
        expect(dark.edge.a, 1.0, reason: '$theme dark edge opaque');
        expect(dark.ring.a, 1.0, reason: '$theme dark ring opaque');

        expect(
          light.center,
          isNot(equals(dark.center)),
          reason: '$theme light/dark center must differ',
        );
        expect(
          light.edge,
          isNot(equals(dark.edge)),
          reason: '$theme light/dark edge must differ',
        );
        expect(
          light.center.computeLuminance(),
          greaterThan(dark.center.computeLuminance()),
          reason: '$theme light center should be brighter than dark center',
        );
      }
    });
  });

  group('Modular clay layer painters smoke tests', () {
    test('invokes all layer painters across every enum value without throwing', () async {
      final recorder = ui.PictureRecorder();
      const size = Size(180, 180);
      final canvas = Canvas(recorder, Offset.zero & size);

      for (final style in AvatarHairStyle.values) {
        final cfg = _config(gender: style.gender, hairStyle: style);
        final ramp = ClayPalette.hair(cfg.hairColor);
        drawBackHair(canvas, size, cfg, ramp);
        drawFrontHair(canvas, size, cfg, ramp);
      }

      for (final style in AvatarOutfitStyle.values) {
        for (final gender in AvatarGender.values) {
          final cfg = _config(gender: gender, outfitStyle: style);
          drawOutfit(
            canvas,
            size,
            cfg,
            ClayPalette.outfit(cfg.outfitColor),
            ClayPalette.skin(cfg.skinTone),
          );
        }
      }

      for (final detail in AvatarFaceDetail.values) {
        final cfg = _config(
          gender: detail.maleOnly ? AvatarGender.male : AvatarGender.female,
          faceDetail: detail,
        );
        drawFaceDetail(canvas, size, cfg, ClayPalette.skin(cfg.skinTone));
      }

      for (final gender in AvatarGender.values) {
        for (final mood in MascotMoodState.values) {
          for (final blink in const [0.0, 0.5, 1.0]) {
            drawExpression(
              canvas,
              size,
              gender: gender,
              mood: mood,
              blinkProgress: blink,
            );
          }
        }
      }

      for (final accessory in AvatarAccessory.values) {
        final cfg = _config(accessory: accessory);
        drawAccessory(canvas, size, cfg, ClayPalette.hair(cfg.hairColor));
      }

      final picture = recorder.endRecording();
      final image = await picture.toImage(180, 180);
      expect(image.width, 180);
      expect(image.height, 180);
      image.dispose();
      picture.dispose();
    });

    test('renders outfit flush to bottom rim with no floating gap', () async {
      final cfg = _config(outfitStyle: AvatarOutfitStyle.knitSweater);
      final bytes = await _renderBytes((canvas, size) {
        drawOutfit(
          canvas,
          size,
          cfg,
          ClayPalette.outfit(cfg.outfitColor),
          ClayPalette.skin(cfg.skinTone),
        );
      });

      const dim = 128;
      // Check center column near the very bottom edge (y = 126, 127)
      final idx126 = (126 * dim + 64) * 4;
      final idx127 = (127 * dim + 64) * 4;
      expect(bytes[idx126 + 3], 255);
      expect(bytes[idx127 + 3], 255);
    });

    test('produces distinct visuals across hair styles, moods, blinks, and accessories', () async {
      final bob = await _renderBytes((canvas, size) {
        final cfg = _config(hairStyle: AvatarHairStyle.bobWave);
        drawBackHair(canvas, size, cfg, ClayPalette.hair(cfg.hairColor));
        drawFrontHair(canvas, size, cfg, ClayPalette.hair(cfg.hairColor));
      });
      final braids = await _renderBytes((canvas, size) {
        final cfg = _config(hairStyle: AvatarHairStyle.twinBraids);
        drawBackHair(canvas, size, cfg, ClayPalette.hair(cfg.hairColor));
        drawFrontHair(canvas, size, cfg, ClayPalette.hair(cfg.hairColor));
      });
      expect(_bytesEqual(bob, braids), isFalse);

      final openEyes = await _renderBytes((canvas, size) {
        drawExpression(
          canvas,
          size,
          gender: AvatarGender.female,
          mood: MascotMoodState.sparklingHappy,
          blinkProgress: 0.0,
        );
      });
      final closedEyes = await _renderBytes((canvas, size) {
        drawExpression(
          canvas,
          size,
          gender: AvatarGender.female,
          mood: MascotMoodState.sparklingHappy,
          blinkProgress: 1.0,
        );
      });
      final poutyMood = await _renderBytes((canvas, size) {
        drawExpression(
          canvas,
          size,
          gender: AvatarGender.female,
          mood: MascotMoodState.cravingPouty,
          blinkProgress: 0.0,
        );
      });
      expect(_bytesEqual(openEyes, closedEyes), isFalse);
      expect(_bytesEqual(openEyes, poutyMood), isFalse);

      final noAcc = await _renderBytes((canvas, size) {
        final cfg = _config(accessory: AvatarAccessory.none);
        drawAccessory(canvas, size, cfg, ClayPalette.hair(cfg.hairColor));
      });
      final glasses = await _renderBytes((canvas, size) {
        final cfg = _config(accessory: AvatarAccessory.roundGlasses);
        drawAccessory(canvas, size, cfg, ClayPalette.hair(cfg.hairColor));
      });
      final beanie = await _renderBytes((canvas, size) {
        final cfg = _config(accessory: AvatarAccessory.beanieHat);
        drawAccessory(canvas, size, cfg, ClayPalette.hair(cfg.hairColor));
      });
      expect(_bytesEqual(noAcc, glasses), isFalse);
      expect(_bytesEqual(glasses, beanie), isFalse);
    });

    test('renders twinBraids ties, cuteBun tie, and highPonytail scrunchie visibly over hair/outfit', () async {
      const dim = 200;

      // Helper for full composition matching Task 5 draw order.
      Future<Uint8List> compose(AvatarConfig cfg) => _renderBytes(
            (canvas, size) {
              final skin = ClayPalette.skin(cfg.skinTone);
              final hair = ClayPalette.hair(cfg.hairColor);
              final outfit = ClayPalette.outfit(cfg.outfitColor);
              drawBackHair(canvas, size, cfg, hair);
              drawOutfit(canvas, size, cfg, outfit, skin);
              canvas.drawOval(
                Rect.fromCenter(
                  center: Offset(size.width * 0.50, size.height * 0.45),
                  width: size.width * 0.48,
                  height: size.height * 0.51,
                ),
                Paint()..color = skin.base,
              );
              drawFaceDetail(canvas, size, cfg, skin);
              drawExpression(
                canvas,
                size,
                gender: cfg.gender,
                mood: MascotMoodState.sparklingHappy,
                blinkProgress: 0.0,
              );
              drawFrontHair(canvas, size, cfg, hair);
              drawAccessory(canvas, size, cfg, hair);
            },
            dimension: dim,
          );

      // 1. twinBraids pink hair ties sit visibly over a blue sweater.
      final braidsBytes = await compose(
        _config(
          hairStyle: AvatarHairStyle.twinBraids,
          hairColor: AvatarHairColor.espresso,
          outfitColor: AvatarOutfitColor.skyBlue,
        ),
      );
      final leftTieIdx = ((0.884 * dim).round() * dim + (0.265 * dim).round()) * 4;
      final rightTieIdx = ((0.884 * dim).round() * dim + (0.735 * dim).round()) * 4;
      expect(braidsBytes[leftTieIdx + 3], 255);
      expect(braidsBytes[leftTieIdx], greaterThan(braidsBytes[leftTieIdx + 2]));
      expect(braidsBytes[rightTieIdx + 3], 255);
      expect(braidsBytes[rightTieIdx], greaterThan(braidsBytes[rightTieIdx + 2]));

      // 2. cuteBun pink hair tie sits visibly at bun-crown junction (0.50, 0.175).
      final bunBytes = await compose(
        _config(
          hairStyle: AvatarHairStyle.cuteBun,
          hairColor: AvatarHairColor.espresso,
        ),
      );
      final bunTieIdx = ((0.175 * dim).round() * dim + (0.50 * dim).round()) * 4;
      expect(bunBytes[bunTieIdx + 3], 255);
      expect(bunBytes[bunTieIdx], greaterThan(160));
      expect(bunBytes[bunTieIdx], greaterThan(bunBytes[bunTieIdx + 1] + 40));

      // 3. highPonytail pink scrunchie sits visibly near (0.675, 0.195).
      final ponyBytes = await compose(
        _config(
          hairStyle: AvatarHairStyle.highPonytail,
          hairColor: AvatarHairColor.espresso,
        ),
      );
      final ponyTieIdx = ((0.195 * dim).round() * dim + (0.675 * dim).round()) * 4;
      expect(ponyBytes[ponyTieIdx + 3], 255);
      expect(ponyBytes[ponyTieIdx], greaterThan(160));
      expect(ponyBytes[ponyTieIdx], greaterThan(ponyBytes[ponyTieIdx + 1] + 40));
    });

    test('roundGlasses bridge stays outside both circular lenses', () async {
      const dim = 200;
      final bytes = await _renderBytes(
        (canvas, size) {
          final cfg = _config(accessory: AvatarAccessory.roundGlasses);
          drawAccessory(canvas, size, cfg, ClayPalette.hair(cfg.hairColor));
        },
        dimension: dim,
      );

      // Inside the left lens near its inner rim (x = 0.470..0.478, y = 0.448..0.460)
      // there must be NO opaque bronze frame stroke (lens tint alpha is ~0.14 = ~36).
      for (final xFrac in const [0.468, 0.474, 0.480]) {
        final idx = ((0.456 * dim).round() * dim + (xFrac * dim).round()) * 4;
        expect(
          bytes[idx + 3],
          lessThan(120),
          reason: 'bridge must not intrude inside left lens at x=$xFrac',
        );
      }

      // And right at the gap center (x = 0.50, y = 0.449), bridge stroke is drawn opaque.
      final bridgeIdx = ((0.449 * dim).round() * dim + (0.50 * dim).round()) * 4;
      expect(bytes[bridgeIdx + 3], 255);
    });
  });
}
