import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/app_error.dart';
import '../../domain/avatar_config.dart';
import '../../domain/cycle_profile.dart';
import '../../state/providers.dart';
import '../../state/update_controller.dart';
import '../../theme/cycle_theme.dart';
import '../avatar_studio/avatar_studio_screen.dart';
import '../calendar/prediction_summary.dart';
import '../common/widgets/clay_avatar/clay_avatar_view.dart';
import '../common/widgets/responsive_bounds.dart';
import '../couple/widgets/couple_invite_dialogs.dart';
import '../couple/widgets/couple_profile_edit_dialog.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _handleUpdateAction(BuildContext context, WidgetRef ref) async {
    final current = ref.read(appUpdateControllerProvider);
    if (current.isBusy) return;

    final notifier = ref.read(appUpdateControllerProvider.notifier);
    final AppUpdateState nextState;
    if (current.phase == AppUpdatePhase.updateAvailable) {
      nextState = await notifier.downloadAndApplyPatch();
    } else if (current.phase == AppUpdatePhase.restartRequired) {
      if (current.releaseInfo != null) {
        nextState = await notifier.downloadAndApplyPatch();
      } else {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Pembaruan sudah siap! Tutup lalu buka kembali aplikasi Siklus.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    } else {
      nextState = await notifier.checkForUpdates(manual: true);
    }

    if (!context.mounted) return;
    if (nextState.statusMessage.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(nextState.statusMessage)),
      );
    }
  }

  static bool _isDisconnecting = false;

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Keluar dari Akun?'),
        content: const Text(
          'Anda perlu masuk kembali untuk mengakses data siklus dan ruang pasangan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('confirmSignOutBtn'),
            style: FilledButton.styleFrom(
              backgroundColor: CycleColors.destructiveButton,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(authRepositoryProvider).signOut();
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appErrorMessage(e)),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _confirmDisconnectPartner(
    BuildContext context,
    WidgetRef ref,
    CycleProfile profile,
    String uid,
  ) async {
    if (_isDisconnecting) return;
    final isOwner = profile.isOwner(uid);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          isOwner ? 'Putuskan Akses Pasangan?' : 'Keluar dari Profil Pasangan?',
        ),
        content: Text(
          isOwner
              ? 'Pasangan Anda tidak akan lagi bisa melihat atau mengirim catatan ke profil siklus ini.'
              : 'Anda akan keluar dari profil ini dan kembali ke layar mulai untuk membuat atau bergabung dengan profil lain.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: CycleColors.destructiveButton,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isOwner ? 'Putuskan' : 'Keluar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    _isDisconnecting = true;
    try {
      final repo = ref.read(profileRepositoryProvider);
      if (isOwner) {
        await repo.removePartner(profileId: profile.id, ownerUid: uid);
      } else {
        await repo.leaveProfile(profileId: profile.id, uid: uid);
      }
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isOwner
                ? 'Akses pasangan berhasil diputuskan.'
                : 'Berhasil keluar dari profil pasangan.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appErrorMessage(e)),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      _isDisconnecting = false;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profile =
        ref.watch(activeProfileProvider).unwrapPrevious().valueOrNull;
    final user = ref.watch(authStateProvider).unwrapPrevious().valueOrNull;
    final themeMode = ref.watch(themeModeProvider);
    final updateInfo = ref.watch(
      appUpdateControllerProvider.select(
        (s) => (s.phase, s.versionSubtitle, s.isBusy, s.releaseInfo != null),
      ),
    );
    final updatePhase = updateInfo.$1;
    final versionSubtitle = updateInfo.$2;
    final updateBusy = updateInfo.$3;
    final hasApkRelease = updateInfo.$4;

    final String updateActionTitle;
    final String updateActionSubtitle;
    if (updatePhase == AppUpdatePhase.updateAvailable) {
      updateActionTitle = 'Unduh Pembaruan Sekarang';
      updateActionSubtitle =
          'Ada fitur baru! Ketuk untuk memperbarui tanpa instal ulang.';
    } else if (updatePhase == AppUpdatePhase.restartRequired) {
      updateActionTitle = hasApkRelease
          ? 'Pasang Pembaruan'
          : 'Pembaruan Siap Diterapkan';
      updateActionSubtitle = hasApkRelease
          ? 'Unduhan selesai. Ketuk untuk memasang versi terbaru sekarang.'
          : 'Tutup dan buka kembali aplikasi untuk menikmati versi terbaru.';
    } else if (updatePhase == AppUpdatePhase.downloading) {
      updateActionTitle = 'Mengunduh Pembaruan...';
      updateActionSubtitle = 'Mohon tunggu sebentar...';
    } else if (updatePhase == AppUpdatePhase.checking) {
      updateActionTitle = 'Memeriksa Pembaruan...';
      updateActionSubtitle = 'Menghubungi server pembaruan...';
    } else {
      updateActionTitle = 'Cek Pembaruan Aplikasi';
      updateActionSubtitle =
          'Periksa update terbaru secara instan tanpa hapus aplikasi';
    }

    final isOwner = user != null && profile != null && profile.isOwner(user.uid);
    final primary = CycleColors.adaptivePrimary(context);
    final accent = CycleColors.adaptiveAccent(context);
    final secondaryText = CycleColors.adaptiveSecondaryText(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan & Profil')),
      body: SafeArea(
        child: ResponsiveBounds(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
            // Profile Card
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  children: [
                    _SettingsTile(
                      leading: profile != null
                          ? ClayAvatarView(
                              config: isOwner
                                  ? profile.resolvedFemaleAvatar
                                  : profile.resolvedMaleAvatar,
                              size: 46,
                              enableBlink: false,
                              semanticsLabel: 'Avatar Profil',
                            )
                          : CircleAvatar(
                              backgroundColor: primary.withValues(alpha: 0.14),
                              child: Icon(
                                Icons.favorite_rounded,
                                color: primary,
                              ),
                            ),
                      title: Text(
                        profile == null
                            ? '-'
                            : (isOwner
                                ? profile.name
                                : (profile.partnerName.trim().isNotEmpty
                                    ? profile.partnerName.trim()
                                    : 'Pasangan')),
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        isOwner
                            ? 'Pemilik Profil • ${profile.memberUids.length} anggota'
                            : 'Mode Pasangan • Terhubung dengan ${profile?.name ?? '-'}',
                      ),
                      trailing: profile != null
                          ? OutlinedButton.icon(
                              key: const Key('editProfileSettingsBtn'),
                              onPressed: () =>
                                  CoupleProfileEditDialog.show(context, profile),
                              icon: const Icon(Icons.edit_outlined, size: 14),
                              label: const Text('Edit'),
                              style: OutlinedButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                foregroundColor: primary,
                                side: BorderSide(color: primary),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            )
                          : null,
                    ),
                    if (profile != null && profile.hasPartner) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: theme.brightness == Brightness.dark
                                ? primary.withValues(alpha: 0.12)
                                : const Color(0xFFFFF0F5),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: primary.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  children: [
                                    ClayAvatarView(
                                      config: profile.resolvedFemaleAvatar,
                                      size: 38,
                                      enableBlink: false,
                                      semanticsLabel:
                                          'Avatar ${profile.name.isNotEmpty ? profile.name : 'Cewek'}',
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Cewek (Pemilik)',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: theme.colorScheme.onSurface
                                            .withValues(alpha: 0.65),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '🌸 ${profile.name.isNotEmpty ? profile.name : '-'}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 6),
                                child: Text('💕', style: TextStyle(fontSize: 18)),
                              ),
                              Expanded(
                                child: Column(
                                  children: [
                                    ClayAvatarView(
                                      config: profile.resolvedMaleAvatar,
                                      size: 38,
                                      enableBlink: false,
                                      semanticsLabel:
                                          'Avatar ${profile.partnerName.isNotEmpty ? profile.partnerName : 'Cowok'}',
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Cowok (Pasangan)',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: theme.colorScheme.onSurface
                                            .withValues(alpha: 0.65),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '💙 ${profile.partnerName.isNotEmpty ? profile.partnerName : 'Belum diatur'}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                        color: profile.partnerName.isNotEmpty
                                            ? null
                                            : secondaryText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (profile != null) ...[
                      const Divider(height: 1),
                      _SettingsTile(
                        key: const Key('openAvatarStudioSettingsBtn'),
                        leading: SizedBox(
                          width: 48,
                          height: 30,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned(
                                left: 0,
                                top: 0,
                                child: ClayAvatarView(
                                  config: profile.resolvedFemaleAvatar,
                                  size: 30,
                                  enableBlink: false,
                                  semanticsLabel: 'Pratinjau Avatar Cewek',
                                ),
                              ),
                              Positioned(
                                left: 18,
                                top: 0,
                                child: ClayAvatarView(
                                  config: profile.resolvedMaleAvatar,
                                  size: 30,
                                  enableBlink: false,
                                  semanticsLabel: 'Pratinjau Avatar Cowok',
                                ),
                              ),
                            ],
                          ),
                        ),
                        title: const Text(
                          'Studio Avatar Pasangan',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: const Text(
                          'Atur rambut, pakaian, aksesoris & gaya sapaan',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => AvatarStudioScreen.open(
                          context,
                          profile: profile,
                          initialGender: isOwner
                              ? AvatarGender.female
                              : AvatarGender.male,
                        ),
                      ),
                    ],
                    if (profile != null && isOwner && !profile.hasPartner) ...[
                      const Divider(height: 1),
                      _SettingsTile(
                        leading: CircleAvatar(
                          backgroundColor: accent.withValues(alpha: 0.16),
                          child: Icon(
                            Icons.group_add_rounded,
                            color: accent,
                          ),
                        ),
                        title: const Text(
                          'Undang pasangan',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: const Text(
                          'Buat kode undangan sekali pakai (berlaku 24 jam)',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => showCreateInviteCodeDialog(
                          context: context,
                          ref: ref,
                          profileId: profile.id,
                        ),
                      ),
                    ],
                    const Divider(height: 1),
                    _SettingsTile(
                      leading: CircleAvatar(
                        backgroundColor: primary.withValues(alpha: 0.14),
                        child: Icon(
                          Icons.link_rounded,
                          color: primary,
                        ),
                      ),
                      title: const Text(
                        'Gabung dengan kode undangan',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text(
                        'Masukkan kode dari pasangan untuk sinkronisasi',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => showJoinWithCodeDialog(context: context),
                    ),
                    if (profile != null &&
                        user != null &&
                        profile.hasPartner) ...[
                      const Divider(height: 1),
                      _SettingsTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              theme.colorScheme.error.withValues(alpha: 0.12),
                          child: Icon(
                            Icons.link_off_rounded,
                            color: theme.colorScheme.error,
                          ),
                        ),
                        title: Text(
                          isOwner
                              ? 'Putuskan akses pasangan'
                              : 'Keluar dari profil pasangan',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.error,
                          ),
                        ),
                        subtitle: Text(
                          isOwner
                              ? 'Cabut izin baca & tulis pasangan dari profil ini'
                              : 'Berhenti terhubung dengan profil pasangan',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _confirmDisconnectPartner(
                          context,
                          ref,
                          profile,
                          user.uid,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Theme Mode Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.palette_outlined,
                          size: 20,
                          color: primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Tampilan Tema',
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SegmentedButton<ThemeMode>(
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.system,
                              icon: Icon(
                                Icons.brightness_auto_rounded,
                                size: 18,
                              ),
                              label: Text('Sistem'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              icon: Icon(Icons.wb_sunny_outlined, size: 18),
                              label: Text('Terang'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              icon: Icon(Icons.nightlight_round, size: 18),
                              label: Text('Gelap'),
                            ),
                          ],
                          selected: {themeMode},
                          onSelectionChanged: (modes) {
                            ref
                                .read(themeModeProvider.notifier)
                                .setThemeMode(modes.first);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // App Update & Version Card (In-App OTA)
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  children: [
                    _SettingsTile(
                      leading: CircleAvatar(
                        backgroundColor: primary.withValues(alpha: 0.14),
                        child: Icon(
                          Icons.verified_outlined,
                          color: primary,
                        ),
                      ),
                      title: const Text(
                        'Versi Aplikasi Siklus',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(versionSubtitle),
                    ),
                    const Divider(height: 1),
                    _SettingsTile(
                      leading: CircleAvatar(
                        backgroundColor: accent.withValues(alpha: 0.16),
                        child: Icon(
                          Icons.system_update_rounded,
                          color: accent,
                        ),
                      ),
                      title: Text(
                        updateActionTitle,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(updateActionSubtitle),
                      trailing: updateBusy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh_rounded),
                      onTap: updateBusy
                          ? null
                          : () => _handleUpdateAction(context, ref),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Account Card
            Card(
              child: Column(
                children: [
                  _SettingsTile(
                    leading: const Icon(Icons.email_outlined),
                    title: Text(
                      (user?.email?.trim().isNotEmpty ?? false)
                          ? user!.email!.trim()
                          : '-',
                    ),
                    subtitle: const Text('Email Akun'),
                  ),
                  const Divider(height: 1),
                  _SettingsTile(
                    leading: Icon(
                      Icons.logout_rounded,
                      color: theme.colorScheme.error,
                    ),
                    title: Text(
                      'Keluar',
                      style: TextStyle(
                        color: theme.colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () => _confirmSignOut(context, ref),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                cycleDisclaimer,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: secondaryText),
              ),
            ),
          ],
        ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final Widget leading;
  final Widget title;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Flexible(
              flex: 0,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: leading,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  DefaultTextStyle.merge(
                    style: theme.textTheme.bodyLarge,
                    child: title,
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    DefaultTextStyle.merge(
                      style: theme.textTheme.bodySmall?.copyWith(
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.65),
                      ),
                      child: subtitle!,
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              Flexible(
                flex: 0,
                child: trailing!,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
