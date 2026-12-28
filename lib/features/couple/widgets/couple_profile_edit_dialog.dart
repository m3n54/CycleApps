import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/app_error.dart';
import '../../../domain/cycle_mascot.dart';
import '../../../domain/cycle_profile.dart';
import '../../../state/providers.dart';
import '../../../theme/cycle_theme.dart';
import '../../common/widgets/avatar_3d_view.dart';

class CoupleProfileEditDialog extends ConsumerStatefulWidget {
  const CoupleProfileEditDialog({
    super.key,
    required this.profile,
  });

  final CycleProfile profile;

  static Future<void> show(BuildContext context, CycleProfile profile) {
    return showDialog<void>(
      context: context,
      builder: (_) => CoupleProfileEditDialog(profile: profile),
    );
  }

  @override
  ConsumerState<CoupleProfileEditDialog> createState() =>
      _CoupleProfileEditDialogState();
}

class _CoupleProfileEditDialogState
    extends ConsumerState<CoupleProfileEditDialog> {
  late final TextEditingController _cewekNameController;
  late final TextEditingController _cowokNameController;
  late MascotCharacter _selectedFemaleAvatar;
  late PartnerAvatar _selectedMaleAvatar;
  DateTime? _selectedDate;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _cewekNameController = TextEditingController(text: widget.profile.name);
    _cowokNameController =
        TextEditingController(text: widget.profile.partnerName);
    _selectedFemaleAvatar = widget.profile.selectedMascot;
    _selectedMaleAvatar = widget.profile.partnerAvatar;
    _selectedDate = widget.profile.anniversaryDate;
  }

  @override
  void dispose() {
    _cewekNameController.dispose();
    _cowokNameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final cewekName = _cewekNameController.text.trim();
    final cowokName = _cowokNameController.text.trim();

    if (cewekName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama pasangan cewek tidak boleh kosong.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ref.read(profileRepositoryProvider).updateCoupleMetadata(
            profileId: widget.profile.id,
            name: cewekName,
            partnerName: cowokName,
            anniversaryDate: _selectedDate,
            selectedMascot: _selectedFemaleAvatar,
            partnerAvatar: _selectedMaleAvatar,
          );
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profil pasangan berhasil diperbarui! 💕'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              appErrorMessage(e, fallback: 'Gagal memperbarui profil. Coba lagi.'),
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todayProvider);
    final user = ref.watch(authStateProvider).valueOrNull;
    final isOwner = widget.profile.isOwner(user?.uid);

    final formattedDate = _selectedDate != null
        ? '${_selectedDate!.day.toString().padLeft(2, '0')}/${_selectedDate!.month.toString().padLeft(2, '0')}/${_selectedDate!.year}'
        : 'Pilih Tanggal Jadian';

    final partnerFieldLabel =
        isOwner ? 'Nama Panggilan Pasangan' : 'Nama Panggilan Kamu';
    final ownerFieldLabel =
        isOwner ? 'Nama Kamu (Pemilik Siklus)' : 'Nama Pasangan (Pemilik Siklus)';

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Text('💕', style: TextStyle(fontSize: 22)),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Profil Pasangan',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cewek / Owner Name
            Row(
              children: [
                Icon(Icons.female_rounded, color: CycleColors.adaptivePrimary(context), size: 16),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    ownerFieldLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextField(
              key: const Key('profileNameInput'),
              controller: _cewekNameController,
              maxLength: 80,
              decoration: InputDecoration(
                counterText: '',
                hintText: 'Misal: Nata',
                prefixIcon: Icon(Icons.face_3_rounded, color: CycleColors.adaptivePrimary(context), size: 18),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
            const SizedBox(height: 8),
            _buildAvatarPickerRow<MascotCharacter>(
              items: MascotCharacter.values,
              selected: _selectedFemaleAvatar,
              keyName: (item) => 'female_avatar_option_${item.name}',
              assetPath: (item) => item.profileAssetPath,
              emoji: (item) => item.emoji,
              label: (item) => item.displayName,
              accentColor: (item) => Color(item.accentColorValue),
              onSelected: (item) => setState(() => _selectedFemaleAvatar = item),
            ),
            const SizedBox(height: 14),

            // Cowok / Partner Name
            Row(
              children: [
                const Icon(Icons.male_rounded, color: CycleColors.secondary, size: 16),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    partnerFieldLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextField(
              key: const Key('partnerNameInput'),
              controller: _cowokNameController,
              maxLength: 80,
              decoration: InputDecoration(
                counterText: '',
                hintText: isOwner ? 'Misal: Menza / Ayang' : 'Misal: Menza',
                prefixIcon: const Icon(Icons.face_6_rounded, color: CycleColors.secondary, size: 18),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
            const SizedBox(height: 8),
            _buildAvatarPickerRow<PartnerAvatar>(
              items: PartnerAvatar.values,
              selected: _selectedMaleAvatar,
              keyName: (item) => 'male_avatar_option_${item.name}',
              assetPath: (item) => item.assetPath,
              emoji: (item) => item.emoji,
              label: (item) => item.displayName,
              accentColor: (item) => Color(item.accentColorValue),
              onSelected: (item) => setState(() => _selectedMaleAvatar = item),
            ),
            const SizedBox(height: 14),

            // Anniversary Date
            const Text(
              'Tanggal Jadian / Hari Bersama',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            InkWell(
              key: const Key('pickAnniversaryDateBtn'),
              onTap: () async {
                final firstDate = DateTime(1970);
                final rawInitial = _selectedDate ?? today;
                final initialDate = rawInitial.isBefore(firstDate)
                    ? firstDate
                    : (rawInitial.isAfter(today) ? today : rawInitial);
                final picked = await showDatePicker(
                  context: context,
                  initialDate: initialDate,
                  firstDate: firstDate,
                  lastDate: today,
                );
                if (!mounted || picked == null) return;
                setState(() => _selectedDate = picked);
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.withValues(alpha: 0.4)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_today_rounded,
                      size: 18,
                      color: CycleColors.adaptivePrimary(context),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        formattedDate,
                        style: TextStyle(
                          fontSize: 14,
                          color: _selectedDate != null ? null : Colors.grey,
                        ),
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down, color: Colors.grey),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('saveCoupleMetadataBtn'),
          onPressed: _isSaving ? null : _save,
          style: FilledButton.styleFrom(
            backgroundColor: CycleColors.primary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text('Simpan'),
        ),
      ],
    );
  }

  Widget _buildAvatarPickerRow<T>({
    required List<T> items,
    required T selected,
    required String Function(T) keyName,
    required String Function(T) assetPath,
    required String Function(T) emoji,
    required String Function(T) label,
    required Color Function(T) accentColor,
    required ValueChanged<T> onSelected,
  }) {
    return Row(
      children: [
        for (final item in items)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: InkWell(
                key: Key(keyName(item)),
                onTap: () => onSelected(item),
                borderRadius: BorderRadius.circular(14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
                  decoration: BoxDecoration(
                    color: item == selected
                        ? accentColor(item).withValues(alpha: 0.14)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: item == selected
                          ? accentColor(item)
                          : Colors.grey.withValues(alpha: 0.25),
                      width: item == selected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Avatar3DView(
                        assetPath: assetPath(item),
                        fallbackEmoji: emoji(item),
                        accentColor: accentColor(item),
                        size: 40,
                        isCircular: true,
                        showRing: item == selected,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        label(item),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: item == selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
