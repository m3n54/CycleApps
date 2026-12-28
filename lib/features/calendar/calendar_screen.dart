import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../domain/date_formatters.dart';
import '../../domain/date_key.dart';
import '../../domain/labels.dart';
import '../../state/providers.dart';
import '../../theme/cycle_theme.dart';
import '../common/widgets/responsive_bounds.dart';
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final today = ref.watch(todayProvider);
    final byDate = ref.watch(dayEntriesByDateProvider);
    final prediction = ref.watch(predictionProvider);
    final focused = _focused ?? today;
    final selectedDay = _selected ?? today;
    final selectedEntry = byDate[dateKey(selectedDay)];

    Widget cell(DateTime day, {bool isToday = false, bool isSelected = false}) =>
        DayCell(
          day: day,
          marker: markerFor(day, byDate, prediction),
          isToday: isToday,
          isSelected: isSelected,
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Kalender Siklus')),
      body: ResponsiveBounds(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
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
                color: isDark ? CycleColors.borderDark : CycleColors.borderLight,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: CycleColors.adaptivePrimary(context).withValues(alpha: 0.14),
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
                    predictionSummary(prediction, today),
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
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              child: TableCalendar<void>(
                locale: 'id_ID',
                firstDay: DateTime(2020, 1, 1),
                lastDay: DateTime(today.year + 2, 12, 31),
                focusedDay: focused,
                selectedDayPredicate: (day) => isSameDay(day, selectedDay),
                startingDayOfWeek: StartingDayOfWeek.monday,
                availableCalendarFormats: const {CalendarFormat.month: 'Bulan'},
                headerStyle: HeaderStyle(
                  titleCentered: true,
                  formatButtonVisible: false,
                  titleTextStyle: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ) ??
                      const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                onPageChanged: (day) => setState(() => _focused = day),
                onDaySelected: (selected, newFocused) {
                  setState(() {
                    _selected = selected;
                    _focused = newFocused;
                  });
                  _openDay(selected);
                },
                calendarBuilders: CalendarBuilders(
                  defaultBuilder: (context, day, _) => cell(day),
                  todayBuilder: (context, day, _) => cell(day, isToday: true),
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
                      TextButton.icon(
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
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    )
                  else ...[
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (selectedEntry.flow != null)
                          Chip(
                            label: Text('Aliran: ${flowLabels[selectedEntry.flow!]}'),
                            visualDensity: VisualDensity.compact,
                          ),
                        if (selectedEntry.energy != null)
                          Chip(
                            avatar: const Icon(Icons.bolt_rounded, size: 16),
                            label: Text('Energi: ${energyLabels[selectedEntry.energy!]}'),
                            visualDensity: VisualDensity.compact,
                          ),
                        if (selectedEntry.cervicalMucus != null)
                          Chip(
                            avatar: const Icon(Icons.opacity_rounded, size: 16),
                            label: Text(cervicalMucusLabels[selectedEntry.cervicalMucus!] ?? ''),
                            visualDensity: VisualDensity.compact,
                          ),
                        if (selectedEntry.sexualActivity != null)
                          Chip(
                            avatar: const Icon(Icons.favorite_rounded, size: 16),
                            label: Text(sexualActivityLabels[selectedEntry.sexualActivity!] ?? ''),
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
                            avatar: const Icon(Icons.task_alt_rounded, size: 16),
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
                            color: CycleColors.primary.withValues(alpha: 0.15),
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

          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              cycleDisclaimer,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
        ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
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
              Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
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
        pill(dot(border: periodColor), 'Prediksi haid'),
        pill(dot(fill: fertileColor.withValues(alpha: 0.25)), 'Masa subur'),
        pill(dot(fill: fertileColor), 'Ovulasi'),
      ],
    );
  }
}
