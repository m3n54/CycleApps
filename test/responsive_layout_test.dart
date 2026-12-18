import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:siklus/domain/cycle_profile.dart';
import 'package:siklus/domain/day_entry.dart';
import 'package:siklus/features/calendar/calendar_screen.dart';
import 'package:siklus/features/common/widgets/responsive_bounds.dart';
import 'package:siklus/features/home/home_screen.dart';
import 'package:siklus/features/insights/insights_screen.dart';
import 'package:siklus/features/settings/settings_screen.dart';
import 'package:siklus/state/providers.dart';
import 'package:siklus/theme/cycle_theme.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  Widget wrapWithNarrowViewport(
    WidgetTester tester,
    Widget child, {
    double width = 100,
  }) {
    tester.view.physicalSize = Size(width, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    return ProviderScope(
      overrides: [
        todayProvider.overrideWithValue(DateTime(2026, 10, 16)),
        activeProfileProvider.overrideWith(
          (_) => Stream.value(
            const CycleProfile(
              id: 'p1',
              ownerUid: 'u1',
              memberUids: ['u1'],
              name: 'Nata',
              defaultCycleLength: 28,
              defaultPeriodLength: 5,
            ),
          ),
        ),
        dayEntriesProvider.overrideWith(
          (_) => Stream.value([
            const DayEntry(
              date: '2026-10-16',
              flow: FlowLevel.medium,
              symptoms: {Symptom.cramps, Symptom.headache},
              moods: {Mood.happy, Mood.calm},
              energy: Energy.medium,
              cervicalMucus: CervicalMucus.creamy,
              sexualActivity: SexualActivity.protected,
              note: 'Catatan hari ini',
            ),
          ]),
        ),
      ],
      child: MaterialApp(
        theme: CycleTheme.lightTheme,
        builder: (context, appChild) => ResponsiveBounds(
          child: appChild ?? const SizedBox.shrink(),
        ),
        home: child,
      ),
    );
  }

  testWidgets('SettingsScreen does not throw ListTile width or overflow error on narrow viewport',
      (tester) async {
    await tester.pumpWidget(wrapWithNarrowViewport(tester, const SettingsScreen(), width: 90));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('HomeScreen does not overflow on narrow viewport', (tester) async {
    await tester.pumpWidget(wrapWithNarrowViewport(tester, const HomeScreen(), width: 100));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('InsightsScreen does not overflow on narrow viewport', (tester) async {
    await tester.pumpWidget(wrapWithNarrowViewport(tester, const InsightsScreen(), width: 120));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(InsightsScreen), findsOneWidget);
  });

  testWidgets('CalendarScreen does not overflow on narrow viewport', (tester) async {
    await tester.pumpWidget(wrapWithNarrowViewport(tester, const CalendarScreen(), width: 100));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(CalendarScreen), findsOneWidget);
  });
}
