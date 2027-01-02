import 'package:flutter/material.dart';
import 'package:siklus/domain/avatar_config.dart';
import 'package:siklus/domain/cycle_mascot.dart';
import 'package:siklus/features/common/widgets/clay_avatar/clay_avatar_view.dart';
import 'package:siklus/features/common/widgets/clay_avatar/clay_palette.dart';
import 'package:siklus/theme/cycle_theme.dart';

/// Panggung pratinjau sticky di bagian atas `AvatarStudioScreen`, berisi
/// pemilih gender, medali `ClayAvatarView` interaktif, pratinjau 4 ekspresi
/// fase khusus wanita, dan tombol pil Couple Twinning.
class StudioPreviewStage extends StatelessWidget {
  const StudioPreviewStage({
    super.key,
    required this.activeGender,
    required this.femaleDraft,
    required this.maleDraft,
    required this.previewMood,
    required this.bounceScale,
    required this.onGenderChanged,
    required this.onMoodChanged,
    required this.onOpenTwinning,
    this.compact = false,
  });

  final AvatarGender activeGender;
  final AvatarConfig femaleDraft;
  final AvatarConfig maleDraft;
  final MascotMoodState previewMood;
  final Animation<double> bounceScale;
  final ValueChanged<AvatarGender> onGenderChanged;
  final ValueChanged<MascotMoodState> onMoodChanged;
  final VoidCallback onOpenTwinning;
  final bool compact;

  static const _moodLabels = <MascotMoodState, String>{
    MascotMoodState.comfyRest: 'Istirahat',
    MascotMoodState.sparklingHappy: 'Ceria',
    MascotMoodState.glowingLove: 'Berbinar',
    MascotMoodState.cravingPouty: 'Manja',
  };

  AvatarConfig get _activeConfig =>
      activeGender == AvatarGender.female ? femaleDraft : maleDraft;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = CycleColors.adaptivePrimary(context);
    final accent = CycleColors.adaptiveAccent(context);
    final backdropColors = ClayPalette.backdrop(
      _activeConfig.backdrop,
      isDark: isDark,
    );
    final surface = isDark ? CycleColors.surfaceDark : CycleColors.surfaceLight;
    final border = isDark ? CycleColors.borderDark : CycleColors.borderLight;
    final baseBg =
        isDark ? CycleColors.backgroundDark : CycleColors.backgroundLight;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            backdropColors.center.withValues(alpha: isDark ? 0.45 : 0.72),
            baseBg,
          ],
        ),
        border: Border(
          bottom: BorderSide(color: border, width: 1),
        ),
      ),
      padding: EdgeInsets.fromLTRB(12, compact ? 6 : 8, 12, compact ? 6 : 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _GenderTogglePill(
            activeGender: activeGender,
            primary: primary,
            surface: surface,
            border: border,
            isDark: isDark,
            onChanged: onGenderChanged,
          ),
          SizedBox(height: compact ? 6 : 10),
          ScaleTransition(
            scale: bounceScale,
            child: ClayAvatarView(
              config: _activeConfig,
              mood: activeGender == AvatarGender.female
                  ? previewMood
                  : MascotMoodState.sparklingHappy,
              size: compact ? 76 : 136,
              enableBlink: true,
              badgeEmoji: activeGender == AvatarGender.female
                  ? previewMood.badgeEmoji
                  : null,
              semanticsLabel: activeGender == AvatarGender.female
                  ? 'Pratinjau avatar wanita'
                  : 'Pratinjau avatar pria',
            ),
          ),
          if (!compact && activeGender == AvatarGender.female) ...[
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < MascotMoodState.values.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    _MoodPreviewChip(
                      mood: MascotMoodState.values[i],
                      label: _moodLabels[MascotMoodState.values[i]] ??
                          MascotMoodState.values[i].statusLabel,
                      selected: previewMood == MascotMoodState.values[i],
                      primary: primary,
                      surface: surface,
                      border: border,
                      isDark: isDark,
                      onTap: () => onMoodChanged(MascotMoodState.values[i]),
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (!compact) ...[
            const SizedBox(height: 6),
            _CoupleTwinningPill(
              femaleDraft: femaleDraft,
              maleDraft: maleDraft,
              accent: accent,
              surface: surface,
              border: border,
              isDark: isDark,
              onTap: onOpenTwinning,
            ),
          ],
        ],
      ),
    );
  }
}

class _GenderTogglePill extends StatelessWidget {
  const _GenderTogglePill({
    required this.activeGender,
    required this.primary,
    required this.surface,
    required this.border,
    required this.isDark,
    required this.onChanged,
  });

  final AvatarGender activeGender;
  final Color primary;
  final Color surface;
  final Color border;
  final bool isDark;
  final ValueChanged<AvatarGender> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: surface.withValues(alpha: isDark ? 0.92 : 0.95),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _GenderSegmentButton(
              key: const Key('studioGenderFemale'),
              icon: Icons.face_3_rounded,
              label: 'Avatar Wanita',
              selected: activeGender == AvatarGender.female,
              primary: primary,
              isDark: isDark,
              onTap: () => onChanged(AvatarGender.female),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _GenderSegmentButton(
              key: const Key('studioGenderMale'),
              icon: Icons.face_rounded,
              label: 'Avatar Pria',
              selected: activeGender == AvatarGender.male,
              primary: primary,
              isDark: isDark,
              onTap: () => onChanged(AvatarGender.male),
            ),
          ),
        ],
      ),
    );
  }
}

class _GenderSegmentButton extends StatelessWidget {
  const _GenderSegmentButton({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.primary,
    required this.isDark,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Color primary;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected
        ? (isDark ? const Color(0xFF160F1A) : Colors.white)
        : (isDark ? const Color(0xFFE2D8EA) : const Color(0xFF475569));

    final animDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);

    return Semantics(
      selected: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: AnimatedContainer(
            duration: animDuration,
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? primary : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: fg),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MoodPreviewChip extends StatelessWidget {
  const _MoodPreviewChip({
    required this.mood,
    required this.label,
    required this.selected,
    required this.primary,
    required this.surface,
    required this.border,
    required this.isDark,
    required this.onTap,
  });

  final MascotMoodState mood;
  final String label;
  final bool selected;
  final Color primary;
  final Color surface;
  final Color border;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textColor = selected
        ? (isDark ? const Color(0xFFFBCFE8) : primary)
        : (isDark ? const Color(0xFFE2D8EA) : const Color(0xFF334155));
    final animDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160);

    return Semantics(
      selected: selected,
      button: true,
      label: 'Pratinjau suasana $label',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key('previewMood_${mood.name}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: AnimatedContainer(
            duration: animDuration,
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: selected
                  ? Color.alphaBlend(
                      primary.withValues(alpha: isDark ? 0.22 : 0.12),
                      surface,
                    )
                  : surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? primary : border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Center(
              child: Text(
                '${mood.badgeEmoji} $label',
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: textColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CoupleTwinningPill extends StatelessWidget {
  const _CoupleTwinningPill({
    required this.femaleDraft,
    required this.maleDraft,
    required this.accent,
    required this.surface,
    required this.border,
    required this.isDark,
    required this.onTap,
  });

  final AvatarConfig femaleDraft;
  final AvatarConfig maleDraft;
  final Color accent;
  final Color surface;
  final Color border;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Couple Twinning',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('coupleTwinningBtn'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: accent.withValues(alpha: isDark ? 0.55 : 0.35),
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 38,
                  height: 22,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      ClayAvatarView(
                        config: femaleDraft,
                        size: 22,
                        showRing: true,
                      ),
                      Positioned(
                        left: 16,
                        child: ClayAvatarView(
                          config: maleDraft,
                          size: 22,
                          showRing: true,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Couple Twinning 💕',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                Icon(Icons.chevron_right_rounded, size: 18, color: accent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
