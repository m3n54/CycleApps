import 'dart:math';

import 'package:flutter/foundation.dart';

import 'cycle_phase.dart';
import 'date_key.dart';
import 'day_entry.dart';

class Period {
  const Period(this.start, this.end);
  final DateTime start;
  final DateTime end;
  int get length => daysBetween(start, end) + 1;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Period &&
          runtimeType == other.runtimeType &&
          start == other.start &&
          end == other.end;

  @override
  int get hashCode => Object.hash(start, end);
}

class CyclePrediction {
  const CyclePrediction({
    required this.periods,
    required this.avgCycleLength,
    required this.avgPeriodLength,
    this.nextPeriodStart,
    this.ovulationDay,
    this.fertileStart,
    this.fertileEnd,
  });

  final List<Period> periods;
  final int avgCycleLength;
  final int avgPeriodLength;
  final DateTime? nextPeriodStart;
  final DateTime? ovulationDay;
  final DateTime? fertileStart;
  final DateTime? fertileEnd;

  bool _within(DateTime d, DateTime? from, DateTime? to) {
    if (from == null || to == null) return false;
    return daysBetween(from, d) >= 0 && daysBetween(d, to) >= 0;
  }

  bool isPredictedPeriod(DateTime d) {
    final next = nextPeriodStart;
    if (next == null) return false;
    return _within(d, next, addDays(next, avgPeriodLength - 1));
  }

  bool isFertile(DateTime d) => _within(d, fertileStart, fertileEnd);

  bool isOvulation(DateTime d) =>
      ovulationDay != null && daysBetween(ovulationDay!, d) == 0;

  /// Positif = hari menuju haid berikutnya; negatif = terlambat; null = belum ada data.
  int? daysUntilNext(DateTime today) =>
      nextPeriodStart == null ? null : daysBetween(today, nextPeriodStart!);

  int? cycleDayNumber(DateTime today) {
    if (periods.isEmpty) return null;
    final diff = daysBetween(periods.last.start, today);
    return diff >= 0 ? diff + 1 : null;
  }

  /// Mengembalikan `null` jika belum ada catatan haid sama sekali.
  CyclePhase? currentPhaseOrNull(DateTime today) {
    if (periods.isEmpty) return null;
    return currentPhase(today);
  }

  CyclePhase currentPhase(DateTime today) {
    if (periods.isNotEmpty &&
        _within(today, periods.last.start, periods.last.end)) {
      return CyclePhase.menstrual;
    }
    if (isFertile(today) || isOvulation(today)) {
      return CyclePhase.ovulation;
    }
    if (periods.isNotEmpty && fertileStart != null) {
      if (daysBetween(periods.last.end, today) > 0 &&
          daysBetween(today, fertileStart!) > 0) {
        return CyclePhase.follicular;
      }
    }
    return CyclePhase.luteal;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CyclePrediction &&
          runtimeType == other.runtimeType &&
          listEquals(periods, other.periods) &&
          avgCycleLength == other.avgCycleLength &&
          avgPeriodLength == other.avgPeriodLength &&
          nextPeriodStart == other.nextPeriodStart &&
          ovulationDay == other.ovulationDay &&
          fertileStart == other.fertileStart &&
          fertileEnd == other.fertileEnd;

  @override
  int get hashCode => Object.hash(
        Object.hashAll(periods),
        avgCycleLength,
        avgPeriodLength,
        nextPeriodStart,
        ovulationDay,
        fertileStart,
        fertileEnd,
      );
}

class CyclePredictor {
  static const minCycle = 15;
  static const maxCycle = 60;
  static const maxPeriodLength = 15;
  static const maxCyclesUsed = 6;
  static const lutealDays = 14;

  static List<Period> detectPeriods(
    Iterable<DayEntry> entries, {
    DateTime? upTo,
  }) {
    final cutoff = upTo == null ? null : dateOnly(upTo);
    final days = <DateTime>[];
    for (final e in entries) {
      if (!e.isPeriodDay) continue;
      final parsed = tryParseDateKey(e.date);
      if (parsed == null) continue;
      if (cutoff != null && daysBetween(cutoff, parsed) > 0) continue;
      days.add(parsed);
    }
    days.sort();

    final periods = <Period>[];
    for (final day in days) {
      if (periods.isNotEmpty && daysBetween(periods.last.end, day) <= 2) {
        final last = periods.removeLast();
        periods.add(Period(last.start, day));
      } else {
        periods.add(Period(day, day));
      }
    }
    return periods;
  }

  static CyclePrediction predict({
    required Iterable<DayEntry> entries,
    required DateTime today,
    int defaultCycleLength = 28,
    int defaultPeriodLength = 5,
  }) {
    final periods = detectPeriods(entries, upTo: today);
    if (periods.isEmpty) {
      return CyclePrediction(
        periods: const [],
        avgCycleLength: defaultCycleLength,
        avgPeriodLength: defaultPeriodLength,
      );
    }

    final cycleLengths = <int>[
      for (var i = 1; i < periods.length; i++)
        daysBetween(periods[i - 1].start, periods[i].start),
    ].where((l) => l >= minCycle && l <= maxCycle).toList();

    final avgCycle =
        cycleLengths.isEmpty ? defaultCycleLength : _avgLast(cycleLengths);

    // Kecualikan periode yang masih mungkin berlanjut (jeda <= 2 hari dari
    // today, sesuai toleransi penggabungan detectPeriods) serta outlier > 15 hari.
    final completedPeriods = periods
        .where(
          (p) =>
              daysBetween(p.end, today) > 2 &&
              p.length >= 1 &&
              p.length <= maxPeriodLength,
        )
        .map((p) => p.length)
        .toList();
    final avgPeriod = completedPeriods.isEmpty
        ? defaultPeriodLength
        : _avgLast(completedPeriods);

    final next = addDays(periods.last.start, avgCycle);
    // Pada siklus sangat pendek (< 21 hari), jaga fase luteal proporsional
    // agar masa subur/ovulasi tidak mundur mendahului awal haid terakhir.
    final effectiveLuteal =
        avgCycle < 21 ? min(lutealDays, avgCycle ~/ 2) : lutealDays;
    final ovulation = addDays(next, -effectiveLuteal);
    final rawFertileStart = addDays(ovulation, -5);
    final fertileStart =
        daysBetween(periods.last.start, rawFertileStart) < 0
            ? periods.last.start
            : rawFertileStart;
    final fertileEnd = addDays(ovulation, 1);

    return CyclePrediction(
      periods: periods,
      avgCycleLength: avgCycle,
      avgPeriodLength: avgPeriod,
      nextPeriodStart: next,
      ovulationDay: ovulation,
      fertileStart: fertileStart,
      fertileEnd: fertileEnd,
    );
  }

  static int _avgLast(List<int> values) {
    final recent = values.length > maxCyclesUsed
        ? values.sublist(values.length - maxCyclesUsed)
        : values;
    return (recent.reduce((a, b) => a + b) / recent.length).round();
  }
}
