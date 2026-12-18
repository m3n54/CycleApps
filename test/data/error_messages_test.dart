import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siklus/data/error_messages.dart';
import 'package:siklus/data/profile_repository.dart';
import 'package:siklus/domain/couple_interaction.dart';
import 'package:siklus/domain/cycle_profile.dart';
import 'package:siklus/features/auth/auth_gate.dart';
import 'package:siklus/features/couple/couple_space_screen.dart';
import 'package:siklus/features/couple/widgets/add_custom_sticker_dialog.dart';
import 'package:siklus/features/couple/widgets/care_sticker_tray.dart';
import 'package:siklus/features/couple/widgets/couple_profile_edit_dialog.dart';
import 'package:siklus/features/couple/widgets/love_timeline_card.dart';
import 'package:siklus/state/providers.dart';
import 'package:siklus/theme/cycle_theme.dart';

class _FailingProfileRepository extends ProfileRepository {
  _FailingProfileRepository(super.db, this.error);

  final Object error;

  @override
  Future<void> addCustomSticker({
    required String profileId,
    required CustomCoupleSticker sticker,
  }) async =>
      throw error;

  @override
  Future<String> sendInteraction({
    required String profileId,
    required String senderUid,
    required String senderName,
    required String emoji,
    required String text,
    String? customNote,
    DateTime? now,
  }) async =>
      throw error;

  @override
  Future<void> deleteCustomSticker({
    required String profileId,
    required String stickerId,
  }) async =>
      throw error;

  @override
  Future<void> updateCoupleMetadata({
    required String profileId,
    String? name,
    String? partnerName,
    DateTime? anniversaryDate,
  }) async =>
      throw error;

  @override
  Future<void> replyInteraction({
    required String profileId,
    required String interactionId,
    required String replyEmoji,
    required String replyText,
    DateTime? now,
  }) async =>
      throw error;
}

void main() {
  group('friendlyErrorMessage', () {
    test('returns JoinException.message directly', () {
      const err = JoinException('Kode undangan sudah digunakan.');
      expect(friendlyErrorMessage(err), 'Kode undangan sudah digunakan.');
    });

    test('maps FirebaseException codes to friendly Indonesian messages', () {
      expect(
        friendlyErrorMessage(
          FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
        ),
        'Anda tidak memiliki izin untuk melakukan tindakan ini.',
      );
      expect(
        friendlyErrorMessage(
          FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
        ),
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      );
      expect(
        friendlyErrorMessage(
          FirebaseException(plugin: 'firebase_auth', code: 'network-request-failed'),
        ),
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      );
      expect(
        friendlyErrorMessage(
          FirebaseException(plugin: 'cloud_firestore', code: 'deadline-exceeded'),
        ),
        'Koneksi terlalu lama. Silakan coba lagi.',
      );
      expect(
        friendlyErrorMessage(
          FirebaseException(plugin: 'cloud_firestore', code: 'not-found'),
        ),
        'Data tidak ditemukan.',
      );
    });

    test('uses fallback and never exposes raw exception strings', () {
      final raw = Exception('secret_path/tokens/admin.json');
      final result = friendlyErrorMessage(raw);
      expect(result, 'Terjadi kesalahan. Silakan coba lagi.');
      expect(result, isNot(contains('secret_path')));

      final firebaseRaw = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'internal',
        message: 'internal_debug_trace',
      );
      final customResult = friendlyErrorMessage(
        firebaseRaw,
        fallback: 'Gagal menyimpan data.',
      );
      expect(customResult, 'Gagal menyimpan data.');
      expect(customResult, isNot(contains('internal_debug_trace')));
      expect(customResult, isNot(contains('cloud_firestore')));
    });
  });

  group('UI safe error handling', () {
    testWidgets('AuthGate hides raw authStateProvider error details', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(
              (ref) => Stream.error(Exception('secret_path_leak')),
            ),
          ],
          child: const MaterialApp(home: AuthGate()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Terjadi kesalahan. Silakan coba lagi.'), findsOneWidget);
      expect(find.textContaining('secret_path_leak'), findsNothing);
    });

    testWidgets('AuthGate maps activeProfileIdProvider FirebaseException safely', (tester) async {
      final user = MockUser(uid: 'u1', email: 'a@b.co');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith((ref) => Stream.value(user)),
            activeProfileIdProvider.overrideWith(
              (ref) => Stream.error(
                FirebaseException(
                  plugin: 'cloud_firestore',
                  code: 'permission-denied',
                  message: 'raw_rule_leak',
                ),
              ),
            ),
          ],
          child: const MaterialApp(home: AuthGate()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Anda tidak memiliki izin untuk melakukan tindakan ini.'),
        findsOneWidget,
      );
      expect(find.textContaining('raw_rule_leak'), findsNothing);
    });

    testWidgets('CoupleSpaceScreen build error state hides raw exception text', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith((ref) => Stream.value(null)),
            activeProfileProvider.overrideWith(
              (ref) => Stream.error(Exception('secret_couple_stack')),
            ),
          ],
          child: MaterialApp(
            theme: CycleTheme.lightTheme,
            home: const CoupleSpaceScreen(isVisible: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Terjadi kesalahan. Silakan coba lagi.'), findsOneWidget);
      expect(find.textContaining('secret_couple_stack'), findsNothing);
    });

    testWidgets('AddCustomStickerDialog maps errors safely', (tester) async {
      final db = FakeFirebaseFirestore();
      final failingRepo = _FailingProfileRepository(
        db,
        Exception('secret_repo_leak'),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileRepositoryProvider.overrideWithValue(failingRepo),
          ],
          child: MaterialApp(
            theme: CycleTheme.lightTheme,
            home: const Scaffold(
              body: AddCustomStickerDialog(profileId: 'p1'),
            ),
          ),
        ),
      );
      await tester.enterText(
        find.byKey(const Key('customStickerTextInput')),
        'Peluk erat',
      );
      await tester.tap(find.byKey(const Key('saveCustomStickerBtn')));
      await tester.pumpAndSettle();
      expect(
        find.text('Gagal menyimpan stiker. Silakan coba lagi.'),
        findsOneWidget,
      );
      expect(find.textContaining('secret_repo_leak'), findsNothing);
    });

    testWidgets('CareStickerTray maps send, note, and delete errors safely', (tester) async {
      final db = FakeFirebaseFirestore();
      final user = MockUser(uid: 'u2', email: 'partner@test.com');
      final auth = MockFirebaseAuth(signedIn: true, mockUser: user);
      final failingRepo = _FailingProfileRepository(
        db,
        Exception('secret_repo_leak'),
      );
      const profile = CycleProfile(
        id: 'p1',
        name: 'Nata',
        partnerName: 'Menza',
        ownerUid: 'u1',
        memberUids: ['u1', 'u2'],
        customStickers: [
          CustomCoupleSticker(
            id: 'custom_1',
            emoji: '🍦',
            text: 'Es krim date',
            isReply: false,
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseAuthProvider.overrideWithValue(auth),
            authStateProvider.overrideWith((ref) => Stream.value(user)),
            profileRepositoryProvider.overrideWithValue(failingRepo),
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

      await tester.tap(find.byKey(const Key('sticker_chip_default_care_1')));
      await tester.pumpAndSettle();
      expect(
        find.text('Gagal mengirim perhatian. Silakan coba lagi.'),
        findsOneWidget,
      );
      expect(find.textContaining('secret_repo_leak'), findsNothing);
      ScaffoldMessenger.of(tester.element(find.byType(CareStickerTray)))
          .clearSnackBars();
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('quickLoveNoteInput')),
        'Hai sayang',
      );
      await tester.tap(find.byKey(const Key('sendQuickNoteBtn')));
      await tester.pumpAndSettle();
      expect(
        find.text('Gagal mengirim pesan. Silakan coba lagi.'),
        findsOneWidget,
      );
      expect(find.textContaining('secret_repo_leak'), findsNothing);
      ScaffoldMessenger.of(tester.element(find.byType(CareStickerTray)))
          .clearSnackBars();
      await tester.pumpAndSettle();

      await tester.longPress(find.byKey(const Key('sticker_chip_custom_1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmDeleteSticker_custom_1')));
      await tester.pumpAndSettle();
      expect(
        find.text('Gagal menghapus stiker. Silakan coba lagi.'),
        findsOneWidget,
      );
      expect(find.textContaining('secret_repo_leak'), findsNothing);
    });

    testWidgets('CoupleProfileEditDialog maps errors safely', (tester) async {
      final db = FakeFirebaseFirestore();
      final user = MockUser(uid: 'u2', email: 'partner@test.com');
      final auth = MockFirebaseAuth(signedIn: true, mockUser: user);
      final failingRepo = _FailingProfileRepository(
        db,
        Exception('secret_repo_leak'),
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
            authStateProvider.overrideWith((ref) => Stream.value(user)),
            profileRepositoryProvider.overrideWithValue(failingRepo),
          ],
          child: MaterialApp(
            theme: CycleTheme.lightTheme,
            home: const Scaffold(
              body: CoupleProfileEditDialog(profile: profile),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('saveCoupleMetadataBtn')));
      await tester.pumpAndSettle();
      expect(
        find.text('Gagal memperbarui profil. Silakan coba lagi.'),
        findsOneWidget,
      );
      expect(find.textContaining('secret_repo_leak'), findsNothing);
    });

    testWidgets('LoveTimelineCard maps reply errors safely', (tester) async {
      final db = FakeFirebaseFirestore();
      final user = MockUser(uid: 'u2', email: 'partner@test.com');
      final auth = MockFirebaseAuth(signedIn: true, mockUser: user);
      final failingRepo = _FailingProfileRepository(
        db,
        Exception('secret_repo_leak'),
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
            firebaseAuthProvider.overrideWithValue(auth),
            authStateProvider.overrideWith((ref) => Stream.value(user)),
            profileRepositoryProvider.overrideWithValue(failingRepo),
          ],
          child: MaterialApp(
            theme: CycleTheme.lightTheme,
            home: Scaffold(
              body: LoveTimelineCard(
                interaction: CoupleInteraction(
                  id: 'i1',
                  senderUid: 'u1',
                  senderName: 'Nata',
                  emoji: '🧸',
                  text: 'Peluk hangat',
                  createdAt: DateTime(2026, 10, 29, 9, 0),
                ),
                profile: profile,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('reply_chip_default_reply_1')));
      await tester.pumpAndSettle();
      expect(
        find.text('Gagal mengirim balasan. Silakan coba lagi.'),
        findsOneWidget,
      );
      expect(find.textContaining('secret_repo_leak'), findsNothing);
    });
  });
}
