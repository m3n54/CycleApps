import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

class AuthRepository {
  AuthRepository(this._auth, {this.onSignOut});
  final FirebaseAuth _auth;
  final Future<void> Function()? onSignOut;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<void> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  Future<void> register(String email, String password) =>
      _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() async {
    await _auth.signOut();
    // Jika platform memperbarui stream secara asinkron (currentUser belum null),
    // tunggu singkat agar listener Firestore pada UID lama sempat terlepas.
    if (_auth.currentUser != null) {
      try {
        await _auth
            .authStateChanges()
            .firstWhere((user) => user == null)
            .timeout(const Duration(seconds: 2));
      } catch (_) {
        // Best-effort pada platform dengan timing sinkron berbeda.
      }
    } else {
      await Future<void>.microtask(() {});
    }
    if (onSignOut != null) {
      try {
        await onSignOut!();
      } catch (_) {
        // Best-effort local cache cleanup
      }
    }
  }
}

String authErrorMessage(Object error) {
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'Email atau password salah.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan masuk.';
      case 'weak-password':
        return 'Password minimal 8 karakter.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan.';
      case 'operation-not-allowed':
        return 'Metode autentikasi ini belum diaktifkan.';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi nanti.';
    }
  }
  return 'Terjadi kesalahan. Coba lagi.';
}
