import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/cycle_predictor.dart';
import '../../state/providers.dart';
import '../../state/update_controller.dart';
import '../../theme/cycle_theme.dart';
import '../couple/widgets/couple_profile_edit_dialog.dart';
import '../couple/widgets/invite_join_dialogs.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _handleUpdateAction(BuildContext context, WidgetRef ref) async {
    final current = ref.read(appUpdateControllerProvider);
    if (current.isBusy) return;

    final notifier = ref.read(appUpdateControllerProvider.notifier);
    final AppUpdateState nextState;
    if (current.phase == AppUpdatePhase.updateAvailable) {
      nextState = await notifier.downloadAndApplyPatch();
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

  Future<void> _invite(BuildContext context, WidgetRef ref) async {
    final user = ref.read(authStateProvider).valueOrNull;
    final profileId = ref.read(activeProfileIdProvider).valueOrNull;
    if (user == null || profileId == null) return;
    await InviteCodeDialog.show(
      context,
      ref,
      uid: user.uid,
      profileId: profileId,
    );
  }

  Future<void> _joinWithCode(BuildContext context, WidgetRef ref) async {
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return;
    await JoinCoupleDialog.show(
      context,
      ref,
      uid: user.uid,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profile = ref.watch(activeProfileProvider).valueOrNull;
    final user = ref.watch(authStateProvider).valueOrNull;
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan & Profil')),
      body: SafeArea(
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
                      leading: CircleAvatar(
                        backgroundColor: CycleColors.primary.withValues(alpha: 0.14),
                        child: const Icon(Icons.favorite_rounded, color: CycleColors.primary),
                      ),
                      title: Text(
                        profile?.name ?? '-',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        user != null && profile != null && profile.isOwner(user.uid)
                            ? 'Pemilik Profil • ${profile.memberUids.length} anggota'
                            : 'Mode Pasangan • ${profile?.memberUids.length ?? 0} anggota',
                      ),
                      trailing: profile != null
                          ? OutlinedButton.icon(
                              key: const Key('editProfileSettingsBtn'),
                              onPressed: () => CoupleProfileEditDialog.show(context, profile),
                              icon: const Icon(Icons.edit_outlined, size: 14),
                              label: const Text('Edit'),
                              style: OutlinedButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                foregroundColor: CycleColors.primary,
                                side: const BorderSide(color: CycleColors.primary),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            )
                          : null,
                    ),
                    if (profile != null && profile.hasPartner) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: theme.brightness == Brightness.dark
                                ? CycleColors.primary.withValues(alpha: 0.1)
                                : const Color(0xFFFFF0F5),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: CycleColors.primary.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Column(
                                children: [
                                  Text(
                                    'Cewek (Pemilik)',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '🌸 ${profile.name.isNotEmpty ? profile.name : '-'}',
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                                  ),
                                ],
                              ),
                              const Text('💕', style: TextStyle(fontSize: 18)),
                              Column(
                                children: [
                                  Text(
                                    'Cowok (Pasangan)',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '💙 ${profile.partnerName.isNotEmpty ? profile.partnerName : 'Belum diatur'}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                      color: profile.partnerName.isNotEmpty ? null : Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (profile == null || profile.isOwner(user?.uid)) ...[
                      const Divider(height: 1),
                      _SettingsTile(
                        leading: CircleAvatar(
                          backgroundColor: CycleColors.accent.withValues(alpha: 0.14),
                          child: const Icon(Icons.group_add_rounded, color: CycleColors.accent),
                        ),
                        title: const Text(
                          'Undang pasangan',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: const Text('Buat kode undangan (berlaku 24 jam)'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _invite(context, ref),
                      ),
                    ],
                    const Divider(height: 1),
                    _SettingsTile(
                      leading: CircleAvatar(
                        backgroundColor: CycleColors.primary.withValues(alpha: 0.14),
                        child: const Icon(Icons.link_rounded, color: CycleColors.primary),
                      ),
                      title: const Text(
                        'Gabung dengan kode undangan',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text('Masukkan kode dari pasangan untuk sinkronisasi'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _joinWithCode(context, ref),
                    ),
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
                        const Icon(Icons.palette_outlined, size: 20, color: CycleColors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Tampilan Tema',
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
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
                              icon: Icon(Icons.brightness_auto_rounded, size: 18),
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
                            ref.read(themeModeProvider.notifier).state = modes.first;
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // App Update & Version Card (In-App Direct APK & Shorebird OTA)
            Consumer(
              builder: (context, ref, _) {
                final updateState = ref.watch(appUpdateControllerProvider);
                final (updateActionTitle, updateActionSubtitle) =
                    switch (updateState.phase) {
                  AppUpdatePhase.updateAvailable => (
                    'Unduh Pembaruan Sekarang',
                    'Ada fitur baru! Ketuk untuk memperbarui tanpa instal ulang.',
                  ),
                  AppUpdatePhase.installerLaunched => (
                    'Pemasangan APK Dibuka',
                    'Ikuti jendela installer Android untuk menyelesaikan pembaruan.',
                  ),
                  AppUpdatePhase.restartRequired => (
                    'Pembaruan Siap Diterapkan',
                    'Tutup dan buka kembali aplikasi untuk menikmati versi terbaru.',
                  ),
                  AppUpdatePhase.downloading => (
                    'Mengunduh Pembaruan...',
                    updateState.downloadProgress > 0
                        ? 'Mengunduh pembaruan (${updateState.downloadProgress}%)...'
                        : 'Mohon tunggu sebentar...',
                  ),
                  AppUpdatePhase.checking => (
                    'Memeriksa Pembaruan...',
                    'Menghubungi server pembaruan...',
                  ),
                  _ => (
                    'Cek Pembaruan Aplikasi',
                    'Periksa update terbaru secara instan tanpa hapus aplikasi',
                  ),
                };

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      children: [
                        _SettingsTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                CycleColors.primary.withValues(alpha: 0.14),
                            child: const Icon(
                              Icons.verified_outlined,
                              color: CycleColors.primary,
                            ),
                          ),
                          title: const Text(
                            'Versi Aplikasi Siklus',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(updateState.versionSubtitle),
                        ),
                        const Divider(height: 1),
                        _SettingsTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                CycleColors.accent.withValues(alpha: 0.14),
                            child: const Icon(
                              Icons.system_update_rounded,
                              color: CycleColors.accent,
                            ),
                          ),
                          title: Text(
                            updateActionTitle,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(updateActionSubtitle),
                          trailing: updateState.isBusy
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.refresh_rounded),
                          onTap: updateState.isBusy
                              ? null
                              : () => _handleUpdateAction(context, ref),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),

            // Account Card
            Card(
              child: Column(
                children: [
                  _SettingsTile(
                    leading: const Icon(Icons.email_outlined),
                    title: Text(user?.email ?? ''),
                    subtitle: const Text('Email Akun'),
                  ),
                  const Divider(height: 1),
                  _SettingsTile(
                    leading: Icon(Icons.logout_rounded, color: theme.colorScheme.error),
                    title: Text(
                      'Keluar',
                      style: TextStyle(
                        color: theme.colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () => ref.read(authRepositoryProvider).signOut(),
                  ),
                ],
              ),
            ),

            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                cycleDisclaimer,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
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
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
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

