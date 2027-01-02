import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/avatar_config.dart';
import '../../../domain/couple_streak_calculator.dart';
import '../../../domain/cycle_profile.dart';
import '../../../state/providers.dart';
import '../../../theme/cycle_theme.dart';
import '../../avatar_studio/avatar_studio_screen.dart';
import '../../common/widgets/clay_avatar/clay_avatar_view.dart';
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
    final interactions =
        ref.watch(coupleInteractionsProvider).unwrapPrevious().valueOrNull ??
            const [];
    final user = ref.watch(authStateProvider).unwrapPrevious().valueOrNull;
    final isOwner = widget.profile.isOwner(user?.uid);

    final partnerDisplayName = isOwner
        ? (widget.profile.partnerName.trim().isNotEmpty
            ? widget.profile.partnerName.trim()
            : 'Pasangan')
        : (widget.profile.name.trim().isNotEmpty
            ? widget.profile.name.trim()
            : 'Pasangan');

    final myDisplayName = isOwner
        ? (widget.profile.name.trim().isNotEmpty
            ? widget.profile.name.trim()
            : 'Kamu')
        : (widget.profile.partnerName.trim().isNotEmpty
            ? widget.profile.partnerName.trim()
            : 'Kamu');

    final femaleAvatar = widget.profile.resolvedFemaleAvatar;
    final maleAvatar = widget.profile.resolvedMaleAvatar;

    final myAvatar = isOwner ? femaleAvatar : maleAvatar;
    final myGender = isOwner ? AvatarGender.female : AvatarGender.male;
    final partnerAvatar = isOwner ? maleAvatar : femaleAvatar;
    final partnerGender = isOwner ? AvatarGender.male : AvatarGender.female;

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
    final warning = CycleColors.adaptiveWarning(context);
    final success = CycleColors.adaptiveSuccess(context);
    final secondaryText = CycleColors.adaptiveSecondaryText(context);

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
                  avatarConfig: myAvatar,
                  avatarGender: myGender,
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
                  avatarConfig: partnerAvatar,
                  avatarGender: partnerGender,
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
                decoration: BoxDecoration(
                  color: success,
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
                padding: const EdgeInsets.all(10),
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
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
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: () => _openCoupleMetadataDialog(context),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
              ),

              // Care Streak Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: streak > 0
                      ? warning.withValues(alpha: isDark ? 0.18 : 0.1)
                      : secondaryText.withValues(alpha: isDark ? 0.14 : 0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: streak > 0
                        ? warning.withValues(alpha: 0.35)
                        : secondaryText.withValues(alpha: 0.25),
                  ),
                ),
                child: Text(
                  streak > 0 ? '🔥 $streak Hari Streak' : '🔥 Mulai Streak Hari Ini',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: streak > 0 ? warning : secondaryText,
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
    required AvatarConfig avatarConfig,
    required AvatarGender avatarGender,
  }) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () => AvatarStudioScreen.open(
          context,
          profile: widget.profile,
          initialGender: avatarGender,
        ),
        borderRadius: BorderRadius.circular(28),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Column(
            children: [
              ClayAvatarView(
                config: avatarConfig,
                size: 54,
                enableBlink: false,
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
      ),
    );
  }
}
