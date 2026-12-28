import 'package:flutter/material.dart';
import 'package:siklus/domain/avatar_config.dart';
import 'package:siklus/domain/cycle_mascot.dart';
import 'package:siklus/features/common/widgets/clay_avatar/clay_avatar_view.dart';
import 'package:siklus/features/common/widgets/clay_avatar/clay_palette.dart';
import 'package:siklus/theme/cycle_theme.dart';

/// Kategori kustomisasi pada panel bawah `AvatarStudioScreen`.
enum StudioCategory {
  preset(label: 'Preset', icon: Icons.auto_awesome_rounded),
  skin(label: 'Kulit', icon: Icons.palette_outlined),
  hair(label: 'Rambut', icon: Icons.content_cut_rounded),
  outfit(label: 'Pakaian', icon: Icons.checkroom_rounded),
  face(label: 'Wajah', icon: Icons.tag_faces_rounded),
  accessory(label: 'Aksesoris', icon: Icons.diamond_outlined),
  backdrop(label: 'Latar', icon: Icons.gradient_rounded),
  voice(label: 'Sapaan', icon: Icons.chat_bubble_outline_rounded);

  const StudioCategory({
    required this.label,
    required this.icon,
  });

  final String label;
  final IconData icon;
}

/// Panel kategori scrollable pada `AvatarStudioScreen` untuk memilih preset,
/// warna kulit, rambut, pakaian, detail wajah, aksesori, latar medali, serta
/// personalisasi nama dan gaya suara maskot.
class StudioCategoryPanel extends StatelessWidget {
  const StudioCategoryPanel({
    super.key,
    required this.activeGender,
    required this.activeCategory,
    required this.femaleDraft,
    required this.maleDraft,
    required this.previewMood,
    required this.partnerName,
    required this.mascotNameController,
    required this.mascotVoiceStyle,
    required this.onCategoryChanged,
    required this.onFemalePresetSelected,
    required this.onMalePresetSelected,
    required this.onUpdateActiveConfig,
    required this.onMascotNameChanged,
    required this.onVoiceStyleChanged,
  });

  final AvatarGender activeGender;
  final StudioCategory activeCategory;
  final AvatarConfig femaleDraft;
  final AvatarConfig maleDraft;
  final MascotMoodState previewMood;
  final String partnerName;
  final TextEditingController mascotNameController;
  final MascotVoiceStyle mascotVoiceStyle;
  final ValueChanged<StudioCategory> onCategoryChanged;
  final ValueChanged<MascotCharacter> onFemalePresetSelected;
  final ValueChanged<PartnerAvatar> onMalePresetSelected;
  final ValueChanged<AvatarConfig> onUpdateActiveConfig;
  final ValueChanged<String> onMascotNameChanged;
  final ValueChanged<MascotVoiceStyle> onVoiceStyleChanged;

  AvatarConfig get _activeDraft =>
      activeGender == AvatarGender.female ? femaleDraft : maleDraft;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = CycleColors.adaptivePrimary(context);
    final accent = CycleColors.adaptiveAccent(context);
    final surface = isDark ? CycleColors.surfaceDark : CycleColors.surfaceLight;
    final border = isDark ? CycleColors.borderDark : CycleColors.borderLight;

    return Column(
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: surface,
            border: Border(bottom: BorderSide(color: border)),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              children: [
                for (var i = 0; i < StudioCategory.values.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  _CategoryTabChip(
                    category: StudioCategory.values[i],
                    selected: activeCategory == StudioCategory.values[i],
                    primary: primary,
                    border: border,
                    isDark: isDark,
                    onTap: () => onCategoryChanged(StudioCategory.values[i]),
                  ),
                ],
              ],
            ),
          ),
        ),
        Expanded(
          child: _buildCategoryContainer(
            context,
            isDark: isDark,
            primary: primary,
            accent: accent,
            surface: surface,
            border: border,
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryContainer(
    BuildContext context, {
    required bool isDark,
    required Color primary,
    required Color accent,
    required Color surface,
    required Color border,
  }) {
    final draft = _activeDraft;
    // Tab Face & Accessory memakai GridView.builder lazy agar tidak merender
    // seluruh kartu mini avatar serentak dalam 1 frame.
    if (activeCategory == StudioCategory.accessory) {
      return _buildLazyAvatarOptionTab(
        key: ValueKey((activeGender, activeCategory)),
        title: 'Aksesoris',
        itemCount: AvatarAccessory.values.length,
        isDark: isDark,
        itemBuilder: (context, index) {
          final accessory = AvatarAccessory.values[index];
          return _MiniAvatarOptionCard(
            config: draft.copyWith(accessory: accessory),
            mood: MascotMoodState.sparklingHappy,
            label: accessory.label,
            selected: draft.accessory == accessory,
            primary: primary,
            surface: surface,
            border: border,
            isDark: isDark,
            onTap: () => onUpdateActiveConfig(
              draft.copyWith(accessory: accessory),
            ),
          );
        },
      );
    }
    if (activeCategory == StudioCategory.face) {
      final details = AvatarFaceDetail.forGender(activeGender);
      return _buildLazyAvatarOptionTab(
        key: ValueKey((activeGender, activeCategory)),
        title: 'Detail Wajah',
        itemCount: details.length,
        isDark: isDark,
        itemBuilder: (context, index) {
          final detail = details[index];
          return _MiniAvatarOptionCard(
            config: draft.copyWith(faceDetail: detail),
            mood: MascotMoodState.sparklingHappy,
            label: detail.label,
            selected: draft.faceDetail == detail,
            primary: primary,
            surface: surface,
            border: border,
            isDark: isDark,
            onTap: () => onUpdateActiveConfig(
              draft.copyWith(faceDetail: detail),
            ),
          );
        },
      );
    }

    return SingleChildScrollView(
      key: ValueKey((activeGender, activeCategory)),
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 24),
      child: _buildCategoryBody(
        context,
        isDark: isDark,
        primary: primary,
        accent: accent,
        surface: surface,
        border: border,
      ),
    );
  }

  Widget _buildLazyAvatarOptionTab({
    required Key key,
    required String title,
    required int itemCount,
    required bool isDark,
    required IndexedWidgetBuilder itemBuilder,
  }) {
    return Padding(
      key: key,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(title: title, isDark: isDark),
          const SizedBox(height: 10),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 420 ? 3 : 2;
                return GridView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    mainAxisExtent: 112,
                  ),
                  itemCount: itemCount,
                  itemBuilder: itemBuilder,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryBody(
    BuildContext context, {
    required bool isDark,
    required Color primary,
    required Color accent,
    required Color surface,
    required Color border,
  }) {
    final draft = _activeDraft;
    return switch (activeCategory) {
      StudioCategory.preset => _buildPresetTab(
          draft: draft,
          isDark: isDark,
          primary: primary,
          surface: surface,
          border: border,
        ),
      StudioCategory.skin => _buildSkinTab(
          draft: draft,
          isDark: isDark,
          primary: primary,
          surface: surface,
          border: border,
        ),
      StudioCategory.hair => _buildHairTab(
          draft: draft,
          isDark: isDark,
          primary: primary,
          surface: surface,
          border: border,
        ),
      StudioCategory.outfit => _buildOutfitTab(
          draft: draft,
          isDark: isDark,
          primary: primary,
          surface: surface,
          border: border,
        ),
      StudioCategory.face => _buildFaceTab(
          draft: draft,
          isDark: isDark,
          primary: primary,
          surface: surface,
          border: border,
        ),
      StudioCategory.accessory => _buildAccessoryTab(
          draft: draft,
          isDark: isDark,
          primary: primary,
          surface: surface,
          border: border,
        ),
      StudioCategory.backdrop => _buildBackdropTab(
          draft: draft,
          isDark: isDark,
          primary: primary,
          surface: surface,
          border: border,
        ),
      StudioCategory.voice => _buildVoiceTab(
          context,
          isDark: isDark,
          primary: primary,
          accent: accent,
          surface: surface,
          border: border,
        ),
    };
  }

  Widget _buildPresetTab({
    required AvatarConfig draft,
    required bool isDark,
    required Color primary,
    required Color surface,
    required Color border,
  }) {
    final title = activeGender == AvatarGender.female
        ? 'Pilih Preset Karakter Wanita'
        : 'Pilih Preset Karakter Pria';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title: title, isDark: isDark),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            const spacing = 10.0;
            final columns = constraints.maxWidth >= 520 ? 4 : 2;
            final itemWidth =
                (constraints.maxWidth - spacing * (columns - 1)) / columns;

            if (activeGender == AvatarGender.female) {
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final character in MascotCharacter.values)
                    SizedBox(
                      width: itemWidth,
                      child: _PresetCard(
                        config: AvatarConfig.fromFemalePreset(character),
                        mood: previewMood,
                        title: character.displayName,
                        subtitle: character.tagline,
                        selected: draft.basePreset == character.name,
                        primary: primary,
                        surface: surface,
                        border: border,
                        isDark: isDark,
                        onTap: () => onFemalePresetSelected(character),
                      ),
                    ),
                ],
              );
            }

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final partner in PartnerAvatar.values)
                  SizedBox(
                    width: itemWidth,
                    child: _PresetCard(
                      config: AvatarConfig.fromMalePreset(partner),
                      mood: MascotMoodState.sparklingHappy,
                      title: partner.displayName,
                      subtitle: partner.tagline,
                      selected: draft.basePreset == partner.name,
                      primary: primary,
                      surface: surface,
                      border: border,
                      isDark: isDark,
                      onTap: () => onMalePresetSelected(partner),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildSkinTab({
    required AvatarConfig draft,
    required bool isDark,
    required Color primary,
    required Color surface,
    required Color border,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(
          title: 'Warna Kulit • ${draft.skinTone.label}',
          isDark: isDark,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 12,
          children: [
            for (final tone in AvatarSkinTone.values)
              _LabeledColorSwatch(
                key: Key('skinTone_${tone.name}'),
                color: ClayPalette.skin(tone).base,
                highlight: ClayPalette.skin(tone).highlight,
                label: tone.label,
                selected: draft.skinTone == tone,
                primary: primary,
                surface: surface,
                border: border,
                isDark: isDark,
                onTap: () => onUpdateActiveConfig(
                  draft.copyWith(skinTone: tone),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildHairTab({
    required AvatarConfig draft,
    required bool isDark,
    required Color primary,
    required Color surface,
    required Color border,
  }) {
    final hairStyles = AvatarHairStyle.forGender(activeGender);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title: 'Model Rambut', isDark: isDark),
        const SizedBox(height: 10),
        _OptionCardGrid(
          children: [
            for (final style in hairStyles)
              _MiniAvatarOptionCard(
                config: draft.copyWith(hairStyle: style),
                mood: MascotMoodState.sparklingHappy,
                label: style.label,
                selected: draft.hairStyle == style,
                primary: primary,
                surface: surface,
                border: border,
                isDark: isDark,
                onTap: () => onUpdateActiveConfig(
                  draft.copyWith(hairStyle: style),
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        _SectionTitle(
          title: 'Warna Rambut • ${draft.hairColor.label}',
          isDark: isDark,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final color in AvatarHairColor.values)
              _CircularColorSwatch(
                key: Key('hairColor_${color.name}'),
                color: ClayPalette.hair(color).base,
                highlight: ClayPalette.hair(color).highlight,
                tooltip: color.label,
                selected: draft.hairColor == color,
                primary: primary,
                border: border,
                size: 44,
                onTap: () => onUpdateActiveConfig(
                  draft.copyWith(hairColor: color),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildOutfitTab({
    required AvatarConfig draft,
    required bool isDark,
    required Color primary,
    required Color surface,
    required Color border,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title: 'Model Pakaian', isDark: isDark),
        const SizedBox(height: 10),
        _OptionCardGrid(
          children: [
            for (final style in AvatarOutfitStyle.values)
              _MiniAvatarOptionCard(
                config: draft.copyWith(outfitStyle: style),
                mood: MascotMoodState.sparklingHappy,
                label: style.label,
                selected: draft.outfitStyle == style,
                primary: primary,
                surface: surface,
                border: border,
                isDark: isDark,
                onTap: () => onUpdateActiveConfig(
                  draft.copyWith(outfitStyle: style),
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        _SectionTitle(
          title: 'Warna Pakaian • ${draft.outfitColor.label}',
          isDark: isDark,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final color in AvatarOutfitColor.values)
              _CircularColorSwatch(
                key: Key('outfitColor_${color.name}'),
                color: ClayPalette.outfit(color).base,
                highlight: ClayPalette.outfit(color).highlight,
                tooltip: color.label,
                selected: draft.outfitColor == color,
                primary: primary,
                border: border,
                size: 44,
                onTap: () => onUpdateActiveConfig(
                  draft.copyWith(outfitColor: color),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildFaceTab({
    required AvatarConfig draft,
    required bool isDark,
    required Color primary,
    required Color surface,
    required Color border,
  }) {
    final details = AvatarFaceDetail.forGender(activeGender);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title: 'Detail Wajah', isDark: isDark),
        const SizedBox(height: 10),
        _OptionCardGrid(
          children: [
            for (final detail in details)
              _MiniAvatarOptionCard(
                config: draft.copyWith(faceDetail: detail),
                mood: activeGender == AvatarGender.female
                    ? previewMood
                    : MascotMoodState.sparklingHappy,
                label: detail.label,
                selected: draft.faceDetail == detail,
                primary: primary,
                surface: surface,
                border: border,
                isDark: isDark,
                onTap: () => onUpdateActiveConfig(
                  draft.copyWith(faceDetail: detail),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildAccessoryTab({
    required AvatarConfig draft,
    required bool isDark,
    required Color primary,
    required Color surface,
    required Color border,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title: 'Aksesoris', isDark: isDark),
        const SizedBox(height: 10),
        _OptionCardGrid(
          children: [
            for (final accessory in AvatarAccessory.values)
              _MiniAvatarOptionCard(
                config: draft.copyWith(accessory: accessory),
                mood: activeGender == AvatarGender.female
                    ? previewMood
                    : MascotMoodState.sparklingHappy,
                label: accessory.label,
                selected: draft.accessory == accessory,
                primary: primary,
                surface: surface,
                border: border,
                isDark: isDark,
                onTap: () => onUpdateActiveConfig(
                  draft.copyWith(accessory: accessory),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildBackdropTab({
    required AvatarConfig draft,
    required bool isDark,
    required Color primary,
    required Color surface,
    required Color border,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title: 'Tema Latar Medali', isDark: isDark),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            const spacing = 10.0;
            final columns = constraints.maxWidth >= 420 ? 3 : 2;
            final itemWidth =
                (constraints.maxWidth - spacing * (columns - 1)) / columns;

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final theme in AvatarBackdrop.values)
                  SizedBox(
                    width: itemWidth,
                    child: _BackdropCard(
                      theme: theme,
                      selected: draft.backdrop == theme,
                      primary: primary,
                      surface: surface,
                      border: border,
                      isDark: isDark,
                      onTap: () => onUpdateActiveConfig(
                        draft.copyWith(backdrop: theme),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildVoiceTab(
    BuildContext context, {
    required bool isDark,
    required Color primary,
    required Color accent,
    required Color surface,
    required Color border,
  }) {
    final baseCharacter = MascotCharacter.fromStorageKey(femaleDraft.basePreset);
    final secondaryText =
        isDark ? const Color(0xFFCBD5E1) : const Color(0xFF64748B);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (activeGender == AvatarGender.male) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: accent.withValues(alpha: isDark ? 0.4 : 0.25),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, size: 18, color: accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Pengaturan nama & gaya sapaan berlaku untuk maskot pendamping di Beranda.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.35,
                      color: isDark
                          ? const Color(0xFFEDE9FE)
                          : const Color(0xFF334155),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        _SectionTitle(title: 'Nama Panggilan Maskot', isDark: isDark),
        const SizedBox(height: 8),
        TextField(
          key: const Key('mascotCustomNameInput'),
          controller: mascotNameController,
          maxLength: 24,
          textInputAction: TextInputAction.done,
          onChanged: onMascotNameChanged,
          decoration: InputDecoration(
            hintText: 'Kosongkan untuk pakai nama bawaan',
            filled: true,
            fillColor: surface,
            prefixIcon: Icon(Icons.favorite_outline_rounded, color: primary),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: primary, width: 1.6),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _SectionTitle(title: 'Gaya Sapaan Maskot', isDark: isDark),
        const SizedBox(height: 8),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: mascotNameController,
          builder: (context, textValue, _) {
            final customName = textValue.text.trim();
            final resolvedName =
                customName.isNotEmpty ? customName : baseCharacter.displayName;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < MascotVoiceStyle.values.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  Builder(
                    builder: (_) {
                      final style = MascotVoiceStyle.values[i];
                      final quotes = CycleMascotAdvisor.bubbleMessages(
                        character: baseCharacter,
                        state: previewMood,
                        isPartner: false,
                        partnerName: partnerName,
                        customMascotName: customName,
                        voiceStyle: style,
                      );
                      final sampleQuote = quotes.firstWhere(
                        (q) => q.contains(resolvedName),
                        orElse: () => quotes.first,
                      );
                      return _VoiceStyleCard(
                        key: Key('voiceStyle_${style.name}'),
                        style: style,
                        sampleQuote: sampleQuote,
                        selected: mascotVoiceStyle == style,
                        primary: primary,
                        surface: surface,
                        border: border,
                        secondaryText: secondaryText,
                        isDark: isDark,
                        onTap: () => onVoiceStyleChanged(style),
                      );
                    },
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _CategoryTabChip extends StatelessWidget {
  const _CategoryTabChip({
    required this.category,
    required this.selected,
    required this.primary,
    required this.border,
    required this.isDark,
    required this.onTap,
  });

  final StudioCategory category;
  final bool selected;
  final Color primary;
  final Color border;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected
        ? (isDark ? const Color(0xFF160F1A) : Colors.white)
        : (isDark ? const Color(0xFFE2D8EA) : const Color(0xFF475569));

    return Semantics(
      selected: selected,
      button: true,
      label: 'Kategori ${category.label}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key('studioCategory_${category.name}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? primary : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? primary : border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(category.icon, size: 16, color: fg),
                const SizedBox(width: 6),
                Text(
                  category.label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: fg,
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.isDark,
  });

  final String title;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: isDark ? Colors.white : const Color(0xFF1E1B2E),
      ),
    );
  }
}

class _OptionCardGrid extends StatelessWidget {
  const _OptionCardGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 10.0;
        final columns = constraints.maxWidth >= 420 ? 3 : 2;
        final itemWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final child in children)
              SizedBox(width: itemWidth, child: child),
          ],
        );
      },
    );
  }
}

class _PresetCard extends StatelessWidget {
  const _PresetCard({
    required this.config,
    required this.mood,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.primary,
    required this.surface,
    required this.border,
    required this.isDark,
    required this.onTap,
  });

  final AvatarConfig config;
  final MascotMoodState mood;
  final String title;
  final String subtitle;
  final bool selected;
  final Color primary;
  final Color surface;
  final Color border;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      label: 'Preset $title',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            constraints: const BoxConstraints(minHeight: 112),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            decoration: BoxDecoration(
              color: selected
                  ? primary.withValues(alpha: isDark ? 0.18 : 0.08)
                  : surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected ? primary : border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ClayAvatarView(
                      config: config,
                      mood: mood,
                      size: 56,
                      showRing: true,
                    ),
                    if (selected)
                      Positioned(
                        right: -4,
                        top: -4,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: primary,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.check_rounded,
                            size: 13,
                            color: isDark
                                ? const Color(0xFF160F1A)
                                : Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? primary
                        : (isDark ? Colors.white : const Color(0xFF0F172A)),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.25,
                    color: isDark
                        ? const Color(0xFFCBD5E1)
                        : const Color(0xFF64748B),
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

class _MiniAvatarOptionCard extends StatelessWidget {
  const _MiniAvatarOptionCard({
    required this.config,
    required this.mood,
    required this.label,
    required this.selected,
    required this.primary,
    required this.surface,
    required this.border,
    required this.isDark,
    required this.onTap,
  });

  final AvatarConfig config;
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
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            constraints: const BoxConstraints(minHeight: 88),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: BoxDecoration(
              color: selected
                  ? primary.withValues(alpha: isDark ? 0.18 : 0.08)
                  : surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? primary : border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClayAvatarView(
                  config: config,
                  mood: mood,
                  size: 44,
                  showRing: selected,
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.2,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? primary
                        : (isDark
                            ? const Color(0xFFE2D8EA)
                            : const Color(0xFF334155)),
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

class _LabeledColorSwatch extends StatelessWidget {
  const _LabeledColorSwatch({
    super.key,
    required this.color,
    required this.highlight,
    required this.label,
    required this.selected,
    required this.primary,
    required this.surface,
    required this.border,
    required this.isDark,
    required this.onTap,
  });

  final Color color;
  final Color highlight;
  final String label;
  final bool selected;
  final Color primary;
  final Color surface;
  final Color border;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final checkColor =
        ThemeData.estimateBrightnessForColor(color) == Brightness.dark
            ? Colors.white
            : const Color(0xFF1E1B2E);

    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: 86,
            constraints: const BoxConstraints(minHeight: 88),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            decoration: BoxDecoration(
              color: selected
                  ? primary.withValues(alpha: isDark ? 0.18 : 0.08)
                  : surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? primary : border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: const Alignment(-0.3, -0.35),
                      colors: [highlight, color],
                    ),
                    border: Border.all(
                      color: selected
                          ? primary
                          : Colors.black.withValues(alpha: 0.12),
                      width: selected ? 2.2 : 1,
                    ),
                  ),
                  child: selected
                      ? Icon(Icons.check_rounded, size: 22, color: checkColor)
                      : null,
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.2,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? primary
                        : (isDark
                            ? const Color(0xFFE2D8EA)
                            : const Color(0xFF334155)),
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

class _CircularColorSwatch extends StatelessWidget {
  const _CircularColorSwatch({
    super.key,
    required this.color,
    required this.highlight,
    required this.tooltip,
    required this.selected,
    required this.primary,
    required this.border,
    required this.size,
    required this.onTap,
  });

  final Color color;
  final Color highlight;
  final String tooltip;
  final bool selected;
  final Color primary;
  final Color border;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final checkColor =
        ThemeData.estimateBrightnessForColor(color) == Brightness.dark
            ? Colors.white
            : const Color(0xFF1E1B2E);

    return Tooltip(
      message: tooltip,
      child: Semantics(
        selected: selected,
        button: true,
        label: tooltip,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Container(
              width: size,
              height: size,
              padding: EdgeInsets.all(selected ? 3 : 1),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? primary : border,
                  width: selected ? 2.4 : 1.2,
                ),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: const Alignment(-0.3, -0.35),
                    colors: [highlight, color],
                  ),
                ),
                child: selected
                    ? Icon(Icons.check_rounded, size: 18, color: checkColor)
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BackdropCard extends StatelessWidget {
  const _BackdropCard({
    required this.theme,
    required this.selected,
    required this.primary,
    required this.surface,
    required this.border,
    required this.isDark,
    required this.onTap,
  });

  final AvatarBackdrop theme;
  final bool selected;
  final Color primary;
  final Color surface;
  final Color border;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = ClayPalette.backdrop(theme, isDark: isDark);
    final checkColor =
        ThemeData.estimateBrightnessForColor(colors.center) == Brightness.dark
            ? Colors.white
            : const Color(0xFF1E1B2E);

    return Semantics(
      selected: selected,
      button: true,
      label: theme.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            constraints: const BoxConstraints(minHeight: 84),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: selected
                  ? primary.withValues(alpha: isDark ? 0.18 : 0.08)
                  : surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? primary : border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 44,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: RadialGradient(
                      center: const Alignment(0, -0.15),
                      radius: 0.9,
                      colors: [colors.center, colors.edge],
                    ),
                    border: Border.all(color: colors.ring, width: 1.4),
                  ),
                  child: selected
                      ? Center(
                          child: Icon(
                            Icons.check_circle_rounded,
                            size: 20,
                            color: checkColor,
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: 6),
                Text(
                  theme.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.2,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? primary
                        : (isDark
                            ? const Color(0xFFE2D8EA)
                            : const Color(0xFF334155)),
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

class _VoiceStyleCard extends StatelessWidget {
  const _VoiceStyleCard({
    super.key,
    required this.style,
    required this.sampleQuote,
    required this.selected,
    required this.primary,
    required this.surface,
    required this.border,
    required this.secondaryText,
    required this.isDark,
    required this.onTap,
  });

  final MascotVoiceStyle style;
  final String sampleQuote;
  final bool selected;
  final Color primary;
  final Color surface;
  final Color border;
  final Color secondaryText;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      label: style.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            constraints: const BoxConstraints(minHeight: 72),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: selected
                  ? primary.withValues(alpha: isDark ? 0.18 : 0.08)
                  : surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected ? primary : border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        style.label,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? primary
                              : (isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A)),
                        ),
                      ),
                    ),
                    Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 20,
                      color: selected ? primary : secondaryText,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  style.description,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.3,
                    color: secondaryText,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.black.withValues(alpha: 0.22)
                        : primary.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '"$sampleQuote"',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      height: 1.3,
                      color: isDark
                          ? const Color(0xFFF3E8FF)
                          : const Color(0xFF334155),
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
