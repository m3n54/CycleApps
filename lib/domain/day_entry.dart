import 'package:flutter/foundation.dart';

enum FlowLevel { spotting, light, medium, heavy }

enum Energy { low, medium, high }

enum Symptom { cramps, headache, breastTenderness, acne, backache, bloating, nausea }

enum Mood { happy, calm, sad, anxious, irritable, sensitive }

enum CervicalMucus { dry, sticky, creamy, eggWhite }

enum SexualActivity { none, protected, unprotected, highDrive }

class DayEntry {
  const DayEntry({
    required this.date,
    this.flow,
    this.symptoms = const {},
    this.moods = const {},
    this.energy,
    this.cervicalMucus,
    this.sexualActivity,
    this.selfCareCompleted = const {},
    this.note = '',
    this.updatedBy,
  });

  final String date;
  final FlowLevel? flow;
  final Set<Symptom> symptoms;
  final Set<Mood> moods;
  final Energy? energy;
  final CervicalMucus? cervicalMucus;
  final SexualActivity? sexualActivity;
  final Set<String> selfCareCompleted;
  final String note;
  final String? updatedBy;

  bool get isPeriodDay =>
      flow == FlowLevel.light || flow == FlowLevel.medium || flow == FlowLevel.heavy;

  bool get hasLogDetails =>
      flow != null ||
      symptoms.isNotEmpty ||
      moods.isNotEmpty ||
      energy != null ||
      cervicalMucus != null ||
      sexualActivity != null ||
      note.trim().isNotEmpty;

  bool get isEmpty => !hasLogDetails && selfCareCompleted.isEmpty;

  DayEntry copyWith({
    String? date,
    FlowLevel? flow,
    Set<Symptom>? symptoms,
    Set<Mood>? moods,
    Energy? energy,
    CervicalMucus? cervicalMucus,
    SexualActivity? sexualActivity,
    Set<String>? selfCareCompleted,
    String? note,
    String? updatedBy,
  }) =>
      DayEntry(
        date: date ?? this.date,
        flow: flow ?? this.flow,
        symptoms: symptoms ?? this.symptoms,
        moods: moods ?? this.moods,
        energy: energy ?? this.energy,
        cervicalMucus: cervicalMucus ?? this.cervicalMucus,
        sexualActivity: sexualActivity ?? this.sexualActivity,
        selfCareCompleted: selfCareCompleted ?? this.selfCareCompleted,
        note: note ?? this.note,
        updatedBy: updatedBy ?? this.updatedBy,
      );

  /// Tidak memuat updatedBy/updatedAt; keduanya diisi repository.
  Map<String, dynamic> toMap() => {
        'date': date,
        'flow': flow?.name,
        'symptoms': (symptoms.map((s) => s.name).toList()..sort()),
        'moods': (moods.map((m) => m.name).toList()..sort()),
        'energy': energy?.name,
        'cervicalMucus': cervicalMucus?.name,
        'sexualActivity': sexualActivity?.name,
        'selfCareCompleted': (selfCareCompleted.toList()..sort()),
        'note': note,
      };

  factory DayEntry.fromMap(
    Map<String, dynamic> map, {
    String fallbackDate = '',
  }) {
    final rawDate = map['date'];
    final date =
        (rawDate is String && rawDate.isNotEmpty) ? rawDate : fallbackDate;
    final rawNote = map['note'];
    final rawUpdatedBy = map['updatedBy'];
    return DayEntry(
      date: date,
      flow: enumOrNull(FlowLevel.values, map['flow']),
      symptoms: _enumSet(Symptom.values, map['symptoms']),
      moods: _enumSet(Mood.values, map['moods']),
      energy: enumOrNull(Energy.values, map['energy']),
      cervicalMucus: enumOrNull(CervicalMucus.values, map['cervicalMucus']),
      sexualActivity: enumOrNull(SexualActivity.values, map['sexualActivity']),
      selfCareCompleted: _stringSet(map['selfCareCompleted']),
      note: rawNote is String ? rawNote : '',
      updatedBy: rawUpdatedBy is String ? rawUpdatedBy : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DayEntry &&
          runtimeType == other.runtimeType &&
          date == other.date &&
          flow == other.flow &&
          setEquals(symptoms, other.symptoms) &&
          setEquals(moods, other.moods) &&
          energy == other.energy &&
          cervicalMucus == other.cervicalMucus &&
          sexualActivity == other.sexualActivity &&
          setEquals(selfCareCompleted, other.selfCareCompleted) &&
          note == other.note &&
          updatedBy == other.updatedBy;

  @override
  int get hashCode => Object.hash(
        date,
        flow,
        Object.hashAllUnordered(symptoms),
        Object.hashAllUnordered(moods),
        energy,
        cervicalMucus,
        sexualActivity,
        Object.hashAllUnordered(selfCareCompleted),
        note,
        updatedBy,
      );
}

T? enumOrNull<T extends Enum>(List<T> values, Object? name) {
  if (name is! String) return null;
  for (final v in values) {
    if (v.name == name) return v;
  }
  return null;
}

Set<T> _enumSet<T extends Enum>(List<T> values, Object? raw) {
  if (raw is! List) return <T>{};
  return raw.map((n) => enumOrNull(values, n)).whereType<T>().toSet();
}

Set<String> _stringSet(Object? raw) {
  if (raw is! List) return <String>{};
  return raw.whereType<String>().toSet();
}
