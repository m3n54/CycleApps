import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:siklus/domain/cycle_predictor.dart';
import 'package:siklus/domain/date_key.dart';
import 'package:siklus/domain/day_entry.dart';
import 'package:siklus/features/calendar/calendar_screen.dart';
import 'package:siklus/features/calendar/day_marker.dart';
import 'package:siklus/features/calendar/prediction_summary.dart';
import 'package:siklus/features/log/day_log_screen.dart';
import 'package:siklus/state/providers.dart';
import 'package:siklus/theme/cycle_theme.dart';
import 'package:table_calendar/table_calendar.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  final entries = [
    for (var i = 0; i < 3; i++) DayEntry(date: dateKey(DateTime(2026, 1, 1 + i)), flow: FlowLevel.medium),
    const DayEntry(date: '2026-01-05', flow: FlowLevel.spotting),
    const DayEntry(date: '2026-01-07', moods: {Mood.sad}),
  ];
  final byDate = {for (final e in entries) e.date: e};
  final prediction = CyclePredictor.predict(entries: entries, today: DateTime(2026, 1, 10));

  test('markerFor follows priority', () {
    expect(markerFor(DateTime(2026, 1, 2), byDate, prediction), DayMarker.period);
    expect(markerFor(DateTime(2026, 1, 5), byDate, prediction), DayMarker.spotting);
    expect(markerFor(DateTime(2026, 1, 7), byDate, prediction), DayMarker.logged);
    expect(markerFor(DateTime(2026, 1, 15), byDate, prediction), DayMarker.ovulation);
    expect(markerFor(DateTime(2026, 1, 12), byDate, prediction), DayMarker.fertile);
    expect(markerFor(DateTime(2026, 1, 29), byDate, prediction), DayMarker.predictedPeriod);
    expect(markerFor(DateTime(2026, 1, 22), byDate, prediction), DayMarker.none);
  });

  test('predictionSummary covers all states', () {
    final empty = CyclePredictor.predict(entries: const [], today: DateTime(2026, 1, 1));
    expect(predictionSummary(empty, DateTime(2026, 1, 1)), 'Catat haid pertama untuk melihat prediksi.');
    expect(predictionSummary(prediction, DateTime(2026, 1, 19)), 'Haid berikutnya dalam 10 hari');
    expect(predictionSummary(prediction, DateTime(2026, 1, 29)), 'Haid diperkirakan mulai hari ini');
    expect(predictionSummary(prediction, DateTime(2026, 2, 2)), 'Haid terlambat 4 hari');
  });

  Future<FakeFirebaseFirestore> seedCalendarDb(String activeUid) async {
    final db = FakeFirebaseFirestore();
    await db.doc('users/$activeUid').set({'activeProfileId': 'p1'});
    await db.doc('profiles/p1').set({
      'ownerUid': 'alice',
      'memberUids': ['alice', 'bob'],
      'name': 'Alice',
    });
    await db.doc('profiles/p1/days/2026-01-12').set({
      'date': '2026-01-12',
      'flow': null,
      'symptoms': <String>[],
      'moods': <String>[],
      'note': 'Catatan hari kedua belas',
      'updatedBy': 'alice',
    });
    return db;
  }

  Widget buildCalendarApp(FakeFirebaseFirestore db, String uid) {
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: uid, email: '$uid@example.com'),
    );
    return ProviderScope(
      overrides: [
        firebaseAuthProvider.overrideWithValue(auth),
        firestoreProvider.overrideWithValue(db),
        todayProvider.overrideWithValue(DateTime(2026, 1, 10)),
      ],
      child: MaterialApp(
        theme: CycleTheme.lightTheme,
        home: const CalendarScreen(),
      ),
    );
  }

  testWidgets('partner has read-only CalendarScreen without edit controls', (tester) async {
    final db = await seedCalendarDb('bob');
    await tester.pumpWidget(buildCalendarApp(db, 'bob'));
    await tester.pumpAndSettle();

    expect(find.text('Catat / Edit'), findsNothing);
    expect(find.text('Catat hari ini'), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);

    final day12 = find.descendant(
      of: find.byType(TableCalendar<void>),
      matching: find.text('12'),
    );
    await tester.ensureVisible(day12);
    await tester.tap(day12);
    await tester.pumpAndSettle();

    expect(find.byType(DayLogScreen), findsNothing);
    expect(find.text('Catatan hari kedua belas'), findsOneWidget);
  });

  testWidgets('owner sees edit controls and can open DayLogScreen from CalendarScreen', (tester) async {
    final db = await seedCalendarDb('alice');
    await tester.pumpWidget(buildCalendarApp(db, 'alice'));
    await tester.pumpAndSettle();

    expect(find.text('Catat / Edit'), findsOneWidget);
    expect(find.text('Catat hari ini'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);

    final day12 = find.descendant(
      of: find.byType(TableCalendar<void>),
      matching: find.text('12'),
    );
    await tester.ensureVisible(day12);
    await tester.tap(day12);
    await tester.pumpAndSettle();

    expect(find.byType(DayLogScreen), findsOneWidget);
  });
}
