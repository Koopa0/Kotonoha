// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/domain/models/curriculum.dart';

/// SRS mastery state for one grammar point or conjugation bucket.
class MasteryRecord {
  const MasteryRecord({
    required this.skillId,
    required this.level,
    required this.ease,
    required this.intervalDays,
    required this.dueAt,
    required this.correctCount,
    required this.wrongCount,
    required this.lapseCount,
    required this.lastReviewedAt,
  });

  factory MasteryRecord.initial(String skillId, DateTime now) => MasteryRecord(
    skillId: skillId,
    level: 0,
    ease: 2.3,
    intervalDays: 0,
    dueAt: now,
    correctCount: 0,
    wrongCount: 0,
    lapseCount: 0,
    lastReviewedAt: now,
  );

  static MasteryRecord? tryFromJson(Map<String, Object?> json) {
    final skillId = json['skillId'];
    final level = json['level'];
    final ease = json['ease'];
    final intervalDays = json['intervalDays'];
    final dueAtRaw = json['dueAt'];
    final correctCount = json['correctCount'];
    final wrongCount = json['wrongCount'];
    final lapseCount = json['lapseCount'];
    final lastReviewedRaw = json['lastReviewedAt'];
    if (skillId is! String ||
        level is! int ||
        ease is! num ||
        intervalDays is! int ||
        dueAtRaw is! String ||
        correctCount is! int ||
        wrongCount is! int ||
        lapseCount is! int ||
        lastReviewedRaw is! String) {
      return null;
    }
    final dueAt = DateTime.tryParse(dueAtRaw);
    final lastReviewedAt = DateTime.tryParse(lastReviewedRaw);
    if (dueAt == null || lastReviewedAt == null) return null;
    return MasteryRecord(
      skillId: skillId,
      level: level.clamp(0, 5),
      ease: ease.toDouble().clamp(1.3, 3.0),
      intervalDays: intervalDays < 0 ? 0 : intervalDays,
      dueAt: dueAt,
      correctCount: correctCount < 0 ? 0 : correctCount,
      wrongCount: wrongCount < 0 ? 0 : wrongCount,
      lapseCount: lapseCount < 0 ? 0 : lapseCount,
      lastReviewedAt: lastReviewedAt,
    );
  }

  final String skillId;
  final int level;
  final double ease;
  final int intervalDays;
  final DateTime dueAt;
  final int correctCount;
  final int wrongCount;
  final int lapseCount;
  final DateTime lastReviewedAt;

  int get totalAttempts => correctCount + wrongCount;

  double get accuracy =>
      totalAttempts == 0 ? 0.0 : correctCount / totalAttempts;

  bool isDue(DateTime now) => !dueAt.isAfter(now);

  Map<String, Object?> toJson() => {
    'skillId': skillId,
    'level': level,
    'ease': ease,
    'intervalDays': intervalDays,
    'dueAt': dueAt.toIso8601String(),
    'correctCount': correctCount,
    'wrongCount': wrongCount,
    'lapseCount': lapseCount,
    'lastReviewedAt': lastReviewedAt.toIso8601String(),
  };
}

/// One missed drill item kept in the learner's mistake notebook until resolved.
class MistakeEntry {
  const MistakeEntry({
    required this.itemId,
    required this.unitId,
    required this.grammarPointId,
    required this.wrongCount,
    required this.lastWrongAt,
    required this.resolved,
  });

  static MistakeEntry? tryFromJson(Map<String, Object?> json) {
    final itemId = json['itemId'];
    final unitId = json['unitId'];
    final grammarPointId = json['grammarPointId'];
    final wrongCount = json['wrongCount'];
    final lastWrongRaw = json['lastWrongAt'];
    final resolved = json['resolved'];
    if (itemId is! String ||
        unitId is! String ||
        grammarPointId is! String ||
        wrongCount is! int ||
        lastWrongRaw is! String ||
        resolved is! bool) {
      return null;
    }
    final lastWrongAt = DateTime.tryParse(lastWrongRaw);
    if (lastWrongAt == null) return null;
    return MistakeEntry(
      itemId: itemId,
      unitId: unitId,
      grammarPointId: grammarPointId,
      wrongCount: wrongCount < 1 ? 1 : wrongCount,
      lastWrongAt: lastWrongAt,
      resolved: resolved,
    );
  }

  final String itemId;
  final String unitId;
  final String grammarPointId;
  final int wrongCount;
  final DateTime lastWrongAt;
  final bool resolved;

  Map<String, Object?> toJson() => {
    'itemId': itemId,
    'unitId': unitId,
    'grammarPointId': grammarPointId,
    'wrongCount': wrongCount,
    'lastWrongAt': lastWrongAt.toIso8601String(),
    'resolved': resolved,
  };
}

/// Per-calendar-day study activity summary.
class DailyActivity {
  const DailyActivity({
    required this.dateKey,
    required this.answeredCount,
    required this.correctCount,
    this.learnedCardsCount = 0,
  });

  static DailyActivity? tryFromJson(Map<String, Object?> json) {
    final dateKey = json['dateKey'];
    final answeredCount = json['answeredCount'];
    final correctCount = json['correctCount'];
    final learnedCardsCount = json['learnedCardsCount'];
    if (dateKey is! String || answeredCount is! int || correctCount is! int) {
      return null;
    }
    return DailyActivity(
      dateKey: dateKey,
      answeredCount: answeredCount < 0 ? 0 : answeredCount,
      correctCount: correctCount < 0 ? 0 : correctCount,
      learnedCardsCount: learnedCardsCount is int && learnedCardsCount > 0
          ? learnedCardsCount
          : 0,
    );
  }

  final String dateKey;
  final int answeredCount;
  final int correctCount;
  final int learnedCardsCount;

  bool get hasActivity => answeredCount > 0 || learnedCardsCount > 0;

  Map<String, Object?> toJson() => {
    'dateKey': dateKey,
    'answeredCount': answeredCount,
    'correctCount': correctCount,
    if (learnedCardsCount > 0) 'learnedCardsCount': learnedCardsCount,
  };
}

/// Complete single-owner progress snapshot for Kotonoha.
class StudyProgress {
  const StudyProgress({
    required this.unitStatuses,
    required this.mastery,
    required this.mistakes,
    required this.dailyActivity,
    required this.updatedAt,
    this.lastActiveUnitId,
    this.learnCardPositions = const {},
    this.pitfallCounts = const {},
  });

  factory StudyProgress.initial(DateTime now) => StudyProgress(
    // Start with L01 active so a brand-new install is immediately ready to drill.
    unitStatuses: const {'j1-l01': UnitStatus.studying},
    mastery: const {},
    mistakes: const {},
    dailyActivity: const {},
    updatedAt: now,
    lastActiveUnitId: 'j1-l01',
  );

  /// Honest decoder: skips malformed rows rather than throwing or inventing data.
  factory StudyProgress.fromJson(
    Map<String, Object?> json, {
    required DateTime fallbackNow,
  }) {
    final statuses = <String, UnitStatus>{};
    final rawStatuses = json['unitStatuses'];
    if (rawStatuses is Map<String, Object?>) {
      for (final entry in rawStatuses.entries) {
        final rawValue = entry.value;
        if (rawValue is String) {
          statuses[entry.key] = UnitStatus.fromWire(rawValue);
        }
      }
    }
    if (statuses.isEmpty) {
      statuses['j1-l01'] = UnitStatus.studying;
    }

    final mastery = <String, MasteryRecord>{};
    final rawMastery = json['mastery'];
    if (rawMastery is Map<String, Object?>) {
      for (final entry in rawMastery.entries) {
        if (entry.value is Map<String, Object?>) {
          final parsed = MasteryRecord.tryFromJson(
            entry.value! as Map<String, Object?>,
          );
          if (parsed != null) {
            mastery[entry.key] = parsed;
          }
        }
      }
    }

    final mistakes = <String, MistakeEntry>{};
    final rawMistakes = json['mistakes'];
    if (rawMistakes is Map<String, Object?>) {
      for (final entry in rawMistakes.entries) {
        if (entry.value is Map<String, Object?>) {
          final parsed = MistakeEntry.tryFromJson(
            entry.value! as Map<String, Object?>,
          );
          if (parsed != null) {
            mistakes[entry.key] = parsed;
          }
        }
      }
    }

    final dailyActivity = <String, DailyActivity>{};
    final rawActivity = json['dailyActivity'];
    if (rawActivity is Map<String, Object?>) {
      for (final entry in rawActivity.entries) {
        if (entry.value is Map<String, Object?>) {
          final parsed = DailyActivity.tryFromJson(
            entry.value! as Map<String, Object?>,
          );
          if (parsed != null) {
            dailyActivity[entry.key] = parsed;
          }
        }
      }
    }

    final updatedAtRaw = json['updatedAt'];
    final updatedAt = updatedAtRaw is String
        ? (DateTime.tryParse(updatedAtRaw) ?? fallbackNow)
        : fallbackNow;

    final lastActiveRaw = json['lastActiveUnitId'];
    final lastActiveUnitId = lastActiveRaw is String && lastActiveRaw.isNotEmpty
        ? lastActiveRaw
        : null;

    final learnPositions = <String, int>{};
    final rawPositions = json['learnCardPositions'];
    if (rawPositions is Map<String, Object?>) {
      for (final entry in rawPositions.entries) {
        final v = entry.value;
        if (v is int && v >= 0) {
          learnPositions[entry.key] = v;
        }
      }
    }

    final pitfallCounts = <String, int>{};
    final rawPitfalls = json['pitfallCounts'];
    if (rawPitfalls is Map<String, Object?>) {
      for (final entry in rawPitfalls.entries) {
        final v = entry.value;
        if (v is int && v > 0) {
          pitfallCounts[entry.key] = v;
        }
      }
    }

    return StudyProgress(
      unitStatuses: Map<String, UnitStatus>.unmodifiable(statuses),
      mastery: Map<String, MasteryRecord>.unmodifiable(mastery),
      mistakes: Map<String, MistakeEntry>.unmodifiable(mistakes),
      dailyActivity: Map<String, DailyActivity>.unmodifiable(dailyActivity),
      updatedAt: updatedAt,
      lastActiveUnitId: lastActiveUnitId,
      learnCardPositions: Map<String, int>.unmodifiable(learnPositions),
      pitfallCounts: Map<String, int>.unmodifiable(pitfallCounts),
    );
  }

  final Map<String, UnitStatus> unitStatuses;
  final Map<String, MasteryRecord> mastery;
  final Map<String, MistakeEntry> mistakes;
  final Map<String, DailyActivity> dailyActivity;
  final DateTime updatedAt;

  /// Most recently studied/practiced unit so Today resumes right where you left off.
  final String? lastActiveUnitId;

  /// Last viewed card index per unit inside LessonLearnScreen.
  final Map<String, int> learnCardPositions;

  /// Miss counter per `pitfallTag` for diagnostic root-cause insights.
  final Map<String, int> pitfallCounts;

  UnitStatus statusOf(String unitId) =>
      unitStatuses[unitId] ?? UnitStatus.unstudied;

  List<String> get activeUnitIds => unitStatuses.entries
      .where((e) => e.value.isInReviewScope)
      .map((e) => e.key)
      .toList(growable: false);

  List<String> get studyingUnitIds => unitStatuses.entries
      .where((e) => e.value == UnitStatus.studying)
      .map((e) => e.key)
      .toList(growable: false);

  List<MistakeEntry> get unresolvedMistakes {
    final list = mistakes.values
        .where((m) => !m.resolved)
        .toList(growable: false);
    list.sort((a, b) => b.lastWrongAt.compareTo(a.lastWrongAt));
    return list;
  }

  StudyProgress copyWith({
    Map<String, UnitStatus>? unitStatuses,
    Map<String, MasteryRecord>? mastery,
    Map<String, MistakeEntry>? mistakes,
    Map<String, DailyActivity>? dailyActivity,
    DateTime? updatedAt,
    String? lastActiveUnitId,
    Map<String, int>? learnCardPositions,
    Map<String, int>? pitfallCounts,
  }) {
    return StudyProgress(
      unitStatuses: unitStatuses != null
          ? Map<String, UnitStatus>.unmodifiable(unitStatuses)
          : this.unitStatuses,
      mastery: mastery != null
          ? Map<String, MasteryRecord>.unmodifiable(mastery)
          : this.mastery,
      mistakes: mistakes != null
          ? Map<String, MistakeEntry>.unmodifiable(mistakes)
          : this.mistakes,
      dailyActivity: dailyActivity != null
          ? Map<String, DailyActivity>.unmodifiable(dailyActivity)
          : this.dailyActivity,
      updatedAt: updatedAt ?? this.updatedAt,
      lastActiveUnitId: lastActiveUnitId ?? this.lastActiveUnitId,
      learnCardPositions: learnCardPositions != null
          ? Map<String, int>.unmodifiable(learnCardPositions)
          : this.learnCardPositions,
      pitfallCounts: pitfallCounts != null
          ? Map<String, int>.unmodifiable(pitfallCounts)
          : this.pitfallCounts,
    );
  }

  Map<String, Object?> toJson() => {
    'unitStatuses': {for (final e in unitStatuses.entries) e.key: e.value.wire},
    'mastery': {for (final e in mastery.entries) e.key: e.value.toJson()},
    'mistakes': {for (final e in mistakes.entries) e.key: e.value.toJson()},
    'dailyActivity': {
      for (final e in dailyActivity.entries) e.key: e.value.toJson(),
    },
    'updatedAt': updatedAt.toIso8601String(),
    if (lastActiveUnitId != null) 'lastActiveUnitId': lastActiveUnitId,
    if (learnCardPositions.isNotEmpty) 'learnCardPositions': learnCardPositions,
    if (pitfallCounts.isNotEmpty) 'pitfallCounts': pitfallCounts,
  };

  static String dateKeyOf(DateTime time) {
    final y = time.year.toString().padLeft(4, '0');
    final m = time.month.toString().padLeft(2, '0');
    final d = time.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
