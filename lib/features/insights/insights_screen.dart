import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/providers.dart';
import '../common/widgets/responsive_bounds.dart';
import 'widgets/cycle_stats_card.dart';
import 'widgets/phase_guide_sheet.dart';
import 'widgets/symptoms_frequency_card.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final prediction = ref.watch(predictionProvider);
    final entriesAsync = ref.watch(dayEntriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analisis & Insight'),
      ),
      body: SafeArea(
        top: false,
        child: ResponsiveBounds(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                children: [
                  if (entriesAsync.hasError) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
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
                              'Gagal memuat data analisis siklus.',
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
                  CycleStatsCard(prediction: prediction),
                  const SizedBox(height: 16),
                  const SymptomsFrequencyCard(),
                  const SizedBox(height: 20),
                  const PhaseGuideSheet(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
