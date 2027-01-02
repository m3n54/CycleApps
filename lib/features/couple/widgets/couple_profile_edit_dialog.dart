import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/app_error.dart';
import '../../../domain/avatar_config.dart';
import '../../../domain/cycle_profile.dart';
import '../../../state/providers.dart';
import '../../../theme/cycle_theme.dart';
import '../../avatar_studio/avatar_studio_screen.dart';
import '../../common/widgets/clay_avatar/clay_avatar_view.dart';

class CoupleProfileEditDialog extends ConsumerStatefulWidget {
  const CoupleProfileEditDialog({
    super.key,
    required this.profile,
  });

  final CycleProfile profile;

  static Future<void> show(BuildContext context, CycleProfile profile) async {
    final studioTarget =
        await showDialog<({CycleProfile profile, AvatarGender initialGender})?>(
      context: context,
      builder: (_) => CoupleProfileEditDialog(profile: profile),
    );
    if (studioTarget != null && context.mounted) {
      await AvatarStudioScreen.open(
        context,
        profile: studioTarget.profile,
        initialGender: studioTarget.initialGender,
      );
    }
  }

  @override
  ConsumerState<CoupleProfileEditDialog> createState() =>
      _CoupleProfileEditDialogState();
}

class _CoupleProfileEditDialogState
    extends ConsumerState<CoupleProfileEditDialog> {
  late final TextEditingController _cewekNameController;
  late final TextEditingController _cowokNameController;
  DateTime? _selectedDate;
  bool _isSaving = false;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    _cewekNameController = TextEditingController(text: widget.profile.name);
    _cowokNameController =
        TextEditingController(text: widget.profile.partnerName);
    _selectedDate = widget.profile.anniversaryDate;
  }

  @override
  void dispose() {
    _cewekNameController.dispose();
    _cowokNameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final uid = ref.read(authStateProvider).unwrapPrevious().valueOrNull?.uid;
    final isOwner = widget.profile.isOwner(uid);
    final cewekName = _cewekNameController.text.trim();
    final cowokName = _cowokNameController.text.trim();

    if (isOwner && cewekName.isEmpty) {
      setState(() {
        _nameError = 'Nama pemilik siklus tidak boleh kosong.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _nameError = null;
    });
    try {
      await ref.read(profileRepositoryProvider).updateCoupleMetadata(
            profileId: widget.profile.id,
            name: isOwner ? cewekName : null,
            partnerName: cowokName,
            anniversaryDate: _selectedDate,
          );
      if (mounted) {
        final messenger = ScaffoldMessenger.maybeOf(context);
        Navigator.of(context).pop();
        messenger?.showSnackBar(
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
    final user = ref.watch(authStateProvider).unwrapPrevious().valueOrNull;
    final isOwner = widget.profile.isOwner(user?.uid);
    final secondaryText = CycleColors.adaptiveSecondaryText(context);

    final formattedDate = _selectedDate != null
        ? '${_selectedDate!.day.toString().padLeft(2, '0')}/${_selectedDate!.month.toString().padLeft(2, '0')}/${_selectedDate!.year}'
        : 'Pilih Tanggal Jadian';

    final partnerFieldLabel =
        isOwner ? 'Nama Panggilan Pasangan' : 'Nama Panggilan Kamu';
    final ownerFieldLabel =
        isOwner ? 'Nama Kamu (Pemilik Siklus)' : 'Nama Pasangan (Pemilik Siklus)';

    return PopScope(
      canPop: !_isSaving,
      child: AlertDialog(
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
              enabled: isOwner && !_isSaving,
              readOnly: !isOwner,
              maxLength: 80,
              onChanged: (_) {
                if (_nameError != null) {
                  setState(() => _nameError = null);
                }
              },
              decoration: InputDecoration(
                counterText: '',
                hintText: 'Misal: Nata',
                errorText: _nameError,
                helperText: isOwner
                    ? null
                    : 'Hanya pemilik siklus yang dapat mengubah nama ini.',
                helperMaxLines: 2,
                prefixIcon: Icon(Icons.face_3_rounded, color: CycleColors.adaptivePrimary(context), size: 18),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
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
              enabled: !_isSaving,
              maxLength: 80,
              decoration: InputDecoration(
                counterText: '',
                hintText: isOwner ? 'Misal: Menza / Ayang' : 'Misal: Menza',
                prefixIcon: const Icon(Icons.face_6_rounded, color: CycleColors.secondary, size: 18),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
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
              onTap: _isSaving
                  ? null
                  : () async {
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
                  border: Border.all(
                    color: secondaryText.withValues(alpha: 0.4),
                  ),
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
                          color: _selectedDate != null ? null : secondaryText,
                        ),
                      ),
                    ),
                    Icon(Icons.arrow_drop_down, color: secondaryText),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Shortcut ke Avatar Studio
            _buildAvatarStudioShortcut(context, isOwner: isOwner),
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
            foregroundColor: Colors.white,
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
      ),
    );
  }

  Widget _buildAvatarStudioShortcut(
    BuildContext context, {
    required bool isOwner,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = CycleColors.adaptivePrimary(context);

    return Material(
      color: primary.withValues(alpha: isDark ? 0.14 : 0.08),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: const Key('openAvatarStudioFromDialogBtn'),
        onTap: _isSaving
            ? null
            : () {
                final latest =
                    ref.read(activeProfileProvider).unwrapPrevious().valueOrNull ??
                        widget.profile;
                Navigator.of(context).pop(
                  (
                    profile: latest,
                    initialGender:
                        isOwner ? AvatarGender.female : AvatarGender.male,
                  ),
                );
              },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: primary.withValues(alpha: isDark ? 0.36 : 0.24),
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 58,
                height: 36,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 0,
                      top: 0,
                      child: ClayAvatarView(
                        config: widget.profile.resolvedFemaleAvatar,
                        size: 36,
                        enableBlink: false,
                        semanticsLabel: 'Pratinjau Avatar Cewek',
                      ),
                    ),
                    Positioned(
                      left: 22,
                      top: 0,
                      child: ClayAvatarView(
                        config: widget.profile.resolvedMaleAvatar,
                        size: 36,
                        enableBlink: false,
                        semanticsLabel: 'Pratinjau Avatar Cowok',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Kustomisasi Avatar di Studio',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: primary,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
