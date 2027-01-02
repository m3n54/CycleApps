import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../domain/cycle_phase.dart';
import '../../domain/date_formatters.dart';
import '../../domain/date_key.dart';
import '../../domain/labels.dart';
import '../../state/providers.dart';
import '../../theme/cycle_theme.dart';
import '../log/day_log_screen.dart';
import 'day_marker.dart';
import 'prediction_summary.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime? _focused;
  DateTime? _selected;

  void _openDay(DateTime day) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => DayLogScreen(date: day)),
    );
  }

  DateTime _clampDate(DateTime value, DateTime min, DateTime max) {
    if (value.isBefore(min)) return min;
    if (value.isAfter(max)) return max;
    return value;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final today = ref.watch(todayProvider);
    final user = ref.watch(authStateProvider).unwrapPrevious().valueOrNull;
    final profile =
        ref.watch(activeProfileProvider).unwrapPrevious().valueOrNull;
    final isPartner =
        profile != null && user != null && !profile.isOwner(user.uid);
    final ownerName = profile?.name.trim() ?? '';
    final entriesAsync = ref.watch(dayEntriesProvider);
    final byDate = ref.watch(dayEntriesByDateProvider);
    final prediction = ref.watch(predictionProvider);

    final firstDay = DateTime(2020, 1, 1);
    final lastDay = DateTime(today.year + 2, 12, 31);
    final focused = _clampDate(_focused ?? today, firstDay, lastDay);
    final selectedDay = _selected ?? today;
    final selectedEntry = byDate[dateKey(selectedDay)];
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14.0;
    final daysOfWeekHeight = (24.0 * textScale).clamp(24.0, 44.0);
    final rowHeight = (52.0 * textScale).clamp(52.0, 84.0);

    Widget cell(DateTime day, {bool isToday = false, bool isSelected = false}) =>
        DayCell(
          day: day,
          marker: markerFor(day, byDate, prediction),
          isToday: isToday,
          isSelected: isSelected,
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Kalender Siklus')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: EdgeInsets.fromLTRB(16, 8, 16, isPartner ? 28 : 96),
            children: [
              if (entriesAsync.hasError) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                          'Gagal memuat catatan kalender.',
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
              // Prediction Summary Banner Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [
                            CycleColors.surfaceDark,
                            CycleColors.phaseMenstrual.withValues(alpha: 0.15),
                          ]
                        : [
                            const Color(0xFFFFF1F5),
                            const Color(0xFFFDF2F8),
                          ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark
                        ? CycleColors.borderDark
                        : CycleColors.borderLight,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: CycleColors.adaptivePrimary(context)
                            .withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        color: CycleColors.adaptivePrimary(context),
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        predictionSummary(
                          prediction,
                          today,
                          isPartner: isPartner,
                          ownerName: ownerName,
                        ),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Calendar Card
              Card(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                  child: TableCalendar<void>(
                    locale: 'id_ID',
                    firstDay: firstDay,
                    lastDay: lastDay,
                    focusedDay: focused,
                    daysOfWeekHeight: daysOfWeekHeight,
                    rowHeight: rowHeight,
                    selectedDayPredicate: (day) => isSameDay(day, selectedDay),
                    startingDayOfWeek: StartingDayOfWeek.monday,
                    availableCalendarFormats: const {
                      CalendarFormat.month: 'Bulan',
                    },
                    headerStyle: HeaderStyle(
                      titleCentered: true,
                      formatButtonVisible: false,
                      leftChevronIcon: Icon(
                        Icons.chevron_left_rounded,
                        color: theme.colorScheme.onSurface,
                      ),
                      rightChevronIcon: Icon(
                        Icons.chevron_right_rounded,
                        color: theme.colorScheme.onSurface,
                      ),
                      titleTextStyle: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ) ??
                          const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    daysOfWeekStyle: DaysOfWeekStyle(
                      weekdayStyle: TextStyle(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.78),
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                      weekendStyle: TextStyle(
                        color: CycleColors.adaptivePrimary(context),
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    calendarStyle: CalendarStyle(
                      outsideTextStyle: TextStyle(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.38),
                      ),
                    ),
                    onPageChanged: (day) => setState(() => _focused = day),
                    onDaySelected: (selected, newFocused) {
                      setState(() {
                        _selected = selected;
                        _focused = newFocused;
                      });
                      if (!isPartner) {
                        _openDay(selected);
                      }
                    },
                    calendarBuilders: CalendarBuilders(
                      defaultBuilder: (context, day, _) => cell(day),
                      todayBuilder: (context, day, _) =>
                          cell(day, isToday: true),
                      selectedBuilder: (context, day, _) => cell(
                        day,
                        isToday: isSameDay(day, today),
                        isSelected: true,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Legend Pills
              const _Legend(),
              const SizedBox(height: 16),

              // Selected Day Detail Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              formatFullIndonesianDate(selectedDay),
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (!isPartner)
                            TextButton.icon(
                              key: const Key('calendarEditDayBtn'),
                              onPressed: () => _openDay(selectedDay),
                              icon: const Icon(Icons.edit_outlined, size: 16),
                              label: const Text('Catat / Edit'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (selectedEntry == null || selectedEntry.isEmpty)
                        Text(
                          'Belum ada catatan pada tanggal ini.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: CycleColors.adaptiveSecondaryText(context),
                          ),
                        )
                      else ...[
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            if (selectedEntry.flow != null)
                              Chip(
                                label: Text(
                                  'Aliran: ${flowLabels[selectedEntry.flow!] ?? selectedEntry.flow!.name}',
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                            if (selectedEntry.energy != null)
                              Chip(
                                avatar: const Icon(Icons.bolt_rounded, size: 16),
                                label: Text(
                                  'Energi: ${energyLabels[selectedEntry.energy!] ?? selectedEntry.energy!.name}',
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                            if (selectedEntry.cervicalMucus != null)
                              Chip(
                                avatar:
                                    const Icon(Icons.opacity_rounded, size: 16),
                                label: Text(
                                  cervicalMucusLabels[
                                          selectedEntry.cervicalMucus!] ??
                                      '',
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                            if (selectedEntry.sexualActivity != null)
                              Chip(
                                avatar:
                                    const Icon(Icons.favorite_rounded, size: 16),
                                label: Text(
                                  sexualActivityLabels[
                                          selectedEntry.sexualActivity!] ??
                                      '',
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                            for (final s in selectedEntry.symptoms)
                              Chip(
                                label: Text(symptomLabels[s] ?? s.name),
                                visualDensity: VisualDensity.compact,
                              ),
                            for (final m in selectedEntry.moods)
                              Chip(
                                label: Text(moodLabels[m] ?? m.name),
                                visualDensity: VisualDensity.compact,
                              ),
                            if (selectedEntry.selfCareCompleted.isNotEmpty)
                              Chip(
                                avatar: const Icon(
                                  Icons.task_alt_rounded,
                                  size: 16,
                                ),
                                label: Text(
                                  'Self-care: ${selectedEntry.selfCareCompleted.length} misi',
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                          ],
                        ),
                        if (selectedEntry.note.trim().isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? CycleColors.surfaceDark
                                  : CycleColors.primary.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color:
                                    CycleColors.primary.withValues(alpha: 0.15),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.edit_note_rounded,
                                  size: 18,
                                  color: CycleColors.adaptivePrimary(context),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    selectedEntry.note,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      height: 1.4,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  cycleDisclaimer,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: CycleColors.adaptiveSecondaryText(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: isPartner
          ? null
          : FloatingActionButton.extended(
              backgroundColor: CycleColors.primary,
              foregroundColor: Colors.white,
              onPressed: () => _openDay(today),
              icon: const Icon(Icons.edit_calendar_rounded),
              label: const Text('Catat hari ini'),
            ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final adaptivePeriod =
        CycleColors.adaptiveForPhase(context, CyclePhase.menstrual);
    final adaptiveFertile = CycleColors.adaptiveAccent(context);

    Widget pill(Widget dot, String label) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Theme.of(context).brightness == Brightness.dark
                  ? CycleColors.borderDark
                  : CycleColors.borderLight,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              dot,
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );

    Widget dot({Color? fill, Color? border}) => Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: fill,
            shape: BoxShape.circle,
            border: border != null ? Border.all(color: border, width: 2) : null,
          ),
        );

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        pill(dot(fill: periodColor), 'Haid'),
        pill(dot(border: adaptivePeriod), 'Prediksi haid'),
        pill(dot(fill: adaptiveFertile.withValues(alpha: 0.25)), 'Masa subur'),
        pill(dot(fill: adaptiveFertile), 'Ovulasi'),
      ],
    );
  }
}
