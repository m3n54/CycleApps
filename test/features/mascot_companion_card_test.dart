import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/domain/cycle_mascot.dart';
import 'package:siklus/domain/cycle_phase.dart';
import 'package:siklus/domain/day_entry.dart';
import 'package:siklus/features/common/widgets/avatar_3d_view.dart';
import 'package:siklus/features/home/widgets/mascot_companion_card.dart';
import 'package:siklus/theme/cycle_theme.dart';

void main() {
  testWidgets('MascotCompanionCard renders 3D avatar, cycles bubble quote on tap, and opens 2x2 visual picker', (tester) async {
    MascotCharacter? selected;

    await tester.pumpWidget(
      MaterialApp(
        theme: CycleTheme.lightTheme,
        home: Scaffold(
          body: MascotCompanionCard(
            character: MascotCharacter.peachBob,
            phase: CyclePhase.menstrual,
            todayEntry: null,
            isPartner: false,
            partnerName: 'Nata',
            onSelectMascot: (next) => selected = next,
          ),
        ),
      ),
    );

    expect(find.byType(Avatar3DView), findsOneWidget);
    expect(find.textContaining('Mika'), findsOneWidget);
    expect(find.textContaining('Mode Istirahat'), findsOneWidget);

    final quotes = CycleMascotAdvisor.bubbleMessages(
      character: MascotCharacter.peachBob,
      state: MascotMoodState.comfyRest,
      isPartner: false,
      partnerName: 'Nata',
    );
    expect(find.text(quotes[0]), findsOneWidget);

    await tester.tap(find.byKey(const Key('mascotTapArea')));
    await tester.pumpAndSettle();
    expect(find.text(quotes[1]), findsOneWidget);

    await tester.tap(find.byKey(const Key('changeMascotButton')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('mascot_option_lilacWave')), findsOneWidget);
    expect(find.text('Luna'), findsOneWidget);
    await tester.tap(find.byKey(const Key('mascot_option_lilacWave')));
    await tester.pumpAndSettle();

    expect(selected, MascotCharacter.lilacWave);
  });

  testWidgets('MascotCompanionCard renders in dark theme and supports partner mode', (tester) async {
    MascotCharacter? selected;

    await tester.pumpWidget(
      MaterialApp(
        theme: CycleTheme.darkTheme,
        home: Scaffold(
          body: MascotCompanionCard(
            character: MascotCharacter.sunnyBlonde,
            phase: CyclePhase.luteal,
            todayEntry: const DayEntry(
              date: '2026-10-29',
              moods: {Mood.sensitive},
            ),
            isPartner: true,
            partnerName: 'Siti',
            onSelectMascot: (next) => selected = next,
          ),
        ),
      ),
    );

    expect(find.byType(Avatar3DView), findsOneWidget);
    expect(find.text('Ketuk avatar untuk sapaan lain 💬'), findsOneWidget);
    expect(find.textContaining('Chloe'), findsOneWidget);
    expect(find.textContaining('Mode Manja'), findsOneWidget);

    final quotes = CycleMascotAdvisor.bubbleMessages(
      character: MascotCharacter.sunnyBlonde,
      state: MascotMoodState.cravingPouty,
      isPartner: true,
      partnerName: 'Siti',
    );
    expect(find.text(quotes[0]), findsOneWidget);

    await tester.tap(find.byKey(const Key('changeMascotButton')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('mascot_option_twinBraids')), findsOneWidget);
    await tester.tap(find.byKey(const Key('mascot_option_twinBraids')));
    await tester.pumpAndSettle();

    expect(selected, MascotCharacter.twinBraids);
  });

  testWidgets('MascotCompanionCard renders without overflow on 320px mobile viewport', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      MaterialApp(
        theme: CycleTheme.lightTheme,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: MascotCompanionCard(
              character: MascotCharacter.peachBob,
              phase: CyclePhase.menstrual,
              todayEntry: null,
              isPartner: false,
              partnerName: 'Nata',
              onSelectMascot: (_) {},
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(MascotCompanionCard), findsOneWidget);
  });
}
