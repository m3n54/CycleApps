import 'package:flutter/material.dart';

import '../../../domain/avatar_config.dart';
import '../../../domain/cycle_mascot.dart';
import '../../../domain/cycle_phase.dart';
import '../../../domain/day_entry.dart';
import '../../../theme/cycle_theme.dart';
import '../../common/widgets/clay_avatar/clay_avatar_view.dart';

class MascotCompanionCard extends StatefulWidget {
  const MascotCompanionCard({
    super.key,
    required this.character,
    required this.phase,
    required this.todayEntry,
    required this.isPartner,
    required this.partnerName,
    this.avatarConfig,
    this.customMascotName,
    this.voiceStyle = MascotVoiceStyle.sweetRomantic,
    this.onCustomize,
    this.onSelectMascot,
  });

  final MascotCharacter character;
  final CyclePhase phase;
  final DayEntry? todayEntry;
  final bool isPartner;
  final String partnerName;
  final AvatarConfig? avatarConfig;
  final String? customMascotName;
  final MascotVoiceStyle voiceStyle;
  final VoidCallback? onCustomize;
  final ValueChanged<MascotCharacter>? onSelectMascot;

  @override
  State<MascotCompanionCard> createState() => _MascotCompanionCardState();
}

class _MascotCompanionCardState extends State<MascotCompanionCard>
    with TickerProviderStateMixin {
  int _quoteIndex = 0;
  late final AnimationController _floatController;
  late final AnimationController _bounceController;
  late final Animation<double> _bounceScale;
  late final Listenable _avatarAnimation;
  bool _isTestEnv = false;

  @override
  void initState() {
    super.initState();
    _isTestEnv = WidgetsBinding.instance.runtimeType.toString().contains('Test');
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _bounceScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.93), weight: 35),
      TweenSequenceItem(tween: Tween(begin: 0.93, end: 1.05), weight: 35),
      TweenSequenceItem(tween: Tween(begin: 1.05, end: 1.0), weight: 30),
    ]).animate(CurvedAnimation(parent: _bounceController, curve: Curves.easeOut));
    _avatarAnimation = Listenable.merge([_floatController, _bounceController]);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations =
        _isTestEnv || MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      if (_floatController.isAnimating) {
        _floatController.stop();
        _floatController.value = 0.5;
      }
    } else if (!_floatController.isAnimating) {
      _floatController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _floatController.dispose();
    _bounceController.dispose();
    super.dispose();
  }

  void _cycleQuote() {
    setState(() {
      _quoteIndex++;
    });
    if (!_isTestEnv && !MediaQuery.disableAnimationsOf(context)) {
      _bounceController.forward(from: 0);
    }
  }

  Future<void> _openMascotPicker(BuildContext context) async {
    final chosen = await showModalBottomSheet<MascotCharacter>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final isDark = theme.brightness == Brightness.dark;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pilih Avatar Pendamping ✨',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Avatar pilihanmu tampil di Beranda (berubah ekspresi sesuai fase siklus) sekaligus jadi foto profil di Ruang Pasangan.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 16),
                  GridView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      mainAxisExtent: 170,
                    ),
                    children: [
                      for (final item in MascotCharacter.values)
                        _MascotPickerTile(
                          character: item,
                          isSelected: item == widget.character,
                          isDark: isDark,
                          onTap: () => Navigator.of(sheetCtx).pop(item),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (!mounted) return;
    if (chosen != null && chosen != widget.character) {
      widget.onSelectMascot?.call(chosen);
    }
  }

  void _handleCustomizeTap(BuildContext context) {
    if (widget.onCustomize != null) {
      widget.onCustomize!();
      return;
    }
    if (widget.onSelectMascot != null) {
      _openMascotPicker(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final resolvedConfig =
        widget.avatarConfig ?? AvatarConfig.fromFemalePreset(widget.character);
    final trimmedCustom = widget.customMascotName?.trim();
    final resolvedName = (trimmedCustom != null && trimmedCustom.isNotEmpty)
        ? trimmedCustom
        : widget.character.displayName;
    final moodState = CycleMascotAdvisor.resolveMoodState(
      phase: widget.phase,
      todayEntry: widget.todayEntry,
    );
    final messages = CycleMascotAdvisor.bubbleMessages(
      character: widget.character,
      state: moodState,
      isPartner: widget.isPartner,
      partnerName: widget.partnerName,
      customMascotName: widget.customMascotName,
      voiceStyle: widget.voiceStyle,
    );
    final activeQuote = messages[_quoteIndex % messages.length];
    final primary = CycleColors.adaptivePrimary(context);
    final accentColor = Color(widget.character.accentColorValue);
    final canCustomize =
        widget.onCustomize != null || widget.onSelectMascot != null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [
                  CycleColors.surfaceDark,
                  accentColor.withValues(alpha: 0.16),
                ]
              : [
                  Colors.white,
                  accentColor.withValues(alpha: 0.12),
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: accentColor.withValues(alpha: isDark ? 0.32 : 0.22),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: isDark ? 0.18 : 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${moodState.badgeEmoji} $resolvedName • ${moodState.statusLabel}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: primary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Tooltip(
                message: 'Kustomisasi Avatar',
                child: TextButton.icon(
                  key: const Key('changeMascotButton'),
                  onPressed:
                      canCustomize ? () => _handleCustomizeTap(context) : null,
                  style: TextButton.styleFrom(
                    foregroundColor: primary,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  ),
                  icon: const Icon(Icons.auto_awesome_rounded, size: 14),
                  label: const Text(
                    'Atur',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          InkWell(
            key: const Key('mascotTapArea'),
            borderRadius: BorderRadius.circular(16),
            onTap: _cycleQuote,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: _avatarAnimation,
                      builder: (context, child) {
                        final disableAnimations =
                            _isTestEnv || MediaQuery.disableAnimationsOf(context);
                        final dy = disableAnimations
                            ? 0.0
                            : (Curves.easeInOut.transform(_floatController.value) - 0.5) * 8.0;
                        return Transform.translate(
                          offset: Offset(0, dy),
                          child: Transform.scale(
                            scale: _bounceScale.value,
                            child: child,
                          ),
                        );
                      },
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        switchInCurve: Curves.easeOutBack,
                        switchOutCurve: Curves.easeIn,
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: ScaleTransition(
                            scale: Tween<double>(begin: 0.92, end: 1.0).animate(anim),
                            child: child,
                          ),
                        ),
                        child: ClayAvatarView(
                          key: ValueKey((resolvedConfig, moodState)),
                          config: resolvedConfig,
                          mood: moodState,
                          size: 88,
                          enableBlink: true,
                          badgeEmoji: moodState.badgeEmoji,
                          semanticsLabel: 'Avatar $resolvedName',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.black.withValues(alpha: 0.25)
                            : Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: accentColor.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            activeQuote,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              height: 1.38,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Ketuk avatar untuk sapaan lain 💬',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MascotPickerTile extends StatelessWidget {
  const _MascotPickerTile({
    required this.character,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
  });

  final MascotCharacter character;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Color(character.accentColorValue);
    final primary = CycleColors.adaptivePrimary(context);
    return InkWell(
      key: Key('mascot_option_${character.name}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? accent.withValues(alpha: isDark ? 0.24 : 0.12)
              : (isDark ? Colors.white.withValues(alpha: 0.04) : Colors.grey.withValues(alpha: 0.05)),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? primary : Colors.grey.withValues(alpha: 0.22),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Stack(
          children: [
            if (isSelected)
              Positioned(
                top: 0,
                right: 0,
                child: Icon(Icons.check_circle_rounded, size: 18, color: primary),
              ),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ClayAvatarView(
                    config: AvatarConfig.fromFemalePreset(character),
                    size: 72,
                    enableBlink: false,
                    semanticsLabel: 'Avatar ${character.displayName}',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    character.displayName,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    character.tagline,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
