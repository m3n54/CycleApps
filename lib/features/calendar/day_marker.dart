import 'package:flutter/material.dart';

import '../../domain/cycle_phase.dart';
import '../../domain/cycle_predictor.dart';
import '../../domain/date_key.dart';
import '../../domain/day_entry.dart';
import '../../theme/cycle_theme.dart';

enum DayMarker { period, spotting, ovulation, predictedPeriod, fertile, logged, none }

/// Prioritas: data tercatat > prediksi.
DayMarker markerFor(DateTime day, Map<String, DayEntry> entriesByDate, CyclePrediction prediction) {
  final entry = entriesByDate[dateKey(day)];
  if (entry != null && entry.isPeriodDay) return DayMarker.period;
  if (entry?.flow == FlowLevel.spotting) return DayMarker.spotting;
  if (prediction.isOvulation(day)) return DayMarker.ovulation;
  if (prediction.isPredictedPeriod(day)) return DayMarker.predictedPeriod;
  if (prediction.isFertile(day)) return DayMarker.fertile;
  if (entry != null && !entry.isEmpty) return DayMarker.logged;
  return DayMarker.none;
}

const periodColor = CycleColors.phaseMenstrual;
const fertileColor = CycleColors.phaseOvulation;

class DayCell extends StatelessWidget {
  const DayCell({
    super.key,
    required this.day,
    required this.marker,
    this.isToday = false,
    this.isSelected = false,
  });

  final DateTime day;
  final DayMarker marker;
  final bool isToday;
  final bool isSelected;

  String _semanticLabel() {
    final parts = <String>['Tanggal ${day.day}'];
    if (isToday) parts.add('Hari ini');
    switch (marker) {
      case DayMarker.period:
        parts.add('Haid');
      case DayMarker.spotting:
        parts.add('Bercak');
      case DayMarker.ovulation:
        parts.add('Ovulasi');
      case DayMarker.predictedPeriod:
        parts.add('Prediksi haid');
      case DayMarker.fertile:
        parts.add('Masa subur');
      case DayMarker.logged:
        parts.add('Ada catatan');
      case DayMarker.none:
        break;
    }
    return parts.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = CycleColors.adaptivePrimary(context);
    final adaptiveFertile = CycleColors.adaptiveAccent(context);
    final adaptivePeriod =
        CycleColors.adaptiveForPhase(context, CyclePhase.menstrual);
    Color? fill;
    Color? border;
    var textColor = theme.colorScheme.onSurface;
    switch (marker) {
      case DayMarker.period:
        fill = periodColor;
        textColor = Colors.white;
      case DayMarker.spotting:
        fill = periodColor.withValues(alpha: 0.22);
        textColor = adaptivePeriod;
      case DayMarker.ovulation:
        fill = fertileColor;
        textColor = Colors.white;
      case DayMarker.predictedPeriod:
        border = isSelected ? primary : adaptivePeriod;
        fill = periodColor.withValues(alpha: isSelected ? 0.18 : 0.08);
      case DayMarker.fertile:
        fill = adaptiveFertile.withValues(alpha: 0.16);
        textColor = adaptiveFertile;
      case DayMarker.logged:
      case DayMarker.none:
        break;
    }
    return Semantics(
      selected: isSelected,
      label: _semanticLabel(),
      excludeSemantics: true,
      child: Container(
        margin: const EdgeInsets.all(4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(14),
          border: border != null
              ? Border.all(color: border, width: isSelected ? 2.4 : 1.8)
              : (isToday || isSelected)
                  ? Border.all(
                      color: primary,
                      width: isSelected ? 2.0 : 1.6,
                    )
                  : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${day.day}',
              style: TextStyle(
                color: textColor,
                fontWeight: isToday ||
                        isSelected ||
                        marker == DayMarker.period ||
                        marker == DayMarker.ovulation
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
            ),
            if (marker == DayMarker.logged)
              Container(
                margin: const EdgeInsets.only(top: 2),
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: primary,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
