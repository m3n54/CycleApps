import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:siklus/domain/app_error.dart';
import 'package:siklus/domain/avatar_config.dart';
import 'package:siklus/domain/cycle_mascot.dart';
import 'package:siklus/domain/cycle_profile.dart';
import 'package:siklus/features/common/widgets/clay_avatar/clay_avatar_view.dart';
import 'package:siklus/features/common/widgets/clay_avatar/clay_palette.dart';
import 'package:siklus/state/providers.dart';
import 'package:siklus/theme/cycle_theme.dart';

import 'widgets/studio_category_panel.dart';
import 'widgets/studio_preview_stage.dart';

export 'widgets/studio_category_panel.dart' show StudioCategory;

/// Layar penuh Studio Avatar untuk mengkustomisasi avatar wanita & pria,
/// menyelaraskan gaya lewat Couple Twinning, serta mengatur nama dan gaya
/// sapaan maskot pendamping.
class AvatarStudioScreen extends ConsumerStatefulWidget {
  const AvatarStudioScreen({
    super.key,
    required this.profile,
    this.initialGender = AvatarGender.female,
  });

  final CycleProfile profile;
  final AvatarGender initialGender;

  static Future<void> open(
    BuildContext context, {
    required CycleProfile profile,
    AvatarGender initialGender = AvatarGender.female,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => AvatarStudioScreen(
          profile: profile,
          initialGender: initialGender,
        ),
      ),
    );
  }

  @override
  ConsumerState<AvatarStudioScreen> createState() => _AvatarStudioScreenState();
}

class _AvatarStudioScreenState extends ConsumerState<AvatarStudioScreen>
    with SingleTickerProviderStateMixin {
  final Random _random = Random();

  late final AvatarConfig _initialFemale;
  late final AvatarConfig _initialMale;
  late final String _initialMascotName;
  late final MascotVoiceStyle _initialVoiceStyle;

  late AvatarGender _activeGender;
  late AvatarConfig _femaleDraft;
  late AvatarConfig _maleDraft;
  late MascotMoodState _previewMood;
  late StudioCategory _activeCategory;
  late MascotVoiceStyle _voiceStyle;
  late final TextEditingController _mascotNameController;

  late final AnimationController _bounceController;
  late final Animation<double> _bounceScale;

  bool _isSaving = false;
  bool _allowPop = false;
  bool _hadNameDiff = false;

  bool get _hasChanges =>
      _femaleDraft != _initialFemale ||
      _maleDraft != _initialMale ||
      _mascotNameController.text.trim() != _initialMascotName ||
      _voiceStyle != _initialVoiceStyle;

  AvatarConfig get _activeDraft =>
      _activeGender == AvatarGender.female ? _femaleDraft : _maleDraft;

  @override
  void initState() {
    super.initState();
    _initialFemale = widget.profile.resolvedFemaleAvatar;
    _initialMale = widget.profile.resolvedMaleAvatar;
    _initialMascotName = widget.profile.mascotCustomName.trim();
    _initialVoiceStyle = widget.profile.mascotVoiceStyle;

    _activeGender = widget.initialGender;
    _femaleDraft = _initialFemale;
    _maleDraft = _initialMale;
    _previewMood = MascotMoodState.sparklingHappy;
    _activeCategory = StudioCategory.preset;
    _voiceStyle = _initialVoiceStyle;
    _mascotNameController = TextEditingController(text: _initialMascotName);

    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _bounceScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.06)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.06, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOutCubic)),
        weight: 55,
      ),
    ]).animate(_bounceController);
  }

  bool _disableAnimations = false;
  bool _isConfirmingDiscard = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disableAnimations = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    _mascotNameController.dispose();
    _bounceController.dispose();
    super.dispose();
  }

  void _triggerBounce() {
    if (!mounted || _disableAnimations) return;
    _bounceController.forward(from: 0);
  }

  void _updateActiveConfig(AvatarConfig next) {
    setState(() {
      if (_activeGender == AvatarGender.female) {
        _femaleDraft = next;
      } else {
        _maleDraft = next;
      }
    });
    _triggerBounce();
  }

  void _randomizeActive() {
    final previous = _activeDraft;
    final gender = _activeGender;
    _updateActiveConfig(previous.randomized(_random));
    _showUndoSnackBar('Gaya avatar diacak ✨', () {
      if (!mounted) return;
      setState(() {
        if (gender == AvatarGender.female) {
          _femaleDraft = previous;
        } else {
          _maleDraft = previous;
        }
      });
    });
  }

  void _resetActiveToPreset() {
    final previous = _activeDraft;
    final gender = _activeGender;
    final resetConfig = gender == AvatarGender.female
        ? AvatarConfig.fromFemalePreset(
            MascotCharacter.fromStorageKey(_femaleDraft.basePreset),
          )
        : AvatarConfig.fromMalePreset(
            PartnerAvatar.fromStorageKey(_maleDraft.basePreset),
          );
    if (resetConfig == previous) return;
    _updateActiveConfig(resetConfig);
    _showUndoSnackBar('Avatar dikembalikan ke preset bawaan.', () {
      if (!mounted) return;
      setState(() {
        if (gender == AvatarGender.female) {
          _femaleDraft = previous;
        } else {
          _maleDraft = previous;
        }
      });
    });
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _showUndoSnackBar(String message, VoidCallback onUndo) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: SnackBarAction(
            label: 'Urungkan',
            onPressed: onUndo,
          ),
        ),
      );
  }

  void _twinOutfitColor() {
    final source = _activeDraft;
    setState(() {
      _femaleDraft = _femaleDraft.matchOutfitColorFrom(source);
      _maleDraft = _maleDraft.matchOutfitColorFrom(source);
    });
    _triggerBounce();
    _showSnackBar('Warna baju pasangan berhasil disamakan! 💕');
  }

  void _twinBackdrop() {
    final source = _activeDraft;
    setState(() {
      _femaleDraft = _femaleDraft.matchBackdropFrom(source);
      _maleDraft = _maleDraft.matchBackdropFrom(source);
    });
    _triggerBounce();
    _showSnackBar('Tema latar pasangan berhasil disamakan! ✨');
  }

  Future<void> _openCoupleTwinningSheet() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = CycleColors.adaptivePrimary(context);
    final accent = CycleColors.adaptiveAccent(context);
    final surface = isDark ? CycleColors.surfaceDark : CycleColors.surfaceLight;
    final border = isDark ? CycleColors.borderDark : CycleColors.borderLight;
    final activeConfig = _activeDraft;
    final outfitSwatch = ClayPalette.outfit(activeConfig.outfitColor);
    final backdropColors = ClayPalette.backdrop(
      activeConfig.backdrop,
      isDark: isDark,
    );

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Couple Twinning 💕',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Serasikan warna baju atau tema latar medali kalian dalam satu ketukan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    color: isDark
                        ? const Color(0xFFCBD5E1)
                        : const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ClayAvatarView(
                      config: _femaleDraft,
                      mood: _previewMood,
                      size: 56,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Icon(
                        Icons.favorite_rounded,
                        size: 22,
                        color: primary,
                      ),
                    ),
                    ClayAvatarView(
                      config: _maleDraft,
                      mood: MascotMoodState.sparklingHappy,
                      size: 56,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _TwinningActionTile(
                  key: const Key('twinOutfitColorBtn'),
                  title: 'Samakan Warna Baju Pasangan',
                  subtitle:
                      'Pakai ${activeConfig.outfitColor.label} untuk kedua avatar',
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        center: const Alignment(-0.3, -0.35),
                        colors: [outfitSwatch.highlight, outfitSwatch.base],
                      ),
                      border: Border.all(
                        color: outfitSwatch.shadow.withValues(alpha: 0.45),
                      ),
                    ),
                  ),
                  accent: primary,
                  border: border,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _twinOutfitColor();
                  },
                ),
                const SizedBox(height: 10),
                _TwinningActionTile(
                  key: const Key('twinBackdropBtn'),
                  title: 'Samakan Tema Latar Medali',
                  subtitle:
                      'Pakai ${activeConfig.backdrop.label} untuk kedua avatar',
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [backdropColors.center, backdropColors.edge],
                      ),
                      border: Border.all(color: backdropColors.ring, width: 1.8),
                    ),
                  ),
                  accent: accent,
                  border: border,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _twinBackdrop();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<bool> _confirmDiscardChanges() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Buang Perubahan?'),
        content: const Text(
          'Perubahan avatar dan gaya sapaan yang belum disimpan akan hilang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Lanjut Edit'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Buang'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final femaleChanged = _femaleDraft != _initialFemale;
    final maleChanged = _maleDraft != _initialMale;
    final nameChanged = _mascotNameController.text.trim() != _initialMascotName;
    final voiceChanged = _voiceStyle != _initialVoiceStyle;
    if (!femaleChanged && !maleChanged && !nameChanged && !voiceChanged) {
      setState(() => _allowPop = true);
      Navigator.of(context).pop();
      return;
    }
    setState(() => _isSaving = true);
    try {
      await ref
          .read(profileRepositoryProvider)
          .updateAvatarStudio(
            profileId: widget.profile.id,
            femaleAvatar: _femaleDraft,
            maleAvatar: _maleDraft,
            mascotCustomName: _mascotNameController.text,
            mascotVoiceStyle: _voiceStyle,
            updateFemale: femaleChanged,
            updateMale: maleChanged,
            updateMascotName: nameChanged,
            updateVoiceStyle: voiceChanged,
          )
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _allowPop = true;
      });
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnackBar(
        appErrorMessage(e, fallback: 'Gagal menyimpan avatar. Coba lagi.'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = CycleColors.adaptivePrimary(context);
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 120;

    return PopScope(
      canPop: _allowPop || (!_hasChanges && !_isSaving),
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || _isSaving || _isConfirmingDiscard) return;
        _isConfirmingDiscard = true;
        try {
          final navigator = Navigator.of(context);
          final discard = await _confirmDiscardChanges();
          if (discard && mounted) {
            setState(() => _allowPop = true);
            navigator.pop();
          }
        } finally {
          _isConfirmingDiscard = false;
        }
      },
      child: Scaffold(
        appBar: AppBar(
          centerTitle: false,
          titleSpacing: 0,
          title: const Text(
            'Studio Avatar ✨',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          actions: [
            IconButton(
              key: const Key('randomizeAvatarBtn'),
              tooltip: 'Acak Gaya',
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.casino_outlined),
              onPressed: _isSaving ? null : _randomizeActive,
            ),
            IconButton(
              key: const Key('resetAvatarBtn'),
              tooltip: 'Kembalikan ke Preset',
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.restart_alt_rounded),
              onPressed: _isSaving ? null : _resetActiveToPreset,
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilledButton(
                key: const Key('saveAvatarStudioBtn'),
                onPressed: _isSaving ? null : _save,
                style: FilledButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor:
                      isDark ? const Color(0xFF160F1A) : Colors.white,
                  minimumSize: const Size(44, 36),
                  tapTargetSize: MaterialTapTargetSize.padded,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: const StadiumBorder(),
                ),
                child: _isSaving
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color:
                              isDark ? const Color(0xFF160F1A) : Colors.white,
                        ),
                      )
                    : const Text(
                        'Simpan',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ],
        ),
        body: AbsorbPointer(
          absorbing: _isSaving,
          child: SafeArea(
            top: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final useTwoPane = constraints.maxWidth >= 600;
                final compactStage = isKeyboardOpen ||
                    (!useTwoPane && constraints.maxHeight < 520) ||
                    (useTwoPane && constraints.maxHeight < 360);

                final previewStage = StudioPreviewStage(
                  activeGender: _activeGender,
                  femaleDraft: _femaleDraft,
                  maleDraft: _maleDraft,
                  previewMood: _previewMood,
                  bounceScale: _bounceScale,
                  compact: compactStage,
                  onGenderChanged: (gender) {
                    if (_activeGender == gender) return;
                    setState(() => _activeGender = gender);
                    _triggerBounce();
                  },
                  onMoodChanged: (mood) {
                    setState(() => _previewMood = mood);
                    _triggerBounce();
                  },
                  onOpenTwinning: _openCoupleTwinningSheet,
                );

                final categoryPanel = StudioCategoryPanel(
                  activeGender: _activeGender,
                  activeCategory: _activeCategory,
                  femaleDraft: _femaleDraft,
                  maleDraft: _maleDraft,
                  previewMood: _previewMood,
                  partnerName: widget.profile.partnerName,
                  mascotNameController: _mascotNameController,
                  mascotVoiceStyle: _voiceStyle,
                  onCategoryChanged: (category) {
                    setState(() => _activeCategory = category);
                  },
                  onFemalePresetSelected: (character) {
                    setState(() {
                      _femaleDraft = AvatarConfig.fromFemalePreset(character);
                    });
                    _triggerBounce();
                  },
                  onMalePresetSelected: (partner) {
                    setState(() {
                      _maleDraft = AvatarConfig.fromMalePreset(partner);
                    });
                    _triggerBounce();
                  },
                  onUpdateActiveConfig: _updateActiveConfig,
                  onMascotNameChanged: (value) {
                    final nowDiff = value.trim() != _initialMascotName;
                    if (nowDiff != _hadNameDiff) {
                      setState(() => _hadNameDiff = nowDiff);
                    }
                  },
                  onVoiceStyleChanged: (style) {
                    setState(() => _voiceStyle = style);
                  },
                );

                if (useTwoPane) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: constraints.maxWidth >= 900 ? 340 : 280,
                        child: SingleChildScrollView(child: previewStage),
                      ),
                      VerticalDivider(
                        width: 1,
                        color: isDark
                            ? CycleColors.borderDark
                            : CycleColors.borderLight,
                      ),
                      Expanded(child: categoryPanel),
                    ],
                  );
                }

                return Column(
                  children: [
                    previewStage,
                    Expanded(child: categoryPanel),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _TwinningActionTile extends StatelessWidget {
  const _TwinningActionTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.leading,
    required this.accent,
    required this.border,
    required this.isDark,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final Widget leading;
  final Color accent;
  final Color border;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          constraints: const BoxConstraints(minHeight: 68),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              leading,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? const Color(0xFFCBD5E1)
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}
