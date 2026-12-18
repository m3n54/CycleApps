import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/data/auth_repository.dart';
import 'package:siklus/state/providers.dart';

void main() {
  test('register signs the user in and trims email', () async {
    final auth = MockFirebaseAuth();
    final repo = AuthRepository(auth);
    await repo.register('  a@b.co ', 'rahasia1');
    expect(repo.currentUser, isNotNull);
    expect(repo.currentUser!.email, 'a@b.co');
  });

  test('signOut clears the current user', () async {
    final auth = MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'u1', email: 'a@b.co'));
    final repo = AuthRepository(auth);
    await repo.signOut();
    expect(repo.currentUser, isNull);
  });

  test('authErrorMessage maps common Firebase codes to Indonesian', () {
    expect(authErrorMessage(FirebaseAuthException(code: 'invalid-credential')),
        'Email atau password salah.');
    expect(authErrorMessage(FirebaseAuthException(code: 'email-already-in-use')),
        'Email sudah terdaftar. Silakan masuk.');
    expect(authErrorMessage(FirebaseAuthException(code: 'weak-password')),
        'Password minimal 6 karakter.');
    expect(authErrorMessage(FirebaseAuthException(code: 'network-request-failed')),
        'Tidak ada koneksi internet.');
    expect(authErrorMessage(Exception('x')), 'Terjadi kesalahan. Coba lagi.');
  });

  test('signOut invokes onClearCache callback', () async {
    final auth = MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'u1', email: 'a@b.co'));
    var cleared = false;
    final repo = AuthRepository(
      auth,
      onClearCache: () async {
        cleared = true;
      },
    );
    await repo.signOut();
    expect(cleared, isTrue);
    expect(repo.currentUser, isNull);
  });

  test('signOut completes even when onClearCache throws', () async {
    final auth = MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'u1', email: 'a@b.co'));
    final repo = AuthRepository(
      auth,
      onClearCache: () async => throw UnsupportedError('not supported on web'),
    );
    await repo.signOut();
    expect(repo.currentUser, isNull);
  });

  test('signOut absorbs errors when firestore fallback cannot terminate', () async {
    final auth = MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'u1', email: 'a@b.co'));
    final repo = AuthRepository(auth, firestore: FakeFirebaseFirestore());
    await repo.signOut();
    expect(repo.currentUser, isNull);
  });

  test('authRepositoryProvider signOut works with FakeFirebaseFirestore', () async {
    final auth = MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'u1', email: 'a@b.co'));
    final db = FakeFirebaseFirestore();
    final container = ProviderContainer(
      overrides: [
        firebaseAuthProvider.overrideWithValue(auth),
        firestoreProvider.overrideWithValue(db),
      ],
    );
    addTearDown(container.dispose);

    await container.read(authRepositoryProvider).signOut();
    expect(auth.currentUser, isNull);
  });
}
