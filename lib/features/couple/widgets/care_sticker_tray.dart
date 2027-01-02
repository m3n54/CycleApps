import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/app_error.dart';
import '../../../domain/couple_care.dart';
import '../../../domain/couple_interaction.dart';
import '../../../domain/cycle_profile.dart';
import '../../../state/providers.dart';
import '../../../theme/cycle_theme.dart';
import 'add_custom_sticker_dialog.dart';

class CareStickerTray extends ConsumerStatefulWidget {
  const CareStickerTray({
    super.key,
    required this.profile,
  });

  final CycleProfile profile;

  @override
  ConsumerState<CareStickerTray> createState() => _CareStickerTrayState();
}

class _CareStickerTrayState extends ConsumerState<CareStickerTray> {
  final TextEditingController _noteController = TextEditingController();
  bool _isSending = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  String _chipLabel(CustomCoupleSticker sticker) {
    switch (sticker.id) {
      case 'default_care_1':
        return 'Peluk Erat';
      case 'default_care_2':
        return 'Boba';
      case 'default_care_3':
        return 'Pijat Bahu';
      case 'default_care_4':
        return 'Dengerin Curhat';
      case 'default_care_5':
        return 'Camilan Manis';
      case 'default_care_6':
        return 'Kompres Hangat';
      case 'default_care_7':
        return 'Ajak Istirahat';
      case 'default_care_8':
        return 'Kangen Banget';
      default:
        final chars = sticker.text.characters;
        return chars.length > 14 ? '${chars.take(14)}…' : sticker.text;
    }
  }

  Future<void> _sendSticker(CustomCoupleSticker sticker) async {
    if (_isSending) return;

    final user = ref.read(authStateProvider).valueOrNull ??
        ref.read(authRepositoryProvider).currentUser;
    if (user == null) return;

    final isOwner = widget.profile.isOwner(user.uid);
    final profileDisplayName = isOwner
        ? widget.profile.name.trim()
        : widget.profile.partnerName.trim();
    final authName = user.displayName?.trim() ?? '';
    final senderName = profileDisplayName.isNotEmpty
        ? profileDisplayName
        : (authName.isNotEmpty ? authName : (isOwner ? 'Kamu' : 'Pasangan'));

    final note = _noteController.text.trim();

    setState(() => _isSending = true);

    try {
      await ref.read(profileRepositoryProvider).sendInteraction(
            profileId: widget.profile.id,
            senderUid: user.uid,
            senderName: senderName,
            emoji: sticker.emoji,
            text: sticker.text,
            customNote: note.isNotEmpty ? note : null,
          );

      if (!mounted) return;
      _noteController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${sticker.emoji} Perhatian manis terkirim!'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              appErrorMessage(e, fallback: 'Gagal mengirim perhatian. Coba lagi.'),
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  Future<void> _sendStandaloneNote() async {
    final note = _noteController.text.trim();
    if (note.isEmpty || _isSending) return;

    final user = ref.read(authStateProvider).unwrapPrevious().valueOrNull ??
        ref.read(authRepositoryProvider).currentUser;
    if (user == null) return;

    final isOwner = widget.profile.isOwner(user.uid);
    final profileDisplayName = isOwner
        ? widget.profile.name.trim()
        : widget.profile.partnerName.trim();
    final authName = user.displayName?.trim() ?? '';
    final senderName = profileDisplayName.isNotEmpty
        ? profileDisplayName
        : (authName.isNotEmpty ? authName : (isOwner ? 'Kamu' : 'Pasangan'));

    setState(() => _isSending = true);

    try {
      await ref.read(profileRepositoryProvider).sendInteraction(
            profileId: widget.profile.id,
            senderUid: user.uid,
            senderName: senderName,
            emoji: '💌',
            text: note,
            customNote: null,
          );

      if (!mounted) return;
      _noteController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('💌 Pesan manis terkirim!'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              appErrorMessage(e, fallback: 'Gagal mengirim pesan. Coba lagi.'),
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  Future<void> _confirmDeleteSticker(CustomCoupleSticker sticker) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Hapus Stiker ${sticker.emoji}?'),
        content: Text('Apakah kamu yakin ingin menghapus stiker "${sticker.text}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            key: Key('confirmDeleteSticker_${sticker.id}'),
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await ref.read(profileRepositoryProvider).deleteCustomSticker(
              profileId: widget.profile.id,
              stickerId: sticker.id,
            );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Stiker ${sticker.emoji} dihapus'),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                appErrorMessage(e, fallback: 'Gagal menghapus stiker. Coba lagi.'),
              ),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      }
    }
  }

  Future<void> _openAddStickerDialog() async {
    await showDialog<CustomCoupleSticker>(
      context: context,
      builder: (ctx) => AddCustomStickerDialog(
        profileId: widget.profile.id,
        initialIsReply: false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final customCareStickers =
        widget.profile.customStickers.where((s) => !s.isReply).toList();
    final allStickers = [
      ...customCareStickers,
      ...CoupleCareCatalog.defaultCareStickers,
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? CycleColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? CycleColors.borderDark : CycleColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Kirim Perhatian Cepat',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton.icon(
                key: const Key('addStickerBtn'),
                onPressed: _openAddStickerDialog,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  foregroundColor: CycleColors.adaptivePrimary(context),
                ),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text(
                  'Tambah',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Horizontal scrollable sticker chips (tinggi natural agar tidak terpotong di textScaler besar)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var index = 0; index < allStickers.length; index++) ...[
                  if (index > 0) const SizedBox(width: 8),
                  Builder(
                    builder: (_) {
                      final sticker = allStickers[index];
                      final isCustom = !sticker.id.startsWith('default_');
                      if (isCustom) {
                        return GestureDetector(
                          key: Key('sticker_chip_${sticker.id}'),
                          onLongPress: _isSending
                              ? null
                              : () => _confirmDeleteSticker(sticker),
                          child: InputChip(
                            avatar: Text(
                              sticker.emoji,
                              style: const TextStyle(fontSize: 16),
                            ),
                            label: Text(
                              _chipLabel(sticker),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            backgroundColor: isDark
                                ? CycleColors.primary.withValues(alpha: 0.15)
                                : CycleColors.primary.withValues(alpha: 0.08),
                            side: BorderSide(
                              color: CycleColors.primary.withValues(alpha: 0.2),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            onPressed: _isSending
                                ? null
                                : () => _sendSticker(sticker),
                            onDeleted: _isSending
                                ? null
                                : () => _confirmDeleteSticker(sticker),
                            deleteIcon:
                                const Icon(Icons.close_rounded, size: 14),
                            deleteButtonTooltipMessage: 'Hapus stiker',
                          ),
                        );
                      }

                      return ActionChip(
                        key: Key('sticker_chip_${sticker.id}'),
                        avatar: Text(
                          sticker.emoji,
                          style: const TextStyle(fontSize: 16),
                        ),
                        label: Text(
                          _chipLabel(sticker),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        tooltip: sticker.text,
                        backgroundColor: isDark
                            ? CycleColors.primary.withValues(alpha: 0.15)
                            : CycleColors.primary.withValues(alpha: 0.08),
                        side: BorderSide(
                          color: CycleColors.primary.withValues(alpha: 0.2),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        onPressed:
                            _isSending ? null : () => _sendSticker(sticker),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Optional quick love note field with send button
          TextField(
            key: const Key('quickLoveNoteInput'),
            controller: _noteController,
            maxLength: 300,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _sendStandaloneNote(),
            decoration: InputDecoration(
              counterText: '',
              hintText: 'Tulis pesan manis tambahan... (opsional)',
              hintStyle: TextStyle(
                fontSize: 13,
                color: CycleColors.adaptiveSecondaryText(context),
              ),
              prefixIcon: Icon(
                Icons.favorite_border_rounded,
                size: 18,
                color: CycleColors.adaptivePrimary(context),
              ),
              suffixIcon: IconButton(
                key: const Key('sendQuickNoteBtn'),
                icon: Icon(
                  Icons.send_rounded,
                  size: 18,
                  color: CycleColors.adaptivePrimary(context),
                ),
                tooltip: 'Kirim pesan manis',
                onPressed: _isSending ? null : _sendStandaloneNote,
              ),
              filled: true,
              fillColor: isDark
                  ? Colors.black.withValues(alpha: 0.2)
                  : CycleColors.backgroundLight,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: isDark ? CycleColors.borderDark : CycleColors.borderLight,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: isDark ? CycleColors.borderDark : CycleColors.borderLight,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: CycleColors.adaptivePrimary(context),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

