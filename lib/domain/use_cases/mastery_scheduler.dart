// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/domain/models/drill_session.dart';
import 'package:kotonoha/domain/models/study_progress.dart';

/// Lightweight spaced-repetition scheduler for grammar points and conjugation
/// rule buckets (deliberately NOT vocabulary SRS — that lives in AnkiDroid).
abstract final class MasteryScheduler {
  static const List<int> _levelIntervals = [0, 1, 3, 7, 14, 30];

  /// Applies one [DrillOutcome] to [progress] and returns the updated state.
  static StudyProgress applyOutcome({
    required StudyProgress progress,
    required DrillOutcome outcome,
    required DateTime now,
  }) {
    final nextMastery = Map<String, MasteryRecord>.of(progress.mastery);
    nextMastery[outcome.grammarPointId] = _updateRecord(
      current:
          nextMastery[outcome.grammarPointId] ??
          MasteryRecord.initial(outcome.grammarPointId, now),
      outcome: outcome,
      now: now,
    );

    if (outcome.conjugationBucket != null) {
      final bucketKey = 'conj:${outcome.conjugationBucket!}';
      nextMastery[bucketKey] = _updateRecord(
        current:
            nextMastery[bucketKey] ?? MasteryRecord.initial(bucketKey, now),
        outcome: outcome,
        now: now,
      );
    }

    final nextMistakes = Map<String, MistakeEntry>.of(progress.mistakes);
    if (!outcome.correct) {
      final existing = nextMistakes[outcome.itemId];
      nextMistakes[outcome.itemId] = MistakeEntry(
        itemId: outcome.itemId,
        unitId: outcome.unitId,
        grammarPointId: outcome.grammarPointId,
        wrongCount: (existing?.wrongCount ?? 0) + 1,
        lastWrongAt: now,
        resolved: false,
      );
    } else if (nextMistakes.containsKey(outcome.itemId)) {
      final existing = nextMistakes[outcome.itemId]!;
      nextMistakes[outcome.itemId] = MistakeEntry(
        itemId: existing.itemId,
        unitId: existing.unitId,
        grammarPointId: existing.grammarPointId,
        wrongCount: existing.wrongCount,
        lastWrongAt: existing.lastWrongAt,
        resolved: true,
      );
    }

    final dateKey = StudyProgress.dateKeyOf(now);
    final nextActivity = Map<String, DailyActivity>.of(progress.dailyActivity);
    final today = nextActivity[dateKey];
    nextActivity[dateKey] = DailyActivity(
      dateKey: dateKey,
      answeredCount: (today?.answeredCount ?? 0) + 1,
      correctCount: (today?.correctCount ?? 0) + (outcome.correct ? 1 : 0),
    );

    // Automatically bring an unstudied unit into `studying` once practiced.
    final nextStatuses = Map<String, UnitStatus>.of(progress.unitStatuses);
    if ((nextStatuses[outcome.unitId] ?? UnitStatus.unstudied) ==
        UnitStatus.unstudied) {
      nextStatuses[outcome.unitId] = UnitStatus.studying;
    }

    return progress.copyWith(
      unitStatuses: nextStatuses,
      mastery: nextMastery,
      mistakes: nextMistakes,
      dailyActivity: nextActivity,
      updatedAt: now,
    );
  }

  static MasteryRecord _updateRecord({
    required MasteryRecord current,
    required DrillOutcome outcome,
    required DateTime now,
  }) {
    if (!outcome.correct) {
      final nextLevel = (current.level - 1).clamp(0, 5);
      final nextEase = (current.ease - 0.2).clamp(1.3, 3.0);
      return MasteryRecord(
        skillId: current.skillId,
        level: nextLevel,
        ease: nextEase,
        intervalDays: 1,
        dueAt: now.add(const Duration(days: 1)),
        correctCount: current.correctCount,
        wrongCount: current.wrongCount + 1,
        lapseCount: current.lapseCount + 1,
        lastReviewedAt: now,
      );
    }

    // Correct, but hesitated or peeked at furigana hint -> shorter interval.
    if (outcome.hesitated || outcome.usedHint) {
      final nextLevel = current.level == 0 ? 1 : current.level;
      final nextInterval = current.intervalDays <= 1 ? 1 : 2;
      return MasteryRecord(
        skillId: current.skillId,
        level: nextLevel,
        ease: (current.ease - 0.05).clamp(1.3, 3.0),
        intervalDays: nextInterval,
        dueAt: now.add(Duration(days: nextInterval)),
        correctCount: current.correctCount + 1,
        wrongCount: current.wrongCount,
        lapseCount: current.lapseCount,
        lastReviewedAt: now,
      );
    }

    // Clean, confident recall.
    final nextLevel = (current.level + 1).clamp(1, 5);
    final nextEase = (current.ease + 0.08).clamp(1.3, 3.0);
    final baseDays = _levelIntervals[nextLevel];
    final scaledDays = nextLevel >= 3
        ? (baseDays * (nextEase / 2.3)).round().clamp(baseDays, 45)
        : baseDays;
    return MasteryRecord(
      skillId: current.skillId,
      level: nextLevel,
      ease: nextEase,
      intervalDays: scaledDays,
      dueAt: now.add(Duration(days: scaledDays)),
      correctCount: current.correctCount + 1,
      wrongCount: current.wrongCount,
      lapseCount: current.lapseCount,
      lastReviewedAt: now,
    );
  }
}
