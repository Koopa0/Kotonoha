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
    Map<String, String> pitfallAliases = const {},
  }) {
    // Never penalize or inflate SRS when a listening drill could not play audio.
    if (!outcome.countsForMastery) {
      return progress;
    }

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
      if (bucketKey != outcome.grammarPointId) {
        nextMastery[bucketKey] = _updateRecord(
          current:
              nextMastery[bucketKey] ?? MasteryRecord.initial(bucketKey, now),
          outcome: outcome,
          now: now,
        );
      }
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

    // Track root-cause pitfall tags so Diagnostics can surface recurring traps.
    // Fold any legacy persisted aliases onto the canonical key so upgraded
    // learners can actually clear old mistakes via canonical drills.
    final nextPitfalls = Map<String, int>.of(progress.pitfallCounts);
    final rawTag = outcome.pitfallTag;
    if (rawTag != null && rawTag.isNotEmpty) {
      final tag = pitfallAliases[rawTag] ?? rawTag;
      if (pitfallAliases.isNotEmpty) {
        final legacyKeys = nextPitfalls.keys
            .where((k) => k != tag && pitfallAliases[k] == tag)
            .toList(growable: false);
        for (final legacy in legacyKeys) {
          final carried = nextPitfalls.remove(legacy) ?? 0;
          if (carried > 0) {
            nextPitfalls[tag] = (nextPitfalls[tag] ?? 0) + carried;
          }
        }
      }
      if (!outcome.correct) {
        nextPitfalls[tag] = (nextPitfalls[tag] ?? 0) + 1;
      } else if (nextPitfalls.containsKey(tag)) {
        final remaining = nextPitfalls[tag]! - 1;
        if (remaining <= 0) {
          nextPitfalls.remove(tag);
        } else {
          nextPitfalls[tag] = remaining;
        }
      }
    }

    final dateKey = StudyProgress.dateKeyOf(now);
    final nextActivity = Map<String, DailyActivity>.of(progress.dailyActivity);
    final today = nextActivity[dateKey];
    nextActivity[dateKey] = DailyActivity(
      dateKey: dateKey,
      answeredCount: (today?.answeredCount ?? 0) + 1,
      correctCount: (today?.correctCount ?? 0) + (outcome.correct ? 1 : 0),
      learnedCardsCount: today?.learnedCardsCount ?? 0,
    );

    // Only grammar/unit sessions promote unstudied units into studying scope.
    // Free conjugation sprints must NOT pollute the learner's active unit list.
    final nextStatuses = Map<String, UnitStatus>.of(progress.unitStatuses);
    var nextActiveUnit = progress.lastActiveUnitId;
    if (outcome.trackUnitProgress) {
      if ((nextStatuses[outcome.unitId] ?? UnitStatus.unstudied) ==
          UnitStatus.unstudied) {
        nextStatuses[outcome.unitId] = UnitStatus.studying;
      }
      nextActiveUnit = outcome.unitId;
    }

    return progress.copyWith(
      unitStatuses: nextStatuses,
      mastery: nextMastery,
      mistakes: nextMistakes,
      dailyActivity: nextActivity,
      pitfallCounts: nextPitfalls,
      lastActiveUnitId: nextActiveUnit,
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

    // Correct, but hesitated or peeked at furigana hint -> shorten interval
    // proportionally without collapsing mastered level 4-5 skills to 2 days.
    if (outcome.hesitated || outcome.usedHint) {
      final nextLevel = current.level == 0 ? 1 : current.level;
      final nextInterval = current.intervalDays <= 1
          ? 1
          : (current.intervalDays * 0.5).round().clamp(2, 21);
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
    // Prevent same-day cramming from promoting past level 2 or double-bumping
    // ease, while preserving any already-earned cross-day mastery level (>= 2).
    final sameCalendarDay =
        current.totalAttempts > 0 &&
        StudyProgress.dateKeyOf(current.lastReviewedAt) ==
            StudyProgress.dateKeyOf(now);
    final rawNext = (current.level + 1).clamp(1, 5);
    final preserveEarnedSameDay = sameCalendarDay && current.level >= 2;
    final nextLevel = preserveEarnedSameDay
        ? current.level
        : (sameCalendarDay && rawNext > 2 ? 2 : rawNext);
    final nextEase = sameCalendarDay
        ? current.ease
        : (current.ease + 0.08).clamp(1.3, 3.0);
    final baseDays = _levelIntervals[nextLevel];
    final scaledDays = preserveEarnedSameDay
        ? current.intervalDays
        : (nextLevel >= 3
              ? (baseDays * (nextEase / 2.3)).round().clamp(baseDays, 45)
              : baseDays);
    final nextDueAt = preserveEarnedSameDay
        ? current.dueAt
        : now.add(Duration(days: scaledDays));
    return MasteryRecord(
      skillId: current.skillId,
      level: nextLevel,
      ease: nextEase,
      intervalDays: scaledDays,
      dueAt: nextDueAt,
      correctCount: current.correctCount + 1,
      wrongCount: current.wrongCount,
      lapseCount: current.lapseCount,
      lastReviewedAt: now,
    );
  }
}
