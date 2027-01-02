import 'package:flutter/material.dart';

import '../../../domain/cycle_phase.dart';
import '../../../domain/day_entry.dart';
import '../../../domain/labels.dart';
import '../../../theme/cycle_theme.dart';
import '../../insights/insights_screen.dart';

class TodaySummaryCard extends StatelessWidget {
  const TodaySummaryCard({
    super.key,
    this.entry,
    this.isPartner = false,
    this.ownerName = '',
  });

  final DayEntry? entry;
  final bool isPartner;
  final String ownerName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = CycleColors.adaptivePrimary(context);
    final accent = CycleColors.adaptiveAccent(context);
    final cardColor = isDark ? CycleColors.surfaceDark : CycleColors.surfaceLight;
    final borderColor = isDark ? CycleColors.borderDark : CycleColors.borderLight;
    final hasData = entry != null && !entry!.isEmpty;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: CycleColors.primary.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.today_rounded,
                size: 18,
                color: primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Ringkasan Hari Ini',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!hasData)
            Text(
              isPartner
                  ? '${ownerName.trim().isNotEmpty ? ownerName.trim() : 'Pasangan'} belum mencatat kondisi hari ini.'
                  : 'Belum ada catatan hari ini. Luangkan 1 menit untuk mencatat kondisi tubuh Anda.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.68),
                height: 1.4,
              ),
            )
          else ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (entry!.flow != null)
                  _SummaryChip(
                    icon: Icons.water_drop_rounded,
                    label: flowLabels[entry!.flow!] ?? entry!.flow!.name,
                    color: CycleColors.adaptiveForPhase(
                      context,
                      CyclePhase.menstrual,
                    ),
                  ),
                if (entry!.energy != null)
                  _SummaryChip(
                    icon: Icons.bolt_rounded,
                    label: energyLabels[entry!.energy!] ?? entry!.energy!.name,
                    color: primary,
                  ),
                for (final symptom in entry!.symptoms)
                  _SummaryChip(
                    icon: Icons.healing_rounded,
                    label: symptomLabels[symptom] ?? symptom.name,
                    color: primary,
                  ),
                for (final mood in entry!.moods)
                  _SummaryChip(
                    icon: Icons.mood_rounded,
                    label: moodLabels[mood] ?? mood.name,
                    color: accent,
                  ),
                if (entry!.cervicalMucus != null)
                  _SummaryChip(
                    icon: Icons.opacity_rounded,
                    label: cervicalMucusLabel(entry!.cervicalMucus!),
                    color: CycleColors.adaptiveForPhase(
                      context,
                      CyclePhase.follicular,
                    ),
                  ),
                if (entry!.sexualActivity != null)
                  _SummaryChip(
                    icon: Icons.favorite_rounded,
                    label: sexualActivityLabel(entry!.sexualActivity!),
                    color: CycleColors.adaptiveForPhase(
                      context,
                      CyclePhase.luteal,
                    ),
                  ),
                if (entry!.selfCareCompleted.isNotEmpty)
                  _SummaryChip(
                    icon: Icons.task_alt_rounded,
                    label: '${entry!.selfCareCompleted.length} misi self-care',
                    color: primary,
                  ),
              ],
            ),
            if (entry!.note.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                entry!.note.trim(),
                style: theme.textTheme.bodySmall?.copyWith(
                  fontStyle: FontStyle.italic,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
                ),
              ),
            ],
          ],
          const SizedBox(height: 14),
          Divider(
            height: 1,
            color: borderColor.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 6),
          Center(
            child: TextButton.icon(
              key: const Key('viewInsightsButton'),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const InsightsScreen(),
                  ),
                );
              },
              icon: Icon(
                Icons.insights_rounded,
                size: 18,
                color: primary,
              ),
              label: Text(
                'Lihat Analisis & Grafik Siklus Lengkap 📈',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 15, color: color),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
      backgroundColor: color.withValues(alpha: 0.1),
      side: BorderSide(color: color.withValues(alpha: 0.25)),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}
