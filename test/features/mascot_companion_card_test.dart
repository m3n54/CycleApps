import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/domain/avatar_config.dart';
import 'package:siklus/domain/cycle_mascot.dart';
import 'package:siklus/domain/cycle_phase.dart';
import 'package:siklus/domain/day_entry.dart';
import 'package:siklus/features/common/widgets/clay_avatar/clay_avatar_view.dart';
import 'package:siklus/features/home/widgets/mascot_companion_card.dart';
import 'package:siklus/theme/cycle_theme.dart';

void main() {
  testWidgets(
      'MascotCompanionCard renders ClayAvatarView, cycles bubble quote on tap, and triggers onCustomize',
      (tester) async {
    var customizeTapped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: CycleTheme.lightTheme,
        home: Scaffold(
          body: MascotCompanionCard(
            character: MascotCharacter.peachBob,
            avatarConfig: AvatarConfig.fromFemalePreset(MascotCharacter.peachBob),
            phase: CyclePhase.menstrual,
            todayEntry: null,
            isPartner: false,
            partnerName: 'Nata',
            onCustomize: () => customizeTapped = true,
          ),
        ),
      ),
    );

    expect(find.byType(ClayAvatarView), findsOneWidget);
    expect(find.textContaining('Mika • Mode Istirahat'), findsOneWidget);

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

    expect(customizeTapped, isTrue);
  });

  testWidgets(
      'MascotCompanionCard displays custom mascot name and voiceStyle quotes',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: CycleTheme.lightTheme,
        home: Scaffold(
          body: MascotCompanionCard(
            character: MascotCharacter.lilacWave,
            avatarConfig: AvatarConfig.fromFemalePreset(MascotCharacter.lilacWave),
            customMascotName: 'Mochi Cantik',
            voiceStyle: MascotVoiceStyle.cheerfulBright,
            phase: CyclePhase.follicular,
            todayEntry: null,
            isPartner: false,
            partnerName: 'Nata',
            onCustomize: () {},
          ),
        ),
      ),
    );

    expect(find.byType(ClayAvatarView), findsOneWidget);
    expect(find.textContaining('Mochi Cantik • Mode Ceria'), findsOneWidget);

    final quotes = CycleMascotAdvisor.bubbleMessages(
      character: MascotCharacter.lilacWave,
      state: MascotMoodState.sparklingHappy,
      isPartner: false,
      partnerName: 'Nata',
      customMascotName: 'Mochi Cantik',
      voiceStyle: MascotVoiceStyle.cheerfulBright,
    );
    expect(find.text(quotes[0]), findsOneWidget);
  });

  testWidgets('MascotCompanionCard renders in dark theme and supports partner mode',
      (tester) async {
    MascotCharacter? selected;

    await tester.pumpWidget(
      MaterialApp(
        theme: CycleTheme.darkTheme,
        home: Scaffold(
          body: MascotCompanionCard(
            character: MascotCharacter.sunnyBlonde,
            voiceStyle: MascotVoiceStyle.calmWarm,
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

    expect(find.byType(ClayAvatarView), findsOneWidget);
    expect(find.text('Ketuk avatar untuk sapaan lain 💬'), findsOneWidget);
    expect(find.textContaining('Chloe • Mode Manja'), findsOneWidget);

    final quotes = CycleMascotAdvisor.bubbleMessages(
      character: MascotCharacter.sunnyBlonde,
      state: MascotMoodState.cravingPouty,
      isPartner: true,
      partnerName: 'Siti',
      voiceStyle: MascotVoiceStyle.calmWarm,
    );
    expect(find.text(quotes[0]), findsOneWidget);

    await tester.tap(find.byKey(const Key('changeMascotButton')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('mascot_option_twinBraids')), findsOneWidget);
    await tester.tap(find.byKey(const Key('mascot_option_twinBraids')));
    await tester.pumpAndSettle();

    expect(selected, MascotCharacter.twinBraids);
  });

  testWidgets(
      'MascotCompanionCard renders without overflow on 320px mobile viewport with 24-char custom name',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: CycleTheme.lightTheme,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: MascotCompanionCard(
              character: MascotCharacter.peachBob,
              customMascotName: 'NamaMaskotPanjangDuaEmpat',
              phase: CyclePhase.menstrual,
              todayEntry: null,
              isPartner: false,
              partnerName: 'Nata',
              onCustomize: () {},
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(MascotCompanionCard), findsOneWidget);
    expect(find.byType(ClayAvatarView), findsOneWidget);
  });
}
