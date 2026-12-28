import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/app_error.dart';
import '../../domain/date_formatters.dart';
import '../../domain/date_key.dart';
import '../../domain/day_entry.dart';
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
      final profileId = ref.read(activeProfileIdProvider).valueOrNull ??
          await ref.read(activeProfileIdProvider.future);
      if (profileId == null) {
        if (mounted) {
          setState(() {
            _hydrated = true;
            _isLoadingRemote = false;
            _loadError = null;
          });
        }
        return;
      }
      final remote = await ref.read(dayRepositoryProvider).fetchDay(
            profileId: profileId,
            date: _key,
          );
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

  static const _flowOptions = <(FlowLevel, String, IconData)>[
    (FlowLevel.spotting, 'Spotting', Icons.water_drop_outlined),
    (FlowLevel.light, 'Ringan', Icons.water_drop),
    (FlowLevel.medium, 'Sedang', Icons.invert_colors),
    (FlowLevel.heavy, 'Deras', Icons.opacity),
  ];

  static const _energyOptions = <(Energy, String, IconData)>[
    (Energy.low, 'Lemas', Icons.battery_2_bar_rounded),
    (Energy.medium, 'Normal', Icons.battery_5_bar_rounded),
    (Energy.high, 'Bertenaga', Icons.bolt_rounded),
  ];

  static const _moodOptions = <(Mood, String, IconData)>[
    (Mood.happy, 'Senang', Icons.sentiment_very_satisfied),
    (Mood.calm, 'Tenang', Icons.spa),
    (Mood.sensitive, 'Sensitif', Icons.favorite),
    (Mood.sad, 'Sedih', Icons.sentiment_dissatisfied),
    (Mood.anxious, 'Cemas', Icons.mood_bad),
    (Mood.irritable, 'Mudah Marah', Icons.local_fire_department),
  ];

  static const _symptomOptions = <(Symptom, String, IconData)>[
    (Symptom.cramps, 'Kram', Icons.sick_outlined),
    (Symptom.headache, 'Sakit kepala', Icons.psychology),
    (Symptom.breastTenderness, 'Nyeri payudara', Icons.favorite_border),
    (Symptom.acne, 'Jerawat', Icons.face),
    (Symptom.backache, 'Sakit punggung', Icons.airline_seat_recline_normal),
    (Symptom.bloating, 'Kembung', Icons.circle_outlined),
    (Symptom.nausea, 'Mual', Icons.sentiment_very_dissatisfied),
  ];

  static const _cervicalMucusOptions = <(CervicalMucus, String, IconData)>[
    (CervicalMucus.dry, 'Kering', Icons.wb_sunny_outlined),
    (CervicalMucus.sticky, 'Lengket', Icons.water_drop_outlined),
    (CervicalMucus.creamy, 'Krimi', Icons.cloud_outlined),
    (CervicalMucus.eggWhite, 'Bening & Licin', Icons.auto_awesome_outlined),
  ];

  static const _sexualActivityOptions = <(SexualActivity, String, IconData)>[
    (SexualActivity.none, 'Tidak Ada', Icons.do_not_disturb_on_outlined),
    (SexualActivity.protected, 'Dengan Pengaman', Icons.verified_user_outlined),
    (SexualActivity.unprotected, 'Tanpa Pengaman', Icons.favorite_border_rounded),
    (SexualActivity.highDrive, 'Hasrat Tinggi', Icons.local_fire_department_rounded),
  ];

  @override
  void initState() {
    super.initState();
    if (_isOutsideStreamWindow) {
      _isLoadingRemote = true;
      unawaited(_fetchHistoricalEntry());
    } else {
      final entriesAsync = ref.read(dayEntriesProvider);
      if (entriesAsync.hasValue) {
        _hydrateFromEntries(entriesAsync.value!);
      }
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _save() {
    if (_isLoadingRemote || _loadError != null) return;
    final profileId = ref.read(activeProfileIdProvider).valueOrNull;
    final user = ref.read(authStateProvider).valueOrNull;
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
    ref.listen<AsyncValue<List<DayEntry>>>(dayEntriesProvider, (_, next) {
      if (!_isOutsideStreamWindow &&
          next.hasValue &&
          !_hydrated &&
          !_hasUserEdited &&
          mounted) {
        setState(() => _hydrateFromEntries(next.value!));
      }
    });

    final isInitialLoading =
        _isLoadingRemote || (!_isOutsideStreamWindow && !_hydrated && entriesAsync.isLoading);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = CycleColors.adaptivePrimary(context);
    final accent = CycleColors.adaptiveAccent(context);
    final formattedDate = formatDayMonthYearIndonesian(widget.date);

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: Text('Catatan $formattedDate'),
      ),
      body: isInitialLoading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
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
                          _loadError!,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          key: const Key('dayLogRetryBtn'),
                          onPressed: _retryFetchHistorical,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CategorySection(
              title: 'Aliran Darah',
              subtitle: 'Pilih intensitas haid hari ini',
              icon: Icons.water_drop_rounded,
              accentColor: CycleColors.phaseMenstrual,
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final (level, label, icon) in _flowOptions)
                    SelectableTile(
                      label: label,
                      icon: icon,
                      selected: _flow == level,
                      activeColor: CycleColors.phaseMenstrual,
                      onTap: () => setState(() {
                        _hasUserEdited = true;
                        _flow = _flow == level ? null : level;
                      }),
                    ),
                ],
              ),
            ),
            CategorySection(
              title: 'Tingkat Energi',
              subtitle: 'Bagaimana stamina tubuh Anda?',
              icon: Icons.bolt_rounded,
              accentColor: CycleColors.secondary,
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final (energy, label, icon) in _energyOptions)
                    SelectableTile(
                      label: label,
                      icon: icon,
                      selected: _energy == energy,
                      activeColor: CycleColors.secondary,
                      onTap: () => setState(() {
                        _hasUserEdited = true;
                        _energy = _energy == energy ? null : energy;
                      }),
                    ),
                ],
              ),
            ),
            CategorySection(
              title: 'Suasana Hati',
              subtitle: 'Bisa pilih lebih dari satu',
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
            CategorySection(
              title: 'Gejala Tubuh',
              subtitle: 'Keluhan fisik yang dirasakan',
              icon: Icons.healing_rounded,
              accentColor: primary,
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final (symptom, label, icon) in _symptomOptions)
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
            CategorySection(
              title: 'Cairan Serviks',
              subtitle: 'Indikator alami masa subur',
              icon: Icons.opacity_rounded,
              accentColor: CycleColors.phaseFollicular,
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final (mucus, label, icon) in _cervicalMucusOptions)
                    SelectableTile(
                      label: label,
                      icon: icon,
                      selected: _cervicalMucus == mucus,
                      activeColor: CycleColors.phaseFollicular,
                      onTap: () => setState(() {
                        _hasUserEdited = true;
                        _cervicalMucus = _cervicalMucus == mucus ? null : mucus;
                      }),
                    ),
                ],
              ),
            ),
            CategorySection(
              title: 'Aktivitas Seksual',
              subtitle: 'Catatan keintiman harian',
              icon: Icons.favorite_rounded,
              accentColor: CycleColors.phaseLuteal,
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final (activity, label, icon) in _sexualActivityOptions)
                    SelectableTile(
                      label: label,
                      icon: icon,
                      selected: _sexualActivity == activity,
                      activeColor: CycleColors.phaseLuteal,
                      onTap: () => setState(() {
                        _hasUserEdited = true;
                        _sexualActivity = _sexualActivity == activity ? null : activity;
                      }),
                    ),
                ],
              ),
            ),
            CategorySection(
              title: 'Catatan Harian',
              subtitle: 'Jurnal pribadi Anda',
              icon: Icons.edit_note_rounded,
              accentColor: primary,
              child: TextField(
                key: const Key('note'),
                controller: _note,
                onChanged: (_) => _hasUserEdited = true,
                maxLines: 4,
                maxLength: 2000,
                decoration: InputDecoration(
                  hintText: 'Ceritakan bagaimana perasaan dan kondisi Anda hari ini...',
                  filled: true,
                  fillColor: isDark ? CycleColors.backgroundDark : CycleColors.backgroundLight,
                  contentPadding: const EdgeInsets.all(14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: isDark ? CycleColors.borderDark : CycleColors.borderLight,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: isDark ? CycleColors.borderDark : CycleColors.borderLight,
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
      bottomNavigationBar: Container(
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
          child: SizedBox(
            height: 52,
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: (isInitialLoading || _loadError != null) ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: CycleColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              icon: const Icon(Icons.check_circle_outline_rounded, size: 20),
              label: const Text('Simpan Catatan'),
            ),
          ),
        ),
      ),
    );
  }
}
