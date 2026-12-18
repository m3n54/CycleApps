import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/data/profile_repository.dart';
import 'package:siklus/domain/cycle_profile.dart';
import 'package:siklus/features/couple/widgets/care_sticker_tray.dart';
import 'package:siklus/features/couple/widgets/couple_profile_edit_dialog.dart';
import 'package:siklus/features/couple/widgets/invite_join_dialogs.dart';
import 'package:siklus/features/couple/widgets/love_header_badge.dart';
import 'package:siklus/state/providers.dart';
import 'package:siklus/theme/cycle_theme.dart';

void main() {
  group('Review Finding 1: ProfileRepository.updateCoupleMetadata', () {
    late FakeFirebaseFirestore db;
    late ProfileRepository repo;

    setUp(() async {
      db = FakeFirebaseFirestore();
      repo = ProfileRepository(db);
      await db.doc('profiles/p1').set({
        'name': 'Nata',
        'partnerName': 'Menza',
        'ownerUid': 'u1',
        'memberUids': ['u1', 'u2'],
      });
    });

    test('returns early without modifying firestore when updates map is empty', () async {
      await repo.updateCoupleMetadata(profileId: 'p1');

      final doc = await db.doc('profiles/p1').get();
      expect(doc.data()?['partnerName'], 'Menza');
      expect(doc.data()?['anniversaryDate'], isNull);
    });

    test('updates name, partnerName, and anniversaryDate when provided', () async {
      await repo.updateCoupleMetadata(
        profileId: 'p1',
        name: 'Nata Baru',
        partnerName: 'Menza Sayang',
        anniversaryDate: DateTime(2023, 11, 20),
      );

      final doc = await db.doc('profiles/p1').get();
      expect(doc.data()?['name'], 'Nata Baru');
      expect(doc.data()?['partnerName'], 'Menza Sayang');
      expect(doc.data()?['anniversaryDate'], '2023-11-20');
    });
  });

  group('Review Finding 2: LoveHeaderBadge metadata dialog and controller disposal', () {
    late FakeFirebaseFirestore db;

    setUp(() async {
      db = FakeFirebaseFirestore();
      await db.doc('profiles/p1').set({
        'name': 'Nata',
        'partnerName': 'Menza',
        'ownerUid': 'u1',
        'memberUids': ['u1', 'u2'],
      });
    });

    testWidgets('shows "Nama Panggilan Pasangan" when viewing as owner', (tester) async {
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'u1', email: 'owner@test.com'),
      );

      const profile = CycleProfile(
        id: 'p1',
        name: 'Nata',
        partnerName: 'Menza',
        ownerUid: 'u1',
        memberUids: ['u1', 'u2'],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            todayProvider.overrideWithValue(DateTime(2026, 10, 29)),
            firebaseAuthProvider.overrideWithValue(auth),
            firestoreProvider.overrideWithValue(db),
          ],
          child: MaterialApp(
            theme: CycleTheme.lightTheme,
            home: const Scaffold(
              body: LoveHeaderBadge(profile: profile),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('editCoupleMetadataBtn')));
      await tester.pumpAndSettle();

      expect(find.text('Nama Panggilan Pasangan'), findsOneWidget);
      expect(find.text('Nama Panggilan Kamu'), findsNothing);

      // Dismiss dialog to ensure controller is cleanly disposed via finally block
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
    });

    testWidgets('shows "Nama Panggilan Kamu" when viewing as non-owner (partner)', (tester) async {
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'u2', email: 'partner@test.com'),
      );

      const profile = CycleProfile(
        id: 'p1',
        name: 'Nata',
        partnerName: 'Menza',
        ownerUid: 'u1',
        memberUids: ['u1', 'u2'],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            todayProvider.overrideWithValue(DateTime(2026, 10, 29)),
            firebaseAuthProvider.overrideWithValue(auth),
            firestoreProvider.overrideWithValue(db),
          ],
          child: MaterialApp(
            theme: CycleTheme.lightTheme,
            home: const Scaffold(
              body: LoveHeaderBadge(profile: profile),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('editCoupleMetadataBtn')));
      await tester.pumpAndSettle();

      expect(find.text('Nama Panggilan Kamu'), findsOneWidget);
      expect(find.text('Nama Panggilan Pasangan'), findsNothing);

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
    });
  });

  group('Review Finding 3: CareStickerTray senderName fallback resolution', () {
    late FakeFirebaseFirestore db;

    setUp(() async {
      db = FakeFirebaseFirestore();
      await db.doc('profiles/p1').set({
        'name': 'Nata',
        'partnerName': 'Menza',
        'ownerUid': 'u1',
        'memberUids': ['u1', 'u2'],
      });
    });

    testWidgets('uses partnerName as senderName when non-owner has empty displayName', (tester) async {
      final user = MockUser(uid: 'u2', email: 'partner@test.com');
      final auth = MockFirebaseAuth(signedIn: true, mockUser: user);

      const profile = CycleProfile(
        id: 'p1',
        name: 'Nata',
        partnerName: 'Menza',
        ownerUid: 'u1',
        memberUids: ['u1', 'u2'],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            todayProvider.overrideWithValue(DateTime(2026, 10, 29)),
            firebaseAuthProvider.overrideWithValue(auth),
            authStateProvider.overrideWith((ref) => Stream.value(user)),
            firestoreProvider.overrideWithValue(db),
          ],
          child: MaterialApp(
            theme: CycleTheme.lightTheme,
            home: const Scaffold(
              body: SingleChildScrollView(
                child: CareStickerTray(profile: profile),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Test _sendStandaloneNote
      await tester.enterText(
        find.byKey(const Key('quickLoveNoteInput')),
        'Pesan cinta dari Menza',
      );
      await tester.tap(find.byKey(const Key('sendQuickNoteBtn')));
      await tester.pumpAndSettle();

      final interactions = await db.collection('profiles/p1/interactions').get();
      expect(interactions.docs.length, 1);
      final data = interactions.docs.first.data();
      expect(data['senderName'], 'Menza');
      expect(data['senderUid'], 'u2');
      expect(data['text'], 'Pesan cinta dari Menza');

      // Test _sendSticker
      await tester.tap(find.textContaining('Peluk Erat'));
      await tester.pumpAndSettle();

      final updatedInteractions = await db.collection('profiles/p1/interactions').get();
      expect(updatedInteractions.docs.length, 2);
      final stickerDoc = updatedInteractions.docs.last.data();
      expect(stickerDoc['senderName'], 'Menza');
    });

    testWidgets('falls back to "Pasangan" when non-owner has empty displayName and empty partnerName', (tester) async {
      final user = MockUser(uid: 'u2', email: 'partner@test.com');
      final auth = MockFirebaseAuth(signedIn: true, mockUser: user);

      const profile = CycleProfile(
        id: 'p1',
        name: 'Nata',
        partnerName: '', // empty partnerName
        ownerUid: 'u1',
        memberUids: ['u1', 'u2'],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            todayProvider.overrideWithValue(DateTime(2026, 10, 29)),
            firebaseAuthProvider.overrideWithValue(auth),
            authStateProvider.overrideWith((ref) => Stream.value(user)),
            firestoreProvider.overrideWithValue(db),
          ],
          child: MaterialApp(
            theme: CycleTheme.lightTheme,
            home: const Scaffold(
              body: SingleChildScrollView(
                child: CareStickerTray(profile: profile),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('quickLoveNoteInput')),
        'Pesan cinta anonim',
      );
      await tester.tap(find.byKey(const Key('sendQuickNoteBtn')));
      await tester.pumpAndSettle();

      final interactions = await db.collection('profiles/p1/interactions').get();
      expect(interactions.docs.first.data()['senderName'], 'Pasangan');
    });
  });

  group('Task 3: Unicode helpers, CycleProfile display name helpers, and JoinCoupleDialog disposal', () {
    bool hasLoneSurrogate(String s) {
      final units = s.codeUnits;
      for (var i = 0; i < units.length; i++) {
        final u = units[i];
        if (u >= 0xD800 && u <= 0xDBFF) {
          if (i + 1 >= units.length || units[i + 1] < 0xDC00 || units[i + 1] > 0xDFFF) {
            return true;
          }
          i++;
        } else if (u >= 0xDC00 && u <= 0xDFFF) {
          return true;
        }
      }
      return false;
    }

    test('firstGraphemeOrRune and truncateRunes preserve UTF-16 surrogate pairs', () {
      expect(firstGraphemeOrRune('  🌸 Nata', fallback: 'P'), '🌸');
      expect(firstGraphemeOrRune('💙 Menza', fallback: 'K'), '💙');
      expect(firstGraphemeOrRune('   ', fallback: 'P'), 'P');
      expect(firstGraphemeOrRune('', fallback: 'A'), 'A');
      expect(hasLoneSurrogate(firstGraphemeOrRune('🌸 Nata')), isFalse);

      final fifteenEmojis = '💖' * 15;
      final truncatedEmojis = truncateRunes(fifteenEmojis, 14);
      expect(truncatedEmojis, '${'💖' * 14}…');
      expect(hasLoneSurrogate(truncatedEmojis), isFalse);

      const boundary = '1234567890123💖!';
      final truncatedBoundary = truncateRunes(boundary, 14);
      expect(truncatedBoundary, '1234567890123💖…');
      expect(hasLoneSurrogate(truncatedBoundary), isFalse);
      expect(truncatedBoundary.contains('\uFFFD'), isFalse);

      expect(truncateRunes('Pendek', 14), 'Pendek');
    });

    test('CycleProfile display/partner/sender helpers resolve names consistently', () {
      const profile = CycleProfile(
        id: 'p1',
        name: '  Nata  ',
        partnerName: '  Menza  ',
        ownerUid: 'u1',
        memberUids: ['u1', 'u2'],
      );

      expect(profile.displayNameForUser('u1'), 'Nata');
      expect(profile.displayNameForUser('u2'), 'Menza');
      expect(profile.partnerDisplayNameForUser('u1'), 'Menza');
      expect(profile.partnerDisplayNameForUser('u2'), 'Nata');
      expect(profile.senderDisplayName(uid: 'u1', authDisplayName: 'Auth Owner'), 'Auth Owner');
      expect(profile.senderDisplayName(uid: 'u2', authDisplayName: ''), 'Menza');

      const blankProfile = CycleProfile(
        id: 'p2',
        name: '',
        partnerName: '   ',
        ownerUid: 'u1',
        memberUids: ['u1', 'u2'],
      );
      expect(blankProfile.displayNameForUser('u2'), 'Kamu');
      expect(blankProfile.partnerDisplayNameForUser('u1'), 'Pasangan');
      expect(blankProfile.senderDisplayName(uid: 'u2', authDisplayName: null), 'Pasangan');
    });

    testWidgets('JoinCoupleDialog disposes TextEditingController on cancel and submit', (tester) async {
      final db = FakeFirebaseFirestore();
      await db.doc('profiles/p2').set({
        'ownerUid': 'u2',
        'memberUids': ['u2'],
        'name': 'Nata',
      });
      await db.doc('invites/OK1234').set({
        'profileId': 'p2',
        'createdBy': 'u2',
        'expiresAt': DateTime.now().add(const Duration(hours: 12)),
        'usedBy': null,
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firestoreProvider.overrideWithValue(db),
          ],
          child: MaterialApp(
            theme: CycleTheme.lightTheme,
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) => ElevatedButton(
                  onPressed: () => JoinCoupleDialog.show(context, ref, uid: 'u1'),
                  child: const Text('Open Join'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Cancel flow
      await tester.tap(find.text('Open Join'));
      await tester.pumpAndSettle();
      final cancelController =
          tester.widget<TextField>(find.byKey(const Key('joinCodeInput'))).controller!;
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(() => cancelController.addListener(() {}), throwsFlutterError);

      // Submit flow (including JoinException then success)
      await tester.tap(find.text('Open Join'));
      await tester.pumpAndSettle();
      final submitController =
          tester.widget<TextField>(find.byKey(const Key('joinCodeInput'))).controller!;
      await tester.enterText(find.byKey(const Key('joinCodeInput')), 'BAD999');
      await tester.tap(find.byKey(const Key('submitJoinCodeBtn')));
      await tester.pumpAndSettle();
      expect(find.text('Kode undangan tidak ditemukan.'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('joinCodeInput')), 'OK1234');
      await tester.tap(find.byKey(const Key('submitJoinCodeBtn')));
      await tester.pumpAndSettle();
      expect(() => submitController.addListener(() {}), throwsFlutterError);
      expect(tester.takeException(), isNull);
    });
  });

  group('Final Review Fixes: Partner CoupleProfileEditDialog & CareStickerTray maxLength', () {
    testWidgets('partner sees disabled profileNameInput, can update partnerName & anniversaryDate, and omits name from Firestore write', (tester) async {
      final db = FakeFirebaseFirestore();
      await db.doc('profiles/p1').set({
        'name': 'Nama Server',
        'partnerName': 'Menza',
        'ownerUid': 'u1',
        'memberUids': ['u1', 'u2'],
      });

      final partnerUser = MockUser(uid: 'u2', email: 'partner@test.com');
      final auth = MockFirebaseAuth(signedIn: true, mockUser: partnerUser);

      // Use empty local name to also verify partner save is not blocked by owner-name validation
      // and does not overwrite 'Nama Server' in Firestore.
      const profile = CycleProfile(
        id: 'p1',
        name: '',
        partnerName: 'Menza',
        ownerUid: 'u1',
        memberUids: ['u1', 'u2'],
      );

      String? capturedName = 'UNSET';
      String? capturedPartnerName;
      DateTime? capturedAnniversary;
      final spyRepo = _SpyCoupleMetadataRepo(
        db,
        onUpdate: ({
          required String profileId,
          String? name,
          String? partnerName,
          DateTime? anniversaryDate,
        }) {
          capturedName = name;
          capturedPartnerName = partnerName;
          capturedAnniversary = anniversaryDate;
        },
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            todayProvider.overrideWithValue(DateTime(2026, 10, 29)),
            firebaseAuthProvider.overrideWithValue(auth),
            authStateProvider.overrideWith((ref) => Stream.value(partnerUser)),
            profileRepositoryProvider.overrideWithValue(spyRepo),
          ],
          child: MaterialApp(
            theme: CycleTheme.lightTheme,
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => CoupleProfileEditDialog.show(context, profile),
                  child: const Text('Open Edit'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Edit'));
      await tester.pumpAndSettle();

      final profileNameField = tester.widget<TextField>(
        find.byKey(const Key('profileNameInput')),
      );
      final partnerNameField = tester.widget<TextField>(
        find.byKey(const Key('partnerNameInput')),
      );
      expect(profileNameField.enabled, isFalse);
      expect(partnerNameField.enabled, isNot(isFalse));

      await tester.enterText(
        find.byKey(const Key('partnerNameInput')),
        'Menza Baru',
      );
      await tester.tap(find.byKey(const Key('pickAnniversaryDateBtn')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('saveCoupleMetadataBtn')));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(CoupleProfileEditDialog), findsNothing);
      expect(capturedName, isNull);
      expect(capturedPartnerName, 'Menza Baru');
      expect(capturedAnniversary, DateTime(2026, 10, 29));

      final doc = await db.doc('profiles/p1').get();
      expect(doc.data()?['name'], 'Nama Server');
      expect(doc.data()?['partnerName'], 'Menza Baru');
      expect(doc.data()?['anniversaryDate'], '2026-10-29');
    });

    testWidgets('CareStickerTray enforces maxLength 500 with hidden counter on quickLoveNoteInput', (tester) async {
      final user = MockUser(uid: 'u1', email: 'owner@test.com');
      final auth = MockFirebaseAuth(signedIn: true, mockUser: user);
      const profile = CycleProfile(
        id: 'p1',
        name: 'Nata',
        partnerName: 'Menza',
        ownerUid: 'u1',
        memberUids: ['u1', 'u2'],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseAuthProvider.overrideWithValue(auth),
            authStateProvider.overrideWith((ref) => Stream.value(user)),
            firestoreProvider.overrideWithValue(FakeFirebaseFirestore()),
          ],
          child: MaterialApp(
            theme: CycleTheme.lightTheme,
            home: const Scaffold(
              body: SingleChildScrollView(
                child: CareStickerTray(profile: profile),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final noteField = tester.widget<TextField>(
        find.byKey(const Key('quickLoveNoteInput')),
      );
      expect(noteField.maxLength, 500);
      expect(noteField.decoration?.counterText, '');
    });
  });
}

class _SpyCoupleMetadataRepo extends ProfileRepository {
  _SpyCoupleMetadataRepo(super.db, {required this.onUpdate});

  final void Function({
    required String profileId,
    String? name,
    String? partnerName,
    DateTime? anniversaryDate,
  }) onUpdate;

  @override
  Future<void> updateCoupleMetadata({
    required String profileId,
    String? name,
    String? partnerName,
    DateTime? anniversaryDate,
  }) {
    onUpdate(
      profileId: profileId,
      name: name,
      partnerName: partnerName,
      anniversaryDate: anniversaryDate,
    );
    return super.updateCoupleMetadata(
      profileId: profileId,
      name: name,
      partnerName: partnerName,
      anniversaryDate: anniversaryDate,
    );
  }
}
