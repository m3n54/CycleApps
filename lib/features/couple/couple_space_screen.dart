import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/error_messages.dart';
import '../../domain/couple_interaction.dart';
import '../../domain/cycle_profile.dart';
import '../../state/providers.dart';
import '../../theme/cycle_theme.dart';
import 'widgets/care_sticker_tray.dart';
import 'widgets/invite_join_dialogs.dart';
import 'widgets/love_header_badge.dart';
import 'widgets/love_timeline_card.dart';

class CoupleSpaceScreen extends ConsumerStatefulWidget {
  const CoupleSpaceScreen({super.key, this.isVisible = true});

  final bool isVisible;

  @override
  ConsumerState<CoupleSpaceScreen> createState() => _CoupleSpaceScreenState();
}

class _CoupleSpaceScreenState extends ConsumerState<CoupleSpaceScreen> {
  bool _isMarkingRead = false;
  bool _markReadScheduled = false;
  String? _lastProfileId;
  final Set<String> _attemptedReadIds = <String>{};

  @override
  void initState() {
    super.initState();
    if (widget.isVisible) {
      _schedulePostFrameCheck();
    }
  }

  @override
  void didUpdateWidget(covariant CoupleSpaceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isVisible && widget.isVisible) {
      _schedulePostFrameCheck();
    }
  }

  void _schedulePostFrameCheck() {
    if (_markReadScheduled) return;
    _markReadScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _markReadScheduled = false;
      unawaited(_maybeMarkRead());
    });
  }

  List<String> _pendingUnreadIds({
    required CycleProfile? profile,
    required User? user,
    required List<CoupleInteraction>? interactions,
  }) {
    if (profile == null ||
        profile.memberUids.length < 2 ||
        user == null ||
        interactions == null ||
        interactions.isEmpty) {
      return const [];
    }
    if (_lastProfileId != profile.id) {
      return interactions
          .where((i) => !i.isRead && i.senderUid != user.uid)
          .map((i) => i.id)
          .toList();
    }
    return interactions
        .where(
          (i) =>
              !i.isRead &&
              i.senderUid != user.uid &&
              !_attemptedReadIds.contains(i.id),
        )
        .map((i) => i.id)
        .toList();
  }

  void _scheduleMarkRead() {
    if (!mounted || !widget.isVisible || _isMarkingRead || _markReadScheduled) {
      return;
    }
    final profile = ref.read(activeProfileProvider).valueOrNull;
    final user = ref.read(authStateProvider).valueOrNull;
    final interactions = ref.read(coupleInteractionsProvider).valueOrNull;
    final pendingIds = _pendingUnreadIds(
      profile: profile,
      user: user,
      interactions: interactions,
    );
    if (pendingIds.isEmpty) return;
    _schedulePostFrameCheck();
  }

  Future<void> _maybeMarkRead() async {
    if (!mounted || !widget.isVisible || _isMarkingRead) return;
    final profile = ref.read(activeProfileProvider).valueOrNull;
    final user = ref.read(authStateProvider).valueOrNull;
    final interactions = ref.read(coupleInteractionsProvider).valueOrNull;

    if (profile != null && _lastProfileId != profile.id) {
      _lastProfileId = profile.id;
      _attemptedReadIds.clear();
    }

    final pendingIds = _pendingUnreadIds(
      profile: profile,
      user: user,
      interactions: interactions,
    );
    if (pendingIds.isEmpty || profile == null || user == null) return;

    _isMarkingRead = true;
    _attemptedReadIds.addAll(pendingIds);
    var hadError = false;
    try {
      await ref.read(profileRepositoryProvider).markInteractionsAsRead(
            profileId: profile.id,
            readerUid: user.uid,
          );
    } catch (e) {
      hadError = true;
      _attemptedReadIds.removeAll(pendingIds);
      debugPrint('Gagal menandai interaksi terbaca: $e');
    } finally {
      if (mounted) {
        _isMarkingRead = false;
        if (!hadError) {
          _scheduleMarkRead();
        }
      }
    }
  }

  void _openInviteDialog(CycleProfile profile) {
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return;
    unawaited(
      InviteCodeDialog.show(
        context,
        ref,
        uid: user.uid,
        profileId: profile.id,
      ),
    );
  }

  void _openJoinDialog() {
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return;
    unawaited(
      JoinCoupleDialog.show(
        context,
        ref,
        uid: user.uid,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<List<CoupleInteraction>>>(
      coupleInteractionsProvider,
      (_, _) => _scheduleMarkRead(),
    );
    ref.listen<AsyncValue<CycleProfile?>>(
      activeProfileProvider,
      (_, _) => _scheduleMarkRead(),
    );
    ref.listen<AsyncValue<User?>>(
      authStateProvider,
      (_, _) => _scheduleMarkRead(),
    );

    final profileAsync = ref.watch(activeProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ruang Pasangan 💑'),
        centerTitle: true,
      ),
      body: profileAsync.when(
        data: (profile) {
          if (profile == null) {
            return const Center(child: Text('Profil tidak ditemukan.'));
          }

          if (profile.memberUids.length < 2) {
            return _buildUnlinkedView(context, profile);
          }

          return _buildConnectedView(context, profile);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              friendlyErrorMessage(err),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUnlinkedView(
    BuildContext context,
    CycleProfile profile,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      CycleColors.primary.withValues(alpha: 0.15),
                      CycleColors.secondary.withValues(alpha: 0.25),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Text('💑', style: TextStyle(fontSize: 42)),
              ),
              const SizedBox(height: 20),
              const Text(
                'Belum Terhubung dengan Pasangan',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Hubungkan akun dengan pasangan tercinta untuk saling kirim stiker perhatian manis, pantau fase siklus, dan memahami satu sama lain.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: isDark ? Colors.grey[300] : const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                key: const Key('createInviteBtn'),
                onPressed: () => _openInviteDialog(profile),
                style: FilledButton.styleFrom(
                  backgroundColor: CycleColors.primary,
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.share_rounded, size: 20),
                label: const Text(
                  'Buat Kode Undangan',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('joinCodeBtn'),
                onPressed: _openJoinDialog,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  side: const BorderSide(color: CycleColors.primary, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.link_rounded, color: CycleColors.primary, size: 20),
                label: const Text(
                  'Gabung dengan Kode',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: CycleColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConnectedView(
    BuildContext context,
    CycleProfile profile,
  ) {
    final interactionsAsync = ref.watch(coupleInteractionsProvider);
    final interactions = interactionsAsync.valueOrNull ?? const [];

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        // Top Header
        LoveHeaderBadge(profile: profile),
        const SizedBox(height: 14),

        // Sticker Tray
        CareStickerTray(profile: profile),
        const SizedBox(height: 20),

        // Timeline Title
        Row(
          children: [
            const Expanded(
              child: Text(
                'Timeline Perhatian & Cinta 💌',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (interactions.isNotEmpty) ...[
              const SizedBox(width: 8),
              Text(
                '${interactions.length} pesan',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.withValues(alpha: 0.8),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),

        // Timeline items
        if (interactions.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
            alignment: Alignment.center,
            child: Column(
              children: [
                const Text('💌', style: TextStyle(fontSize: 36)),
                const SizedBox(height: 8),
                const Text(
                  'Belum ada pesan perhatian manis',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Kirim stiker perhatian pertamamu di atas untuk si dia! 💕',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          )
        else
          ...interactions.map(
            (interaction) => LoveTimelineCard(
              key: ValueKey('interaction_${interaction.id}'),
              interaction: interaction,
              profile: profile,
            ),
          ),
      ],
    );
  }
}
