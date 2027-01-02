import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/app_error.dart';
import '../../domain/cycle_phase.dart';
import '../../domain/date_formatters.dart';
import '../../domain/date_key.dart';
import '../../domain/day_entry.dart';
import '../../domain/labels.dart';
import '../../state/providers.dart';
import '../../theme/cycle_theme.dart';
import 'widgets/category_section.dart';
import 'widgets/selectable_tile.dart';

class DayLogScreen extends ConsumerStatefulWidget {
  const DayLogScreen({super.key, required this.date});
  final DateTime date;

  @override
  ConsumerState<DayLogScreen> createState() => _DayLogScreenState();
}

class _DayLogScreenState extends ConsumerState<DayLogScreen> {
  FlowLevel? _flow;
  Energy? _energy;
  final Set<Mood> _moods = {};
  final Set<Symptom> _symptoms = {};
  CervicalMucus? _cervicalMucus;
  SexualActivity? _sexualActivity;
  Set<String> _selfCareCompleted = {};
  final _note = TextEditingController();
  bool _hydrated = false;
  bool _hasUserEdited = false;
  bool _isLoadingRemote = false;
  String? _loadError;

  String get _key => dateKey(widget.date);

  bool get _isOutsideStreamWindow {
    final today = ref.read(todayProvider);
    final cutoff = addDays(today, -550);
    return daysBetween(cutoff, dateOnly(widget.date)) < 0;
  }

  void _applyEntry(DayEntry e) {
    _flow = e.flow;
    _symptoms
      ..clear()
      ..addAll(e.symptoms);
    _moods
      ..clear()
      ..addAll(e.moods);
    _energy = e.energy;
    _cervicalMucus = e.cervicalMucus;
    _sexualActivity = e.sexualActivity;
    _selfCareCompleted = {...e.selfCareCompleted};
    _note.text = e.note;
  }

  void _hydrateFromEntries(List<DayEntry> entries) {
    if (_hydrated || _hasUserEdited) return;
    _hydrated = true;
    for (final e in entries) {
      if (e.date == _key) {
        _applyEntry(e);
        break;
      }
    }
  }

  Future<void> _fetchHistoricalEntry() async {
    try {
      final profileId =
          ref.read(activeProfileIdProvider).unwrapPrevious().valueOrNull ??
              await ref
                  .read(activeProfileIdProvider.future)
                  .timeout(const Duration(seconds: 15));
      if (profileId == null) {
        if (mounted) {
          setState(() {
            _isLoadingRemote = false;
            _loadError =
                'Profil aktif tidak ditemukan. Periksa koneksi internet lalu coba lagi.';
          });
        }
        return;
      }
      final remote = await ref
          .read(dayRepositoryProvider)
          .fetchDay(
            profileId: profileId,
            date: _key,
          )
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      setState(() {
        if (remote != null && !_hasUserEdited) {
          _applyEntry(remote);
        }
        _hydrated = true;
        _isLoadingRemote = false;
        _loadError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingRemote = false;
        _loadError = appErrorMessage(
          e,
          fallback:
              'Gagal memuat catatan lama. Periksa koneksi internet lalu coba lagi.',
        );
      });
    }
  }

  void _retryFetchHistorical() {
    setState(() {
      _isLoadingRemote = true;
      _loadError = null;
    });
    unawaited(_fetchHistoricalEntry());
  }

  void _retryStreamLoad() {
    ref.invalidate(dayEntriesProvider);
  }

  static final _flowOptions = <(FlowLevel, String, IconData)>[
    (FlowLevel.spotting, flowLabels[FlowLevel.spotting]!, Icons.water_drop_outlined),
    (FlowLevel.light, flowLabels[FlowLevel.light]!, Icons.water_drop),
    (FlowLevel.medium, flowLabels[FlowLevel.medium]!, Icons.invert_colors),
    (FlowLevel.heavy, flowLabels[FlowLevel.heavy]!, Icons.opacity),
  ];

  static final _energyOptions = <(Energy, String, IconData)>[
    (Energy.low, energyLabels[Energy.low]!, Icons.battery_2_bar_rounded),
    (Energy.medium, energyLabels[Energy.medium]!, Icons.battery_5_bar_rounded),
    (Energy.high, energyLabels[Energy.high]!, Icons.bolt_rounded),
  ];

  static final _moodOptions = <(Mood, String, IconData)>[
    (Mood.happy, moodLabels[Mood.happy]!, Icons.sentiment_very_satisfied),
    (Mood.calm, moodLabels[Mood.calm]!, Icons.spa),
    (Mood.sensitive, moodLabels[Mood.sensitive]!, Icons.favorite),
    (Mood.sad, moodLabels[Mood.sad]!, Icons.sentiment_dissatisfied),
    (Mood.anxious, moodLabels[Mood.anxious]!, Icons.mood_bad),
    (Mood.irritable, moodLabels[Mood.irritable]!, Icons.local_fire_department),
  ];

  static final _symptomOptions = <(Symptom, String, IconData)>[
    (Symptom.cramps, symptomLabels[Symptom.cramps]!, Icons.sick_outlined),
    (Symptom.headache, symptomLabels[Symptom.headache]!, Icons.psychology),
    (
      Symptom.breastTenderness,
      symptomLabels[Symptom.breastTenderness]!,
      Icons.favorite_border,
    ),
    (Symptom.acne, symptomLabels[Symptom.acne]!, Icons.face),
    (
      Symptom.backache,
      symptomLabels[Symptom.backache]!,
      Icons.airline_seat_recline_normal,
    ),
    (Symptom.bloating, symptomLabels[Symptom.bloating]!, Icons.circle_outlined),
    (
      Symptom.nausea,
      symptomLabels[Symptom.nausea]!,
      Icons.sentiment_very_dissatisfied,
    ),
  ];

  static final _cervicalMucusOptions = <(CervicalMucus, String, IconData)>[
    (CervicalMucus.dry, cervicalMucusLabels[CervicalMucus.dry]!, Icons.wb_sunny_outlined),
    (
      CervicalMucus.sticky,
      cervicalMucusLabels[CervicalMucus.sticky]!,
      Icons.water_drop_outlined,
    ),
    (
      CervicalMucus.creamy,
      cervicalMucusLabels[CervicalMucus.creamy]!,
      Icons.cloud_outlined,
    ),
    (
      CervicalMucus.eggWhite,
      cervicalMucusLabels[CervicalMucus.eggWhite]!,
      Icons.auto_awesome_outlined,
    ),
  ];

  static final _sexualActivityOptions = <(SexualActivity, String, IconData)>[
    (
      SexualActivity.none,
      sexualActivityLabels[SexualActivity.none]!,
      Icons.do_not_disturb_on_outlined,
    ),
    (
      SexualActivity.protected,
      sexualActivityLabels[SexualActivity.protected]!,
      Icons.verified_user_outlined,
    ),
    (
      SexualActivity.unprotected,
      sexualActivityLabels[SexualActivity.unprotected]!,
      Icons.favorite_border_rounded,
    ),
    (
      SexualActivity.highDrive,
      sexualActivityLabels[SexualActivity.highDrive]!,
      Icons.local_fire_department_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    if (_isOutsideStreamWindow) {
      _isLoadingRemote = true;
      unawaited(_fetchHistoricalEntry());
    } else {
      final entriesAsync = ref.read(dayEntriesProvider);
      if (entriesAsync.hasValue && !entriesAsync.hasError) {
        _hydrateFromEntries(entriesAsync.value!);
      }
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _save({required bool isPartner, required String? effectiveError}) {
    if (isPartner || _isLoadingRemote || effectiveError != null) return;
    final profileId =
        ref.read(activeProfileIdProvider).unwrapPrevious().valueOrNull;
    final user = ref.read(authStateProvider).unwrapPrevious().valueOrNull;
    if (profileId == null || user == null) return;
    final latestSelfCare = !_isOutsideStreamWindow
        ? (ref.read(dayEntriesByDateProvider)[_key]?.selfCareCompleted ??
            _selfCareCompleted)
        : _selfCareCompleted;
    final entry = DayEntry(
      date: _key,
      flow: _flow,
      symptoms: {..._symptoms},
      moods: {..._moods},
      energy: _energy,
      cervicalMucus: _cervicalMucus,
      sexualActivity: _sexualActivity,
      selfCareCompleted: {...latestSelfCare},
      note: _note.text.trim(),
    );
    final messenger = ScaffoldMessenger.maybeOf(context);
    // Tidak di-await: saat offline Future baru selesai setelah sinkron.
    unawaited(
      ref
          .read(dayRepositoryProvider)
          .saveDay(
            profileId: profileId,
            uid: user.uid,
            entry: entry,
          )
          .catchError((Object e) {
        if (kDebugMode) debugPrint('Gagal menyimpan catatan harian: $e');
        if (messenger != null && messenger.mounted) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text('Gagal menyimpan catatan harian. Coba lagi.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }),
    );
    Navigator.of(context).pop();
  }

  void _toggleMood(Mood mood) {
    setState(() {
      _hasUserEdited = true;
      if (_moods.contains(mood)) {
        _moods.remove(mood);
      } else {
        _moods.add(mood);
      }
    });
  }

  void _toggleSymptom(Symptom symptom) {
    setState(() {
      _hasUserEdited = true;
      if (_symptoms.contains(symptom)) {
        _symptoms.remove(symptom);
      } else {
        _symptoms.add(symptom);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final entriesAsync = ref.watch(dayEntriesProvider);
    final profile = ref.watch(activeProfileProvider).unwrapPrevious().valueOrNull;
    final uid = ref.watch(authStateProvider).unwrapPrevious().valueOrNull?.uid;
    final isPartner = profile != null && uid != null && !profile.isOwner(uid);

    ref.listen<AsyncValue<List<DayEntry>>>(dayEntriesProvider, (_, next) {
      if (!_isOutsideStreamWindow &&
          next.hasValue &&
          !next.hasError &&
          !_hydrated &&
          !_hasUserEdited &&
          mounted) {
        setState(() => _hydrateFromEntries(next.value!));
      }
    });

    final isInitialLoading = _isLoadingRemote ||
        (!_isOutsideStreamWindow && !_hydrated && entriesAsync.isLoading);
    final streamError =
        !_isOutsideStreamWindow && !_hydrated && entriesAsync.hasError
            ? appErrorMessage(
                entriesAsync.error!,
                fallback:
                    'Gagal memuat catatan harian. Periksa koneksi internet lalu coba lagi.',
              )
            : null;
    final effectiveError = _loadError ?? streamError;

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = CycleColors.adaptivePrimary(context);
    final accent = CycleColors.adaptiveAccent(context);
    final menstrualColor =
        CycleColors.adaptiveForPhase(context, CyclePhase.menstrual);
    final follicularColor =
        CycleColors.adaptiveForPhase(context, CyclePhase.follicular);
    final lutealColor =
        CycleColors.adaptiveForPhase(context, CyclePhase.luteal);
    final formattedDate = formatDayMonthYearIndonesian(widget.date);

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: Text('Catatan $formattedDate'),
      ),
      body: isInitialLoading
          ? const Center(child: CircularProgressIndicator())
          : effectiveError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.cloud_off_rounded,
                          size: 40,
                          color: theme.colorScheme.error,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          effectiveError,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          key: const Key('dayLogRetryBtn'),
                          onPressed: _isOutsideStreamWindow
                              ? _retryFetchHistorical
                              : _retryStreamLoad,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (isPartner)
                            Container(
                              key: const Key('dayLogPartnerReadOnlyBanner'),
                              margin: const EdgeInsets.only(bottom: 14),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: accent.withValues(
                                  alpha: isDark ? 0.18 : 0.10,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: accent.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.lock_outline_rounded,
                                    color: accent,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Mode Pasangan (Hanya Baca) — Catatan kesehatan ini hanya dapat diubah oleh ${profile.name}.',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: theme.colorScheme.onSurface,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          IgnorePointer(
                            ignoring: isPartner,
                            child: CategorySection(
                              title: 'Aliran Darah',
                              subtitle: isPartner
                                  ? 'Intensitas haid ${profile.name} hari ini'
                                  : 'Pilih intensitas haid hari ini',
                              icon: Icons.water_drop_rounded,
                              accentColor: menstrualColor,
                              child: Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  for (final (level, label, icon) in _flowOptions)
                                    SelectableTile(
                                      label: label,
                                      icon: icon,
                                      selected: _flow == level,
                                      activeColor: menstrualColor,
                                      onTap: () => setState(() {
                                        _hasUserEdited = true;
                                        _flow = _flow == level ? null : level;
                                      }),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          IgnorePointer(
                            ignoring: isPartner,
                            child: CategorySection(
                              title: 'Tingkat Energi',
                              subtitle: isPartner
                                  ? 'Stamina ${profile.name} hari ini'
                                  : 'Bagaimana stamina tubuh Anda?',
                              icon: Icons.bolt_rounded,
                              accentColor: primary,
                              child: Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  for (final (energy, label, icon) in _energyOptions)
                                    SelectableTile(
                                      label: label,
                                      icon: icon,
                                      selected: _energy == energy,
                                      activeColor: primary,
                                      onTap: () => setState(() {
                                        _hasUserEdited = true;
                                        _energy =
                                            _energy == energy ? null : energy;
                                      }),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          IgnorePointer(
                            ignoring: isPartner,
                            child: CategorySection(
                              title: 'Suasana Hati',
                              subtitle: isPartner
                                  ? 'Perasaan ${profile.name} hari ini'
                                  : 'Bisa pilih lebih dari satu',
                              icon: Icons.mood_rounded,
                              accentColor: accent,
                              child: Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  for (final (mood, label, icon) in _moodOptions)
                                    SelectableTile(
                                      label: label,
                                      icon: icon,
                                      selected: _moods.contains(mood),
                                      activeColor: accent,
                                      onTap: () => _toggleMood(mood),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          IgnorePointer(
                            ignoring: isPartner,
                            child: CategorySection(
                              title: 'Gejala Tubuh',
                              subtitle: 'Keluhan fisik yang dirasakan',
                              icon: Icons.healing_rounded,
                              accentColor: primary,
                              child: Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  for (final (symptom, label, icon)
                                      in _symptomOptions)
                                    SelectableTile(
                                      label: label,
                                      icon: icon,
                                      selected: _symptoms.contains(symptom),
                                      activeColor: primary,
                                      onTap: () => _toggleSymptom(symptom),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          IgnorePointer(
                            ignoring: isPartner,
                            child: CategorySection(
                              title: 'Cairan Serviks',
                              subtitle: 'Indikator alami masa subur',
                              icon: Icons.opacity_rounded,
                              accentColor: follicularColor,
                              child: Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  for (final (mucus, label, icon)
                                      in _cervicalMucusOptions)
                                    SelectableTile(
                                      label: label,
                                      icon: icon,
                                      selected: _cervicalMucus == mucus,
                                      activeColor: follicularColor,
                                      onTap: () => setState(() {
                                        _hasUserEdited = true;
                                        _cervicalMucus =
                                            _cervicalMucus == mucus ? null : mucus;
                                      }),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          IgnorePointer(
                            ignoring: isPartner,
                            child: CategorySection(
                              title: 'Aktivitas Seksual',
                              subtitle: 'Catatan keintiman harian',
                              icon: Icons.favorite_rounded,
                              accentColor: lutealColor,
                              child: Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  for (final (activity, label, icon)
                                      in _sexualActivityOptions)
                                    SelectableTile(
                                      label: label,
                                      icon: icon,
                                      selected: _sexualActivity == activity,
                                      activeColor: lutealColor,
                                      onTap: () => setState(() {
                                        _hasUserEdited = true;
                                        _sexualActivity =
                                            _sexualActivity == activity
                                                ? null
                                                : activity;
                                      }),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          CategorySection(
                            title: 'Catatan Harian',
                            subtitle: isPartner
                                ? 'Catatan ${profile.name} hari ini'
                                : 'Catatan harian (terlihat oleh pasangan jika terhubung)',
                            icon: Icons.edit_note_rounded,
                            accentColor: primary,
                            child: TextField(
                              key: const Key('note'),
                              controller: _note,
                              readOnly: isPartner,
                              onChanged:
                                  isPartner ? null : (_) => _hasUserEdited = true,
                              maxLines: 4,
                              maxLength: 2000,
                              decoration: InputDecoration(
                                hintText: isPartner
                                    ? 'Belum ada catatan tertulis.'
                                    : 'Ceritakan bagaimana perasaan dan kondisi Anda hari ini...',
                                filled: true,
                                fillColor: isDark
                                    ? CycleColors.backgroundDark
                                    : CycleColors.backgroundLight,
                                contentPadding: const EdgeInsets.all(14),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide(
                                    color: isDark
                                        ? CycleColors.borderDark
                                        : CycleColors.borderLight,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide(
                                    color: isDark
                                        ? CycleColors.borderDark
                                        : CycleColors.borderLight,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide(
                                    color: primary,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
      bottomNavigationBar: isPartner
          ? null
          : Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                color: isDark ? CycleColors.surfaceDark : CycleColors.surfaceLight,
                border: Border(
                  top: BorderSide(
                    color: isDark ? CycleColors.borderDark : CycleColors.borderLight,
                  ),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 680,
                      minHeight: 52,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: (isInitialLoading || effectiveError != null)
                            ? null
                            : () => _save(
                                  isPartner: isPartner,
                                  effectiveError: effectiveError,
                                ),
                        style: FilledButton.styleFrom(
                          backgroundColor: CycleColors.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        icon: const Icon(
                          Icons.check_circle_outline_rounded,
                          size: 20,
                        ),
                        label: const Text('Simpan Catatan'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
