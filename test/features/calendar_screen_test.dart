import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:siklus/domain/cycle_profile.dart';
import 'package:siklus/domain/day_entry.dart';
import 'package:siklus/features/calendar/calendar_screen.dart';
import 'package:siklus/features/log/day_log_screen.dart';
import 'package:siklus/state/providers.dart';
import 'package:siklus/theme/cycle_theme.dart';
import 'package:table_calendar/table_calendar.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  final today = DateTime(2026, 10, 15);
  final sampleProfile = const CycleProfile(
    id: 'p1',
    name: 'Sari',
    partnerName: 'Budi',
    ownerUid: 'u_owner',
    memberUids: ['u_owner', 'u_partner'],
  );

  final sampleEntries = [
    DayEntry(
      date: '2026-10-15',
      flow: FlowLevel.medium,
      energy: Energy.low,
      symptoms: const {Symptom.cramps},
      moods: const {Mood.calm},
      note: 'Minum teh hangat hari ini',
    ),
  ];

  Widget buildCalendar({
    required String uid,
    ThemeData? theme,
    List<DayEntry> entries = const [],
    AsyncValue<List<DayEntry>>? entriesOverride,
  }) {
    final user = MockUser(uid: uid, email: '$uid@siklus.test');
    return ProviderScope(
      overrides: [
        todayProvider.overrideWithValue(today),
        authStateProvider.overrideWith((ref) => Stream.value(user)),
        activeProfileIdProvider.overrideWith((ref) => Stream.value('p1')),
        activeProfileProvider.overrideWith((ref) => Stream.value(sampleProfile)),
        if (entriesOverride != null)
          dayEntriesProvider.overrideWith((ref) => entriesOverride.when(
                data: Stream.value,
                loading: () => const Stream.empty(),
                error: Stream.error,
              ))
        else
          dayEntriesProvider.overrideWith((ref) => Stream.value(entries)),
      ],
      child: MaterialApp(
        theme: theme ?? CycleTheme.lightTheme,
        home: const CalendarScreen(),
      ),
    );
  }

  testWidgets('Owner sees FAB, edit button, selected day chips/note, and tapping a date opens DayLogScreen', (tester) async {
    await tester.pumpWidget(
      buildCalendar(uid: 'u_owner', entries: sampleEntries),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kalender Siklus'), findsOneWidget);
    expect(find.text('Catat hari ini'), findsOneWidget);
    expect(find.byKey(const Key('calendarEditDayBtn')), findsOneWidget);
    expect(find.text('Aliran: Sedang'), findsOneWidget);
    expect(find.text('Energi: Lemas'), findsOneWidget);
    expect(find.text('Kram'), findsOneWidget);
    expect(find.text('Tenang'), findsOneWidget);
    expect(find.text('Minum teh hangat hari ini'), findsOneWidget);

    final editBtn = find.byKey(const Key('calendarEditDayBtn'));
    await tester.ensureVisible(editBtn);
    await tester.pumpAndSettle();
    await tester.tap(editBtn);
    await tester.pumpAndSettle();
    expect(find.byType(DayLogScreen), findsOneWidget);
  });

  testWidgets('Partner is read-only: no FAB, no edit button, tapping date updates detail without opening DayLogScreen', (tester) async {
    await tester.pumpWidget(
      buildCalendar(uid: 'u_partner', entries: sampleEntries),
    );
    await tester.pumpAndSettle();

    expect(find.text('Catat hari ini'), findsNothing);
    expect(find.byKey(const Key('calendarEditDayBtn')), findsNothing);
    expect(find.text('Minum teh hangat hari ini'), findsOneWidget);

    // Tap day 16 in the month grid: selects day 16, does NOT push DayLogScreen
    await tester.tap(find.text('16').first);
    await tester.pumpAndSettle();

    expect(find.byType(DayLogScreen), findsNothing);
    expect(find.text('Belum ada catatan pada tanggal ini.'), findsOneWidget);
  });

  testWidgets('Dark mode sets explicit readable DaysOfWeekStyle and renders cleanly on narrow 320px viewport', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      buildCalendar(
        uid: 'u_owner',
        theme: CycleTheme.darkTheme,
        entries: sampleEntries,
      ),
    );
    await tester.pumpAndSettle();

    final table = tester.widget<TableCalendar<void>>(find.byType(TableCalendar<void>));
    expect(table.daysOfWeekStyle.weekdayStyle.color, isNotNull);
    expect(
      table.daysOfWeekStyle.weekdayStyle.color!.computeLuminance(),
      greaterThan(0.4),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Shows error banner with retry action when dayEntriesProvider errors', (tester) async {
    await tester.pumpWidget(
      buildCalendar(
        uid: 'u_owner',
        entriesOverride: AsyncValue.error(Exception('network'), StackTrace.empty),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat catatan kalender.'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
  });
}
