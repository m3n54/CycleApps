import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/features/common/widgets/cycle_logo.dart';
import 'package:siklus/features/onboarding/onboarding_screen.dart';
import 'package:siklus/state/providers.dart';

void main() {
  late MockFirebaseAuth auth;
  late FakeFirebaseFirestore db;

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        firebaseAuthProvider.overrideWithValue(auth),
        firestoreProvider.overrideWithValue(db),
      ],
      child: const MaterialApp(home: OnboardingScreen()),
    ));
    await tester.pumpAndSettle();
  }

  setUp(() {
    auth = MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'u1', email: 'a@b.co'));
    db = FakeFirebaseFirestore();
  });

  testWidgets('renders Siklus onboarding header, logo, and role cards', (tester) async {
    await pump(tester);
    expect(find.byType(CycleLogo), findsOneWidget);
    expect(find.text('Selamat Datang di Siklus'), findsOneWidget);
    expect(find.text('Pilih bagaimana Anda ingin menggunakan aplikasi'), findsOneWidget);
    expect(find.text('Saya yang Mencatat Siklus'), findsOneWidget);
    expect(find.text('Saya Diundang Pasangan'), findsOneWidget);
    expect(find.text('Buat Profil & Mulai'), findsOneWidget);
    expect(find.text('Gabung'), findsOneWidget);
  });

  testWidgets('creating a profile sets activeProfileId', (tester) async {
    await pump(tester);
    await tester.enterText(find.byKey(const Key('profileName')), 'Sari');
    final createBtn = find.text('Buat Profil & Mulai');
    await tester.ensureVisible(createBtn);
    await tester.tap(createBtn);
    await tester.pumpAndSettle();
    final user = await db.doc('users/u1').get();
    final profileId = user.data()!['activeProfileId'] as String;
    final profile = await db.doc('profiles/$profileId').get();
    expect(profile.data()!['name'], 'Sari');
  });

  testWidgets('empty name shows a message', (tester) async {
    await pump(tester);
    final createBtn = find.text('Buat Profil & Mulai');
    await tester.ensureVisible(createBtn);
    await tester.tap(createBtn);
    await tester.pump();
    expect(find.text('Isi nama profil.'), findsOneWidget);
  });

  testWidgets('joining with a valid code adds the user', (tester) async {
    await db.doc('profiles/p1').set({'ownerUid': 'alice', 'memberUids': ['alice'], 'name': 'A'});
    await db.doc('invites/ABC234').set({
      'profileId': 'p1',
      'createdBy': 'alice',
      'expiresAt': Timestamp.fromDate(DateTime.now().add(const Duration(hours: 1))),
    });
    await pump(tester);
    final joinBtn = find.text('Gabung');
    await tester.ensureVisible(joinBtn);
    await tester.enterText(find.byKey(const Key('inviteCode')), 'abc 234');
    await tester.tap(joinBtn);
    await tester.pumpAndSettle();
    final profile = await db.doc('profiles/p1').get();
    expect(profile.data()!['memberUids'], ['alice', 'u1']);
  });

  testWidgets('unknown code shows the JoinException message', (tester) async {
    await pump(tester);
    final joinBtn = find.text('Gabung');
    await tester.ensureVisible(joinBtn);
    await tester.enterText(find.byKey(const Key('inviteCode')), 'ZZZZZZ');
    await tester.tap(joinBtn);
    await tester.pumpAndSettle();
    expect(find.text('Kode undangan tidak ditemukan.'), findsOneWidget);
  });

  testWidgets('onboarding provides sign-out escape path', (tester) async {
    await pump(tester);
    final signOutBtn = find.byKey(const Key('onboardingSignOutBtn'));
    await tester.scrollUntilVisible(
      signOutBtn,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(signOutBtn);
    await tester.pumpAndSettle();
    expect(auth.currentUser, isNull);
  });
}
