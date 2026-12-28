import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/couple_streak_calculator.dart';
import '../../../domain/cycle_profile.dart';
import '../../../state/providers.dart';
import '../../../theme/cycle_theme.dart';
import '../../common/widgets/avatar_3d_view.dart';
import 'couple_profile_edit_dialog.dart';
class LoveHeaderBadge extends ConsumerStatefulWidget {
  const LoveHeaderBadge({
    super.key,
    required this.profile,
  });

  final CycleProfile profile;

  @override
  ConsumerState<LoveHeaderBadge> createState() => _LoveHeaderBadgeState();
}

class _LoveHeaderBadgeState extends ConsumerState<LoveHeaderBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _scaleAnimation;
  bool _isTestEnv = false;

  @override
  void initState() {
    super.initState();
    _isTestEnv = WidgetsBinding.instance.runtimeType.toString().contains('Test');
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _scaleAnimation = Tween<double>(begin: 0.9, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations =
        _isTestEnv || MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      if (_pulseController.isAnimating) {
        _pulseController.stop();
        _pulseController.value = 0.5;
      }
    } else if (!_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _openCoupleMetadataDialog(BuildContext context) {
    return CoupleProfileEditDialog.show(context, widget.profile);
  }

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todayProvider);
    final interactions = ref.watch(coupleInteractionsProvider).valueOrNull ?? const [];
    final user = ref.watch(authStateProvider).valueOrNull;
    final isOwner = widget.profile.isOwner(user?.uid);

    final partnerDisplayName = isOwner
        ? (widget.profile.partnerName.trim().isNotEmpty
            ? widget.profile.partnerName.trim()
            : 'Pasangan')
        : (widget.profile.name.trim().isNotEmpty
            ? widget.profile.name.trim()
            : 'Pasangan');

    final myDisplayName = isOwner
        ? (widget.profile.name.trim().isNotEmpty ? widget.profile.name : 'Kamu')
        : (widget.profile.partnerName.trim().isNotEmpty
            ? widget.profile.partnerName
            : 'Kamu');

    final femaleAsset = widget.profile.selectedMascot.profileAssetPath;
    final femaleEmoji = widget.profile.selectedMascot.emoji;
    final maleAsset = widget.profile.partnerAvatar.assetPath;
    final maleEmoji = widget.profile.partnerAvatar.emoji;

    final myAsset = isOwner ? femaleAsset : maleAsset;
    final myEmoji = isOwner ? femaleEmoji : maleEmoji;
    final partnerAsset = isOwner ? maleAsset : femaleAsset;
    final partnerEmoji = isOwner ? maleEmoji : femaleEmoji;

    final daysTogether = CoupleStreakCalculator.daysTogether(
      anniversaryDate: widget.profile.anniversaryDate,
      today: today,
    );
    final streak = CoupleStreakCalculator.calculateStreak(
      interactions: interactions,
      today: today,
    );

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = CycleColors.adaptivePrimary(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? CycleColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? CycleColors.borderDark : CycleColors.borderLight,
        ),
        boxShadow: [
          BoxShadow(
            color: CycleColors.primary.withValues(alpha: isDark ? 0.05 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // User Avatar
              Flexible(
                child: _buildAvatar(
                  context: context,
                  label: myDisplayName,
                  assetPath: myAsset,
                  fallbackEmoji: myEmoji,
                  color: isOwner ? primary : CycleColors.secondary,
                ),
              ),

              // Animated connector
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 18,
                      height: 2,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            primary.withValues(alpha: 0.4),
                            CycleColors.secondary,
                          ],
                        ),
                      ),
                    ),
                    RepaintBoundary(
                      child: ScaleTransition(
                        scale: _scaleAnimation,
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.favorite_rounded,
                            color: primary,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                    Container(
                      width: 18,
                      height: 2,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            CycleColors.secondary,
                            primary.withValues(alpha: 0.4),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Partner Avatar
              Flexible(
                child: _buildAvatar(
                  context: context,
                  label: partnerDisplayName,
                  assetPath: partnerAsset,
                  fallbackEmoji: partnerEmoji,
                  color: isOwner ? CycleColors.secondary : primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFF10B981),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Terhubung dengan $partnerDisplayName',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                key: const Key('editCoupleMetadataBtn'),
                icon: const Icon(Icons.edit_outlined, size: 17),
                padding: const EdgeInsets.all(8),
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                visualDensity: VisualDensity.compact,
                tooltip: 'Atur Nama Pasangan & Tanggal Jadian',
                onPressed: () => _openCoupleMetadataDialog(context),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Badges: Days Together & Care Streak
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              // Anniversary Badge
              InkWell(
                onTap: () => _openCoupleMetadataDialog(context),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: isDark ? 0.18 : 0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: primary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    daysTogether != null
                        ? '💕 $daysTogether Hari Bersama'
                        : 'Atur Tanggal Jadian 💕',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: primary,
                    ),
                  ),
                ),
              ),

              // Care Streak Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: streak > 0
                      ? const Color(0xFFF97316).withValues(alpha: isDark ? 0.2 : 0.1)
                      : Colors.grey.withValues(alpha: isDark ? 0.15 : 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: streak > 0
                        ? const Color(0xFFF97316).withValues(alpha: 0.3)
                        : Colors.grey.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  streak > 0 ? '🔥 $streak Hari Streak' : '🔥 Mulai Streak Hari Ini',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: streak > 0
                        ? (isDark
                            ? const Color(0xFFFB923C)
                            : const Color(0xFFEA580C))
                        : Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.65),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar({
    required BuildContext context,
    required String label,
    required String assetPath,
    required String fallbackEmoji,
    required Color color,
  }) {
    return InkWell(
      onTap: () => _openCoupleMetadataDialog(context),
      borderRadius: BorderRadius.circular(28),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Column(
          children: [
            Avatar3DView(
              assetPath: assetPath,
              fallbackEmoji: fallbackEmoji,
              accentColor: color,
              size: 54,
              isCircular: true,
              semanticsLabel: 'Avatar $label',
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 86),
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
