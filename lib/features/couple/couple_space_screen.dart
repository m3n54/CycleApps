import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/app_error.dart';
import '../../domain/couple_care.dart';
import '../../domain/couple_interaction.dart';
import '../../domain/cycle_profile.dart';
import '../../state/providers.dart';
import '../../theme/cycle_theme.dart';
import 'widgets/care_sticker_tray.dart';
import 'widgets/couple_invite_dialogs.dart';
import 'widgets/love_header_badge.dart';
import 'widgets/love_timeline_card.dart';

class CoupleSpaceScreen extends ConsumerStatefulWidget {
  const CoupleSpaceScreen({
    super.key,
    this.isVisible = true,
  });

  /// Mengontrol apakah layar sedang aktif terlihat (mencegah auto-read dari tab tersembunyi `IndexedStack`).
  final bool isVisible;

  @override
  ConsumerState<CoupleSpaceScreen> createState() => _CoupleSpaceScreenState();
}

class _CoupleSpaceScreenState extends ConsumerState<CoupleSpaceScreen> {
  final Set<String> _markedIds = <String>{};

  void _scheduleMarkUnread({
    required String profileId,
    required List<String> unreadIds,
  }) {
    if (!widget.isVisible) return;
    final pendingIds =
        unreadIds.where((id) => !_markedIds.contains(id)).toList();
    if (pendingIds.isEmpty) return;

    _markedIds.addAll(pendingIds);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        ref
            .read(profileRepositoryProvider)
            .markInteractionsAsReadByIds(
              profileId: profileId,
              interactionIds: pendingIds,
            )
            .catchError((Object e) {
          _markedIds.removeAll(pendingIds);
          if (kDebugMode) {
            debugPrint('Gagal menandai pesan pasangan terbaca: $e');
          }
          return 0;
        }),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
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

          if (!profile.hasPartner) {
            return _buildUnlinkedView(context, profile);
          }

          return _buildConnectedView(context, profile);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  appErrorMessage(err),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  key: const Key('coupleSpaceRetryBtn'),
                  onPressed: () => ref.invalidate(activeProfileProvider),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Coba Lagi'),
                ),
              ],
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
    final primary = CycleColors.adaptivePrimary(context);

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
                onPressed: () => showCreateInviteCodeDialog(
                  context: context,
                  ref: ref,
                  profileId: profile.id,
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: CycleColors.primary,
                  foregroundColor: Colors.white,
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
                onPressed: () => showJoinWithCodeDialog(
                  context: context,
                  inputKey: const Key('joinCodeInputCouple'),
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  side: BorderSide(color: primary, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: Icon(
                  Icons.link_rounded,
                  color: primary,
                  size: 20,
                ),
                label: Text(
                  'Gabung dengan Kode',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: primary,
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
    final interactions =
        interactionsAsync.unwrapPrevious().valueOrNull ??
            const <CoupleInteraction>[];
    final user = ref.watch(authStateProvider).unwrapPrevious().valueOrNull ??
        ref.read(authRepositoryProvider).currentUser;

    final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;
    if (widget.isVisible && isCurrentRoute && user != null) {
      final unreadIds = interactions
          .where((i) => !i.isRead && i.senderUid != user.uid)
          .map((i) => i.id)
          .toList();
      if (unreadIds.isNotEmpty) {
        _scheduleMarkUnread(profileId: profile.id, unreadIds: unreadIds);
      }
    }

    final customReplyStickers =
        profile.customStickers.where((s) => s.isReply).toList();
    final allReplyStickers = [
      ...CoupleCareCatalog.defaultReplyStickers,
      ...customReplyStickers,
    ];
    final secondaryColor = CycleColors.adaptiveSecondaryText(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LoveHeaderBadge(profile: profile),
                    const SizedBox(height: 14),
                    CareStickerTray(profile: profile),
                    const SizedBox(height: 20),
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
                              color: secondaryColor,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (interactionsAsync.isLoading && interactions.isEmpty)
              const SliverPadding(
                padding: EdgeInsets.symmetric(vertical: 36),
                sliver: SliverToBoxAdapter(
                  child: Center(child: CircularProgressIndicator()),
                ),
              )
            else if (interactionsAsync.hasError && interactions.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverToBoxAdapter(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    alignment: Alignment.center,
                    child: Column(
                      children: [
                        Icon(
                          Icons.cloud_off_rounded,
                          size: 32,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Gagal memuat timeline perhatian.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 10),
                        FilledButton.icon(
                          onPressed: () =>
                              ref.invalidate(coupleInteractionsProvider),
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else if (interactions.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverToBoxAdapter(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 36,
                    ),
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
                            color: secondaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                sliver: SliverList.builder(
                  itemCount: interactions.length,
                  itemBuilder: (context, index) {
                    final interaction = interactions[index];
                    return LoveTimelineCard(
                      key: ValueKey('interaction_${interaction.id}'),
                      interaction: interaction,
                      profile: profile,
                      currentUid: user?.uid,
                      replyStickers: allReplyStickers,
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
