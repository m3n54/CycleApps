import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/features/settings/settings_screen.dart';
import 'package:siklus/state/providers.dart';

void main() {
  late FakeFirebaseFirestore db;
  late MockFirebaseAuth auth;

  setUp(() async {
    db = FakeFirebaseFirestore();
    auth = MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'u1', email: 'a@b.co'));
    await db.doc('users/u1').set({'activeProfileId': 'p1'});
    await db.doc('profiles/p1').set({'ownerUid': 'u1', 'memberUids': ['u1', 'u2'], 'name': 'Sari'});
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        firebaseAuthProvider.overrideWithValue(auth),
        firestoreProvider.overrideWithValue(db),
      ],
      child: const MaterialApp(home: Scaffold(body: SettingsScreen())),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('shows profile name and member count', (tester) async {
    await pump(tester);
    expect(find.text('Sari'), findsOneWidget);
    expect(find.textContaining('2 anggota'), findsOneWidget);
  });

  testWidgets('invite creates a code and shows it', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Undang pasangan'));
    await tester.pumpAndSettle();
    final invites = await db.collection('invites').get();
    expect(invites.docs.length, 1);
    final code = invites.docs.single.id;
    expect(invites.docs.single.data()['profileId'], 'p1');
    expect(find.text(code), findsOneWidget);
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text(code), findsNothing);
  });

  testWidgets('join with code updates active profile and members', (tester) async {
    await db.doc('profiles/p2').set({'ownerUid': 'u2', 'memberUids': ['u2'], 'name': 'Nata'});
    await db.doc('invites/NATA99').set({
      'profileId': 'p2',
      'createdBy': 'u2',
      'expiresAt': DateTime.now().add(const Duration(hours: 12)),
    });

    await pump(tester);
    expect(find.text('Gabung dengan kode undangan'), findsOneWidget);
    await tester.tap(find.text('Gabung dengan kode undangan'));
    await tester.pumpAndSettle();

    expect(find.text('Gabung Profil Pasangan'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('joinCodeInput')), 'NATA99');
    await tester.tap(find.byKey(const Key('submitJoinCodeBtn')));
    await tester.pumpAndSettle();

    final userDoc = await db.doc('users/u1').get();
    expect(userDoc.data()?['activeProfileId'], 'p2');
    final p2Doc = await db.doc('profiles/p2').get();
    expect((p2Doc.data()?['memberUids'] as List).contains('u1'), isTrue);
  });

  testWidgets('sign out clears the user', (tester) async {
    await pump(tester);
    await tester.scrollUntilVisible(find.text('Keluar'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(auth.currentUser, isNull);
  });

  testWidgets('edit profile button opens CoupleProfileEditDialog and updates names in Firestore', (tester) async {
    await pump(tester);
    expect(find.byKey(const Key('editProfileSettingsBtn')), findsOneWidget);
    await tester.tap(find.byKey(const Key('editProfileSettingsBtn')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('profileNameInput')), findsOneWidget);
    expect(find.byKey(const Key('partnerNameInput')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('profileNameInput')), 'Sari Cinta');
    await tester.enterText(find.byKey(const Key('partnerNameInput')), 'Budi Sayang');
    await tester.tap(find.byKey(const Key('saveCoupleMetadataBtn')));
    await tester.pumpAndSettle();

    final doc = await db.doc('profiles/p1').get();
    expect(doc.data()?['name'], 'Sari Cinta');
    expect(doc.data()?['partnerName'], 'Budi Sayang');
  });

  testWidgets('invite dialog copies code to clipboard, shows snackbar, and closes', (tester) async {
    String? copiedText;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copiedText = (call.arguments as Map?)?['text'] as String?;
      }
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    await pump(tester);
    await tester.tap(find.text('Undang pasangan'));
    await tester.pumpAndSettle();

    final invites = await db.collection('invites').get();
    final code = invites.docs.single.id;
    expect(find.text(code), findsOneWidget);

    await tester.tap(find.text('Salin'));
    await tester.pumpAndSettle();

    expect(copiedText, code);
    expect(find.text('Kode undangan berhasil disalin!'), findsOneWidget);
    expect(find.text(code), findsNothing);
  });

  testWidgets('join dialog validates empty code and disposes TextEditingController on cancel', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Gabung dengan kode undangan'));
    await tester.pumpAndSettle();

    final controller =
        tester.widget<TextField>(find.byKey(const Key('joinCodeInput'))).controller!;

    // Empty submit shows validation error
    await tester.tap(find.byKey(const Key('submitJoinCodeBtn')));
    await tester.pumpAndSettle();
    expect(find.text('Masukkan kode undangan'), findsOneWidget);

    // Dismissing dialog cleanly disposes TextEditingController
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(() => controller.addListener(() {}), throwsFlutterError);
  });

  testWidgets('shows Undang pasangan for owner and hides it for partner', (tester) async {
    // Owner (u1) sees Undang pasangan
    await pump(tester);
    expect(find.text('Undang pasangan'), findsOneWidget);
    expect(find.text('Buat kode undangan (berlaku 24 jam)'), findsOneWidget);
    expect(find.text('Gabung dengan kode undangan'), findsOneWidget);

    // Partner (u2) does not see Undang pasangan
    final partnerAuth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'u2', email: 'partner@b.co'),
    );
    await db.doc('users/u2').set({'activeProfileId': 'p1'});

    await tester.pumpWidget(ProviderScope(
      overrides: [
        firebaseAuthProvider.overrideWithValue(partnerAuth),
        firestoreProvider.overrideWithValue(db),
      ],
      child: const MaterialApp(home: Scaffold(body: SettingsScreen())),
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('Mode Pasangan'), findsOneWidget);
    expect(find.text('Undang pasangan'), findsNothing);
    expect(find.text('Buat kode undangan (berlaku 24 jam)'), findsNothing);
    expect(find.text('Gabung dengan kode undangan'), findsOneWidget);
    expect(find.byKey(const Key('editProfileSettingsBtn')), findsOneWidget);
  });
}
