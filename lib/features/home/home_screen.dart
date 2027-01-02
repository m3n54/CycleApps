import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/avatar_config.dart';
import '../../domain/couple_care.dart';
import '../../domain/couple_interaction.dart';
import '../../domain/cycle_mascot.dart';
import '../../domain/cycle_phase.dart';
import '../../domain/cycle_phase_info.dart';
import '../../domain/date_formatters.dart';
import '../../domain/date_key.dart';
import '../../domain/day_entry.dart';
import '../../domain/personal_care_advisor.dart';
import '../../state/providers.dart';
import '../../state/update_controller.dart';
import '../../theme/cycle_theme.dart';
import '../avatar_studio/avatar_studio_screen.dart';
import '../common/widgets/responsive_bounds.dart';
import '../couple/couple_space_screen.dart';
import '../log/day_log_screen.dart';
import 'widgets/body_explainer_card.dart';
import 'widgets/couple_care_card.dart';
import 'widgets/cycle_dial.dart';
import 'widgets/mascot_companion_card.dart';
import 'widgets/phase_card.dart';
import 'widgets/self_care_checklist_card.dart';
import 'widgets/today_summary_card.dart';
import 'widgets/in_app_update_dialog.dart';
import 'widgets/update_banner_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({
    super.key,
    this.onOpenCoupleSpace,
    this.isVisible = true,
  });

  final VoidCallback? onOpenCoupleSpace;
  final bool isVisible;

  void _openTodayLog(BuildContext context, DateTime today) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DayLogScreen(date: today),
      ),
    );
  }

  void _openCoupleSpace(BuildContext context) {
    if (onOpenCoupleSpace != null) {
      onOpenCoupleSpace!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const CoupleSpaceScreen(),
      ),
    );
  }

  void _showMutationError(ScaffoldMessengerState? messenger, String fallback) {
    if (messenger == null || !messenger.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(fallback),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _toggleSelfCareMission({
    required BuildContext context,
    required WidgetRef ref,
    required String? profileId,
    required String? uid,
    required String todayKey,
    required String missionId,
    required DayEntry? existingEntry,
  }) {
    if (profileId == null || uid == null) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    unawaited(
      ref
          .read(dayRepositoryProvider)
          .toggleSelfCareMission(
            profileId: profileId,
            uid: uid,
            date: todayKey,
            missionId: missionId,
            existingEntry: existingEntry,
          )
          .catchError((Object e) {
        if (kDebugMode) debugPrint('Gagal menyimpan checklist self-care: $e');
        _showMutationError(messenger, 'Gagal menyimpan checklist self-care. Coba lagi.');
      }),
    );
  }

  void _sendCoupleSignal({
    required BuildContext context,
    required WidgetRef ref,
    required String? profileId,
    required CoupleSignal? signal,
  }) {
    if (profileId == null) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    unawaited(
      ref
          .read(profileRepositoryProvider)
          .sendSignal(profileId: profileId, signal: signal)
          .catchError((Object e) {
        if (kDebugMode) debugPrint('Gagal mengirim kode pasangan: $e');
        _showMutationError(messenger, 'Gagal mengirim kode pasangan. Coba lagi.');
      }),
    );
  }

  void _sendPartnerReaction({
    required BuildContext context,
    required WidgetRef ref,
    required String? profileId,
    required PartnerReaction? reaction,
  }) {
    if (profileId == null) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    unawaited(
      ref
          .read(profileRepositoryProvider)
          .sendReaction(profileId: profileId, reaction: reaction)
          .catchError((Object e) {
        if (kDebugMode) debugPrint('Gagal mengirim balasan pasangan: $e');
        _showMutationError(messenger, 'Gagal mengirim balasan pasangan. Coba lagi.');
      }),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    final user = ref.watch(authStateProvider).unwrapPrevious().valueOrNull;
    final profileId =
        ref.watch(activeProfileIdProvider).unwrapPrevious().valueOrNull;
    final profile =
        ref.watch(activeProfileProvider).unwrapPrevious().valueOrNull;
    final dayEntriesAsync = ref.watch(dayEntriesProvider);
    final entriesByDate = ref.watch(dayEntriesByDateProvider);
    final prediction = ref.watch(predictionProvider);
    final interactions =
        ref.watch(coupleInteractionsProvider).unwrapPrevious().valueOrNull ??
            const <CoupleInteraction>[];
    final now = ref.watch(clockProvider)();

    final todayKey = dateKey(today);
    final yesterdayKey = dateKey(addDays(today, -1));
    final todayEntry = entriesByDate[todayKey];
    final yesterdayEntry = entriesByDate[yesterdayKey];

    final knownPhase = prediction.currentPhaseOrNull(today);
    final phase = knownPhase ?? CyclePhase.follicular;
    final phaseInfo =
        knownPhase != null ? CyclePhaseInfo.forPhase(knownPhase) : null;

    final isPartner =
        profile != null && user != null && !profile.isOwner(user.uid);
    final profileName = profile?.name.trim() ?? '';
    final contextualGreeting = knownPhase == null
        ? ContextualGreeting(
            headline: isPartner
                ? 'Mendampingi ${profileName.isEmpty ? 'Pasangan' : profileName} 💖'
                : (profileName.isEmpty
                    ? 'Selamat Datang di Siklus'
                    : 'Halo, $profileName'),
            message: isPartner
                ? 'Menunggu ${profileName.isEmpty ? 'pasanganmu' : profileName} mencatat haid pertama agar panduan fase dan perhatian muncul otomatis.'
                : 'Catat hari pertama haid untuk membuka panduan fase, prediksi akurat, dan misi self-care harianmu.',
          )
        : PersonalCareAdvisor.contextualGreeting(
            profileName: profileName,
            phase: knownPhase,
            todayEntry: todayEntry,
            yesterdayEntry: yesterdayEntry,
            isPartner: isPartner,
          );
    final bodyExplanation = PersonalCareAdvisor.explainToday(
      phase: phase,
      todayEntry: todayEntry,
      isPartner: isPartner,
      ownerName: profileName,
    );
    final missions = PersonalCareAdvisor.missionsForPhase(phase);
    final dateSubtitle = formatFullIndonesianDate(today);

    ref.listen<AppUpdateState>(appUpdateControllerProvider, (previous, next) {
      // Force update ditangani penuh oleh _ForceUpdateBarrier di SiklusApp.
      if (next.isForceUpdate) return;
      if (previous?.phase != AppUpdatePhase.updateAvailable &&
          next.phase == AppUpdatePhase.updateAvailable &&
          !next.bannerDismissed &&
          isVisible) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!context.mounted) return;
          final tickerEnabled = TickerMode.valuesOf(context).enabled;
          final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;
          if (tickerEnabled && isCurrentRoute) {
            unawaited(
              InAppUpdateDialog.showIfAvailable(
                context: context,
                updateState: next,
                onDownload: () => unawaited(
                  ref
                      .read(appUpdateControllerProvider.notifier)
                      .downloadAndApplyPatch(),
                ),
                onDismiss: () => ref
                    .read(appUpdateControllerProvider.notifier)
                    .dismissBanner(),
              ),
            );
          }
        });
      }
    });

    // Incoming love interaction banner
    final effectiveNow = (now.year == today.year &&
            now.month == today.month &&
            now.day == today.day)
        ? now
        : DateTime(today.year, today.month, today.day, 23, 59, 59);
    CoupleInteraction? incomingLove;
    for (final interaction in interactions) {
      if (user != null && interaction.senderUid != user.uid) {
        final isUnreplied = !interaction.isRead || interaction.repliedAt == null;
        final age = effectiveNow.difference(interaction.createdAt);
        final isRecent = age.inHours < 24 && age >= const Duration(minutes: -5);
        if (isUnreplied && isRecent) {
          incomingLove = interaction;
        }
        break;
      }
    }

    final loveSenderDisplayName = incomingLove == null
        ? ''
        : (incomingLove.senderName.trim().isEmpty
            ? 'Pasangan'
            : incomingLove.senderName.trim());

    return Scaffold(
      body: SafeArea(
        child: ResponsiveBounds(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (dayEntriesAsync.hasError) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.error.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: theme.colorScheme.error.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.cloud_off_rounded,
                            size: 18,
                            color: theme.colorScheme.error,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Gagal menyinkronkan riwayat siklus.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.error,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => ref.invalidate(dayEntriesProvider),
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  // Custom Header
                  Text(
                    dateSubtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    contextualGreeting.headline,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                Text(
                  contextualGreeting.message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.78),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),

                // Top banner for incoming love interaction
                if (incomingLove != null) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          CycleColors.primary.withValues(alpha: 0.12),
                          CycleColors.secondary.withValues(alpha: 0.18),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: CycleColors.primary.withValues(alpha: 0.3),
                        width: 1.2,
                      ),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _openCoupleSpace(context),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '💌 $loveSenderDisplayName baru saja mengirim: ${incomingLove.emoji} ${incomingLove.text} (Ketuk untuk membalas)',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: theme.colorScheme.onSurface,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 14,
                                color: CycleColors.adaptivePrimary(context),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],

                // OTA Update Banner (terisolasi agar progress download tidak me-rebuild HomeScreen)
                const _HomeUpdateBannerSection(),

                // Mascot Companion Card
                MascotCompanionCard(
                  character: profile?.selectedMascot ?? MascotCharacter.peachBob,
                  avatarConfig: profile?.resolvedFemaleAvatar,
                  customMascotName: profile?.mascotCustomName,
                  voiceStyle:
                      profile?.mascotVoiceStyle ?? MascotVoiceStyle.sweetRomantic,
                  phase: phase,
                  todayEntry: todayEntry,
                  isPartner: isPartner,
                  partnerName: profileName,
                  onCustomize: profile != null
                      ? () => AvatarStudioScreen.open(
                            context,
                            profile: profile,
                            initialGender: isPartner
                                ? AvatarGender.male
                                : AvatarGender.female,
                          )
                      : null,
                ),
                const SizedBox(height: 16),

                // Hero Cycle Dial
                Center(
                  child: CycleDial(
                    prediction: prediction,
                    today: today,
                  ),
                ),
                const SizedBox(height: 16),

                // Differentiated Primary CTA Button
                if (isPartner) ...[
                  Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        colors: [
                          CycleColors.primary,
                          Color(0xFFDB2777),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: CycleColors.primary.withValues(alpha: 0.25),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ElevatedButton.icon(
                      key: const Key('partnerSendLoveBtn'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () => _openCoupleSpace(context),
                      icon: const Icon(Icons.favorite_rounded, color: Colors.white),
                      label: Text(
                        'Kirim Perhatian ke ${profileName.isEmpty ? 'Pasangan' : profileName} 💖',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ] else ...[
                  // Prominent Quick Log CTA Button for Owner
                  Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        colors: [
                          CycleColors.primary,
                          Color(0xFFDB2777),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: CycleColors.primary.withValues(alpha: 0.25),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () => _openTodayLog(context, today),
                      icon: const Icon(Icons.edit_calendar_rounded, color: Colors.white),
                      label: const Text(
                        'Catat Hari Ini',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Couple Care Card (Owner Signal Sender or Partner Guide & Reaction)
                CoupleCareCard(
                  isPartner: isPartner,
                  partnerName: profileName,
                  phase: phase,
                  activeSignal: profile?.activeSignal,
                  signalReaction: profile?.signalReaction,
                  onSelectSignal: (signal) => _sendCoupleSignal(
                    context: context,
                    ref: ref,
                    profileId: profileId ?? profile?.id,
                    signal: signal,
                  ),
                  onSelectReaction: (reaction) => _sendPartnerReaction(
                    context: context,
                    ref: ref,
                    profileId: profileId ?? profile?.id,
                    reaction: reaction,
                  ),
                ),
                const SizedBox(height: 14),

                // Smart Body Explainer Card ("Kenapa Tubuhmu Merasa Begini?")
                if (bodyExplanation != null) ...[
                  BodyExplainerCard(explanation: bodyExplanation),
                  const SizedBox(height: 14),
                ],

                // Daily Self-Care Checklist (3 Phase Micro-Missions)
                if (!isPartner) ...[
                  SelfCareChecklistCard(
                    missions: missions,
                    completedIds: todayEntry?.selfCareCompleted ?? const {},
                    enabled: !dayEntriesAsync.isLoading,
                    onToggleMission: (missionId) => _toggleSelfCareMission(
                      context: context,
                      ref: ref,
                      profileId: profileId ?? profile?.id,
                      uid: user?.uid,
                      todayKey: todayKey,
                      missionId: missionId,
                      existingEntry: todayEntry,
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Daily Cycle Phase Status Card
                PhaseCard(phaseInfo: phaseInfo),
                const SizedBox(height: 14),

                // Today's Recorded Summary Card
                TodaySummaryCard(
                  entry: todayEntry,
                  isPartner: isPartner,
                  ownerName: profileName,
                ),
              ],
            ),
          ),
        ),
        ),
        ),
      ),
    );
  }
}

class _HomeUpdateBannerSection extends ConsumerWidget {
  const _HomeUpdateBannerSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final updateState = ref.watch(appUpdateControllerProvider);
    return UpdateBannerCard(
      updateState: updateState,
      onDownload: () => unawaited(
        ref.read(appUpdateControllerProvider.notifier).downloadAndApplyPatch(),
      ),
      onDismiss: () =>
          ref.read(appUpdateControllerProvider.notifier).dismissBanner(),
    );
  }
}
