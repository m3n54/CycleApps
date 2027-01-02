import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/app_error.dart';
import '../../../domain/couple_care.dart';
import '../../../domain/couple_interaction.dart';
import '../../../domain/cycle_profile.dart';
import '../../../state/providers.dart';
import '../../../theme/cycle_theme.dart';
import '../../common/widgets/clay_avatar/clay_avatar_view.dart';

class LoveTimelineCard extends ConsumerStatefulWidget {
  const LoveTimelineCard({
    super.key,
    required this.interaction,
    required this.profile,
    this.currentUid,
    this.replyStickers,
  });

  final CoupleInteraction interaction;
  final CycleProfile profile;
  final String? currentUid;
  final List<CustomCoupleSticker>? replyStickers;

  @override
  ConsumerState<LoveTimelineCard> createState() => _LoveTimelineCardState();
}

class _LoveTimelineCardState extends ConsumerState<LoveTimelineCard> {
  bool _isReplying = false;

  CoupleInteraction get interaction => widget.interaction;
  CycleProfile get profile => widget.profile;
  String? get currentUid => widget.currentUid;
  List<CustomCoupleSticker>? get replyStickers => widget.replyStickers;

  String _formatTime(DateTime dt, DateTime now) {
    final localDt = dt.toLocal();
    final rawDiff = now.difference(localDt);
    final diff = rawDiff.isNegative ? Duration.zero : rawDiff;

    if (diff.inSeconds < 60) {
      return 'Baru saja';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes} menit lalu';
    } else if (diff.inHours < 24) {
      return '${diff.inHours} jam lalu';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} hari lalu';
    } else {
      return '${localDt.day}/${localDt.month}/${localDt.year}';
    }
  }

  Future<void> _handleReply(
    BuildContext context,
    WidgetRef ref,
    CustomCoupleSticker replySticker,
  ) async {
    if (_isReplying) return;
    setState(() => _isReplying = true);
    try {
      await ref.read(profileRepositoryProvider).replyInteraction(
            profileId: profile.id,
            interactionId: interaction.id,
            replyEmoji: replySticker.emoji,
            replyText: replySticker.text,
          );

      if (mounted) {
        ScaffoldMessenger.of(this.context).showSnackBar(
          SnackBar(
            content: Text('${replySticker.emoji} Balasan manis terkirim!'),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(this.context).showSnackBar(
          SnackBar(
            content: Text(
              appErrorMessage(e, fallback: 'Gagal mengirim balasan. Coba lagi.'),
            ),
            backgroundColor: Theme.of(this.context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isReplying = false);
      }
    }
  }

  Future<void> _confirmDeleteReplySticker(
    BuildContext context,
    WidgetRef ref,
    CustomCoupleSticker sticker,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Hapus Stiker Balasan ${sticker.emoji}?'),
        content: Text(
          'Apakah kamu yakin ingin menghapus stiker balasan "${sticker.text}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            key: Key('confirmDeleteReplySticker_${sticker.id}'),
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        await ref.read(profileRepositoryProvider).deleteCustomSticker(
              profileId: profile.id,
              stickerId: sticker.id,
            );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Stiker balasan ${sticker.emoji} dihapus'),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                appErrorMessage(e, fallback: 'Gagal menghapus stiker balasan.'),
              ),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final resolvedUid = currentUid ?? ref.watch(authStateProvider).valueOrNull?.uid;
    final now = ref.watch(clockProvider)();
    final isMe = interaction.senderUid == resolvedUid;
    final isSenderOwner = interaction.senderUid == profile.ownerUid;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = CycleColors.adaptivePrimary(context);
    final senderAvatar = isSenderOwner
        ? profile.resolvedFemaleAvatar
        : profile.resolvedMaleAvatar;
    final senderDisplayName = isMe
        ? 'Kamu'
        : (interaction.senderName.trim().isNotEmpty
            ? interaction.senderName.trim()
            : 'Pasangan');

    final allReplyStickers = replyStickers ??
        [
          ...CoupleCareCatalog.defaultReplyStickers,
          ...profile.customStickers.where((s) => s.isReply),
        ];

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? CycleColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isMe
              ? CycleColors.primary.withValues(alpha: 0.25)
              : (isDark ? CycleColors.borderDark : CycleColors.borderLight),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Sender info + Timestamp
          Row(
            children: [
              ClayAvatarView(
                config: senderAvatar,
                size: 36,
                enableBlink: false,
                showRing: true,
                semanticsLabel: 'Avatar $senderDisplayName',
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      senderDisplayName,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      _formatTime(interaction.createdAt, now),
                      style: TextStyle(
                        fontSize: 11,
                        color: CycleColors.adaptiveSecondaryText(context),
                      ),
                    ),
                  ],
                ),
              ),
              if (interaction.isRead)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: CycleColors.adaptiveSuccess(context)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.done_all_rounded,
                        size: 12,
                        color: CycleColors.adaptiveSuccess(context),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        'Dibaca',
                        style: TextStyle(
                          fontSize: 10,
                          color: CycleColors.adaptiveSuccess(context),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Message content
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                interaction.emoji,
                style: const TextStyle(fontSize: 28),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  interaction.text,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),

          // Custom note if present
          if (interaction.customNote != null &&
              interaction.customNote!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.25)
                    : CycleColors.backgroundLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? CycleColors.borderDark : CycleColors.borderLight,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('💬', style: TextStyle(fontSize: 12)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      interaction.customNote!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Reply section
          if (interaction.hasReply) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: CycleColors.primary.withValues(alpha: isDark ? 0.15 : 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: CycleColors.primary.withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.reply_rounded,
                        size: 14,
                        color: primary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Balasan Manis:',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: primary,
                          ),
                        ),
                      ),
                      if (interaction.repliedAt != null) ...[
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            _formatTime(interaction.repliedAt!, now),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              color: CycleColors.adaptiveSecondaryText(context),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        interaction.replyEmoji ?? '💖',
                        style: const TextStyle(fontSize: 18),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          interaction.replyText ?? '',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ] else if (resolvedUid != null && !isMe) ...[
            // 1-tap quick reply chip row if recipient hasn't replied yet
            const SizedBox(height: 12),
            Text(
              'Kirim Balasan Cepat: ✨',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: primary,
              ),
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var index = 0; index < allReplyStickers.length; index++) ...[
                    if (index > 0) const SizedBox(width: 6),
                    Builder(
                      builder: (_) {
                        final replySticker = allReplyStickers[index];
                        final isCustom = !replySticker.id.startsWith('default_');
                        if (isCustom) {
                          return GestureDetector(
                            key: Key('reply_chip_${replySticker.id}'),
                            onLongPress: _isReplying
                                ? null
                                : () => _confirmDeleteReplySticker(
                                      context,
                                      ref,
                                      replySticker,
                                    ),
                            child: InputChip(
                              avatar: Text(
                                replySticker.emoji,
                                style: const TextStyle(fontSize: 14),
                              ),
                              label: Text(
                                replySticker.text,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              backgroundColor: isDark
                                  ? CycleColors.primary.withValues(alpha: 0.12)
                                  : CycleColors.primary.withValues(alpha: 0.06),
                              side: BorderSide(
                                color: CycleColors.primary.withValues(alpha: 0.2),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              onPressed: _isReplying
                                  ? null
                                  : () => _handleReply(context, ref, replySticker),
                              onDeleted: _isReplying
                                  ? null
                                  : () => _confirmDeleteReplySticker(
                                        context,
                                        ref,
                                        replySticker,
                                      ),
                              deleteIcon: const Icon(Icons.close_rounded, size: 14),
                              deleteButtonTooltipMessage: 'Hapus stiker balasan',
                            ),
                          );
                        }
                        return ActionChip(
                          key: Key('reply_chip_${replySticker.id}'),
                          avatar: Text(
                            replySticker.emoji,
                            style: const TextStyle(fontSize: 14),
                          ),
                          label: Text(
                            replySticker.text,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          backgroundColor: isDark
                              ? CycleColors.primary.withValues(alpha: 0.12)
                              : CycleColors.primary.withValues(alpha: 0.06),
                          side: BorderSide(
                            color: CycleColors.primary.withValues(alpha: 0.2),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          onPressed: _isReplying
                              ? null
                              : () => _handleReply(context, ref, replySticker),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
