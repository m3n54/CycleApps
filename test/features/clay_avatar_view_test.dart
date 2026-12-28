import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/domain/avatar_config.dart';
import 'package:siklus/domain/cycle_mascot.dart';
import 'package:siklus/features/common/widgets/clay_avatar/clay_avatar_painter.dart';
import 'package:siklus/features/common/widgets/clay_avatar/clay_avatar_view.dart';
import 'package:siklus/features/common/widgets/clay_avatar/clay_palette.dart';
import 'package:siklus/theme/cycle_theme.dart';

Future<Uint8List> _renderPainterBytes(
  ClayAvatarPainter painter, {
  int dimension = 160,
}) async {
  final recorder = ui.PictureRecorder();
  final size = Size(dimension.toDouble(), dimension.toDouble());
  final canvas = Canvas(recorder, Offset.zero & size);
  painter.paint(canvas, size);
  final picture = recorder.endRecording();
  final image = await picture.toImage(dimension, dimension);
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  picture.dispose();
  return data!.buffer.asUint8List();
}

void main() {
  group('ClayAvatarPainter', () {
    test('shouldRepaint returns false for identical inputs and true when any field changes', () {
      final baseConfig = AvatarConfig.fromFemalePreset(MascotCharacter.peachBob);
      final otherConfig = baseConfig.copyWith(hairColor: AvatarHairColor.espresso);

      final painter = ClayAvatarPainter(
        config: baseConfig,
        mood: MascotMoodState.sparklingHappy,
        blinkProgress: 0.0,
        isDark: false,
      );

      final identicalCopy = ClayAvatarPainter(
        config: AvatarConfig.fromFemalePreset(MascotCharacter.peachBob),
        mood: MascotMoodState.sparklingHappy,
        blinkProgress: 0.0,
        isDark: false,
      );

      expect(painter.shouldRepaint(identicalCopy), isFalse);

      expect(
        painter.shouldRepaint(
          ClayAvatarPainter(
            config: otherConfig,
            mood: MascotMoodState.sparklingHappy,
            blinkProgress: 0.0,
            isDark: false,
          ),
        ),
        isTrue,
      );

      expect(
        painter.shouldRepaint(
          ClayAvatarPainter(
            config: baseConfig,
            mood: MascotMoodState.comfyRest,
            blinkProgress: 0.0,
            isDark: false,
          ),
        ),
        isTrue,
      );

      expect(
        painter.shouldRepaint(
          ClayAvatarPainter(
            config: baseConfig,
            mood: MascotMoodState.sparklingHappy,
            blinkProgress: 0.5,
            isDark: false,
          ),
        ),
        isTrue,
      );

      expect(
        painter.shouldRepaint(
          ClayAvatarPainter(
            config: baseConfig,
            mood: MascotMoodState.sparklingHappy,
            blinkProgress: 0.0,
            isDark: true,
          ),
        ),
        isTrue,
      );
    });

    test('suppresses cuteBun top tuft above beanieHat dome cleanly', () async {
      const dim = 200;
      final withBeanie = AvatarConfig.fromFemalePreset(MascotCharacter.peachBob).copyWith(
        hairStyle: AvatarHairStyle.cuteBun,
        hairColor: AvatarHairColor.espresso,
        accessory: AvatarAccessory.beanieHat,
        backdrop: AvatarBackdrop.blushPink,
      );
      final withoutBeanie = withBeanie.copyWith(accessory: AvatarAccessory.none);

      final beanieBytes = await _renderPainterBytes(
        ClayAvatarPainter(config: withBeanie),
        dimension: dim,
      );
      final plainBunBytes = await _renderPainterBytes(
        ClayAvatarPainter(config: withoutBeanie),
        dimension: dim,
      );

      // Sample center-top point (x=0.50, y=0.055), which lies inside the cuteBun
      // tuft but above the beanie dome (dome peak is at y=0.088).
      final idx = ((0.055 * dim).round() * dim + (0.50 * dim).round()) * 4;
      final plainLuminance = Color.fromARGB(
        plainBunBytes[idx + 3],
        plainBunBytes[idx],
        plainBunBytes[idx + 1],
        plainBunBytes[idx + 2],
      ).computeLuminance();
      final beanieLuminance = Color.fromARGB(
        beanieBytes[idx + 3],
        beanieBytes[idx],
        beanieBytes[idx + 1],
        beanieBytes[idx + 2],
      ).computeLuminance();

      // Without beanie, espresso bun pixel is dark; with beanie, that pixel is bright pastel backdrop.
      expect(plainLuminance, lessThan(0.25));
      expect(beanieLuminance, greaterThan(0.60));
    });
  });

  group('ClayAvatarView', () {
    testWidgets('renders all 8 base presets in both light and dark themes inside ClipOval', (tester) async {
      final presets = <AvatarConfig>[
        for (final female in MascotCharacter.values)
          AvatarConfig.fromFemalePreset(female),
        for (final male in PartnerAvatar.values)
          AvatarConfig.fromMalePreset(male),
      ];
      expect(presets.length, 8);

      for (final theme in [CycleTheme.lightTheme, CycleTheme.darkTheme]) {
        for (final config in presets) {
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Scaffold(
                body: Center(
                  child: ClayAvatarView(
                    config: config,
                    size: 96,
                    showRing: true,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(ClayAvatarView), findsOneWidget);
          expect(find.byType(ClipOval), findsOneWidget);
          expect(
            find.descendant(
              of: find.byType(ClayAvatarView),
              matching: find.byType(RepaintBoundary),
            ),
            findsAtLeastNWidgets(1),
          );
          expect(
            find.descendant(
              of: find.byType(ClayAvatarView),
              matching: find.byType(CustomPaint),
            ),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        }
      }
    });

    testWidgets(
      'renders all 4 MascotMoodState x 7 AvatarAccessory combos with enableBlink and badgeEmoji without hanging pumpAndSettle',
      (tester) async {
        final base = AvatarConfig.fromFemalePreset(MascotCharacter.twinBraids);

        for (final mood in MascotMoodState.values) {
          for (final accessory in AvatarAccessory.values) {
            await tester.pumpWidget(
              MaterialApp(
                theme: CycleTheme.lightTheme,
                home: Scaffold(
                  body: Center(
                    child: ClayAvatarView(
                      config: base.copyWith(accessory: accessory),
                      mood: mood,
                      size: 80,
                      enableBlink: true,
                      badgeEmoji: mood.badgeEmoji,
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(find.text(mood.badgeEmoji), findsOneWidget);
            expect(tester.takeException(), isNull);
          }
        }
      },
    );

    testWidgets('exposes semanticsLabel via Semantics widget', (tester) async {
      final config = AvatarConfig.fromMalePreset(PartnerAvatar.glassesNeat);

      await tester.pumpWidget(
        MaterialApp(
          theme: CycleTheme.lightTheme,
          home: Scaffold(
            body: ClayAvatarView(
              config: config,
              semanticsLabel: 'Avatar Raka',
              showRing: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Avatar Raka'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('uses backdrop ring color when showRing is true and neutral border when false', (tester) async {
      final config = AvatarConfig.fromFemalePreset(MascotCharacter.peachBob);
      final expectedRing = ClayPalette.backdrop(config.backdrop, isDark: false).ring;

      await tester.pumpWidget(
        MaterialApp(
          theme: CycleTheme.lightTheme,
          home: Scaffold(
            body: ClayAvatarView(
              config: config,
              showRing: true,
            ),
          ),
        ),
      );

      final containerWithRing = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(ClayAvatarView),
              matching: find.byType(Container),
            )
            .first,
      );
      final ringDecoration = containerWithRing.foregroundDecoration as BoxDecoration;
      expect((ringDecoration.border as Border).top.color, expectedRing);

      await tester.pumpWidget(
        MaterialApp(
          theme: CycleTheme.lightTheme,
          home: Scaffold(
            body: ClayAvatarView(
              config: config,
              showRing: false,
            ),
          ),
        ),
      );

      final containerNoRing = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(ClayAvatarView),
              matching: find.byType(Container),
            )
            .first,
      );
      final neutralDecoration = containerNoRing.foregroundDecoration as BoxDecoration;
      expect((neutralDecoration.border as Border).top.color, isNot(equals(expectedRing)));
    });
  });
}
