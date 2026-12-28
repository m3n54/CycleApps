import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/domain/cycle_mascot.dart';
import 'package:siklus/features/common/widgets/avatar_3d_view.dart';
import 'package:siklus/theme/cycle_theme.dart';

void main() {
  testWidgets('Avatar3DView renders bundled 3D asset in circular profile mode', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: CycleTheme.lightTheme,
        home: Scaffold(
          body: Avatar3DView(
            assetPath: MascotCharacter.peachBob.profileAssetPath,
            fallbackEmoji: MascotCharacter.peachBob.emoji,
            accentColor: CycleColors.primary,
            size: 54,
            isCircular: true,
            semanticsLabel: 'Avatar Mika',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsOneWidget);
    expect(find.bySemanticsLabel('Avatar Mika'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Avatar3DView renders stage mode with mood badge and handles dark theme', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: CycleTheme.darkTheme,
        home: Scaffold(
          body: Avatar3DView(
            assetPath: MascotCharacter.lilacWave.assetPath(MascotMoodState.glowingLove),
            fallbackEmoji: MascotCharacter.lilacWave.emoji,
            accentColor: CycleColors.secondary,
            size: 96,
            isCircular: false,
            badgeEmoji: '💖',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsOneWidget);
    expect(find.byType(ClipOval), findsOneWidget);
    expect(find.text('💖'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Avatar3DView shows emoji fallback cleanly when asset path is invalid', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: CycleTheme.lightTheme,
        home: const Scaffold(
          body: Avatar3DView(
            assetPath: 'assets/avatars/does_not_exist.webp',
            fallbackEmoji: '🧡',
            accentColor: CycleColors.primary,
            size: 64,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('🧡'), findsOneWidget);
  });
}
