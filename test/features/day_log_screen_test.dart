import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:siklus/data/day_repository.dart';
import 'package:siklus/domain/day_entry.dart';
import 'package:siklus/domain/labels.dart';
import 'package:siklus/features/log/day_log_screen.dart';
import 'package:siklus/features/log/widgets/category_section.dart';
import 'package:siklus/features/log/widgets/selectable_tile.dart';
import 'package:siklus/state/providers.dart';
import 'package:siklus/theme/cycle_theme.dart';

void main() {
  late FakeFirebaseFirestore db;
  late MockFirebaseAuth auth;

  setUpAll(() => initializeDateFormatting('id_ID'));

  setUp(() async {
    auth = MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'u1', email: 'a@b.co'));
    db = FakeFirebaseFirestore();
    await db.doc('users/u1').set({'activeProfileId': 'p1'});
    await db.doc('profiles/p1').set({
      'ownerUid': 'u1',
      'memberUids': ['u1'],
      'name': 'A',
    });
  });

  /// Layar awal memantau dayEntriesProvider agar data sudah dimuat sebelum DayLogScreen dibuka.
  Future<void> openLog(WidgetTester tester, {required int expectedEntries}) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        firebaseAuthProvider.overrideWithValue(auth),
        firestoreProvider.overrideWithValue(db),
      ],
      child: MaterialApp(
        theme: CycleTheme.lightTheme,
        home: Consumer(builder: (context, ref, _) {
          final n = ref.watch(dayEntriesProvider).valueOrNull?.length;
          return Scaffold(
            body: ElevatedButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => DayLogScreen(date: DateTime(2026, 10, 15)),
              )),
              child: Text('buka ${n ?? '-'}'),
            ),
          );
        }),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('buka $expectedEntries'));
    await tester.pumpAndSettle();
  }

  testWidgets('renders all 7 category sections and saves flow, energy, mood, symptoms, mucus, intimacy, and note',
      (tester) async {
    await openLog(tester, expectedEntries: 0);

    expect(find.text('Catatan 15 Oktober 2026'), findsOneWidget);
    expect(find.byType(CategorySection), findsNWidgets(7));
    expect(find.text('Aliran Darah'), findsOneWidget);
    expect(find.text('Tingkat Energi'), findsOneWidget);
    expect(find.text('Suasana Hati'), findsOneWidget);
    expect(find.text('Gejala Tubuh'), findsOneWidget);
    expect(find.text('Cairan Serviks'), findsOneWidget);
    expect(find.text('Aktivitas Seksual'), findsOneWidget);
    expect(find.text('Catatan Harian'), findsOneWidget);
    expect(find.text(flowLabels[FlowLevel.spotting]!), findsOneWidget);
    expect(find.text(flowLabels[FlowLevel.heavy]!), findsOneWidget);
    expect(find.text(moodLabels[Mood.irritable]!), findsOneWidget);
    expect(find.text(sexualActivityLabels[SexualActivity.none]!), findsOneWidget);

    await tester.tap(find.text('Sedang'));
    await tester.pump();

    await tester.ensureVisible(find.text('Lemas'));
    await tester.tap(find.text('Lemas'));
    await tester.pump();

    await tester.ensureVisible(find.text('Cemas'));
    await tester.tap(find.text('Cemas'));
    await tester.pump();

    await tester.ensureVisible(find.text('Kram'));
    await tester.tap(find.text('Kram'));
    await tester.pump();

    await tester.ensureVisible(find.text('Bening & Licin'));
    await tester.tap(find.text('Bening & Licin'));
    await tester.pump();

    await tester.ensureVisible(find.text('Dengan Pengaman'));
    await tester.tap(find.text('Dengan Pengaman'));
    await tester.pump();

    await tester.ensureVisible(find.byKey(const Key('note')));
    await tester.enterText(find.byKey(const Key('note')), 'perut sakit');
    await tester.pump();

    await tester.tap(find.text('Simpan Catatan'));
    await tester.pumpAndSettle();

    final data = (await db.doc('profiles/p1/days/2026-10-15').get()).data()!;
    expect(data['flow'], 'medium');
    expect(data['energy'], 'low');
    expect(data['moods'], ['anxious']);
    expect(data['symptoms'], ['cramps']);
    expect(data['cervicalMucus'], 'eggWhite');
    expect(data['sexualActivity'], 'protected');
    expect(data['note'], 'perut sakit');
    expect(data['updatedBy'], 'u1');
    expect(find.text('buka 1'), findsOneWidget);
  });

  testWidgets('prefills existing entry and tapping a selected tile clears it', (tester) async {
    await db.doc('profiles/p1/days/2026-10-15').set({
      'date': '2026-10-15',
      'flow': 'heavy',
      'symptoms': <String>[],
      'moods': <String>[],
      'energy': null,
      'cervicalMucus': null,
      'sexualActivity': null,
      'note': '',
      'updatedBy': 'u1',
    });
    await openLog(tester, expectedEntries: 1);

    final heavyTile = tester.widget<SelectableTile>(
      find.widgetWithText(SelectableTile, 'Berat'),
    );
    expect(heavyTile.selected, isTrue);

    await tester.tap(find.text('Berat'));
    await tester.pump();
    await tester.tap(find.text('Simpan Catatan'));
    await tester.pumpAndSettle();

    expect((await db.doc('profiles/p1/days/2026-10-15').get()).exists, isFalse);
  });

  testWidgets('rejects note exceeding 2000 runes with SnackBar without popping', (tester) async {
    await openLog(tester, expectedEntries: 0);

    // 300 ZWJ family emojis = 300 grapheme clusters (passes TextField maxLength: 2000)
    // but 300 * 7 = 2100 runes (> 2000).
    final longEmojiNote = '👨‍👩‍👧‍👦' * 300;
    await tester.ensureVisible(find.byKey(const Key('note')));
    await tester.enterText(find.byKey(const Key('note')), longEmojiNote);
    await tester.pump();

    await tester.tap(find.text('Simpan Catatan'));
    await tester.pump();

    expect(find.text('Catatan maksimal 2000 karakter.'), findsOneWidget);
    expect(find.byType(DayLogScreen), findsOneWidget);
    expect((await db.doc('profiles/p1/days/2026-10-15').get()).exists, isFalse);
  });

  testWidgets('shows error SnackBar when saveDay fails after pop', (tester) async {
    final failingRepo = _FailingDayRepository(db);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        firebaseAuthProvider.overrideWithValue(auth),
        firestoreProvider.overrideWithValue(db),
        dayRepositoryProvider.overrideWithValue(failingRepo),
      ],
      child: MaterialApp(
        theme: CycleTheme.lightTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => DayLogScreen(date: DateTime(2026, 10, 15)),
              )),
              child: const Text('buka'),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sedang'));
    await tester.pump();
    await tester.tap(find.text('Simpan Catatan'));
    await tester.pumpAndSettle();

    expect(find.byType(DayLogScreen), findsNothing);
    expect(find.text('Gagal menyimpan catatan harian. Coba lagi.'), findsOneWidget);
  });


  testWidgets('preserves selfCareCompleted when editing other fields', (tester) async {
    await db.doc('profiles/p1/days/2026-10-15').set({
      'date': '2026-10-15',
      'flow': 'light',
      'symptoms': <String>[],
      'moods': <String>[],
      'energy': null,
      'cervicalMucus': null,
      'sexualActivity': null,
      'selfCareCompleted': ['water_hydration', 'warm_compress'],
      'note': '',
      'updatedBy': 'u1',
    });
    await openLog(tester, expectedEntries: 1);

    await tester.ensureVisible(find.text('Sedang'));
    await tester.tap(find.text('Sedang'));
    await tester.pump();
    await tester.tap(find.text('Simpan Catatan'));
    await tester.pumpAndSettle();

    final data = (await db.doc('profiles/p1/days/2026-10-15').get()).data()!;
    expect(data['flow'], 'medium');
    expect(data['selfCareCompleted'], containsAll(['water_hydration', 'warm_compress']));
  });
}

class _FailingDayRepository extends DayRepository {
  _FailingDayRepository(super.db);

  @override
  Future<void> saveDay({
    required String profileId,
    required String uid,
    required DayEntry entry,
  }) =>
      Future<void>.error(Exception('save failed'));
}
