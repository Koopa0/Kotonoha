// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/domain/models/drill_item.dart';

/// Category of an active practice session.
enum SessionKind {
  dailyMix,
  unitPractice,
  conjugationSprint,
  mistakeReview;

  String get labelZh => switch (this) {
    SessionKind.dailyMix => '今日練習',
    SessionKind.unitPractice => '單課實戰',
    SessionKind.conjugationSprint => '活用衝刺',
    SessionKind.mistakeReview => '錯題複習',
  };
}

/// Composed practice session ready for [DrillScreen] or [SprintScreen].
class DrillSessionPlan {
  const DrillSessionPlan({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.items,
    this.allowRequeue = true,
  });

  final SessionKind kind;
  final String title;
  final String subtitle;
  final List<DrillItem> items;

  /// When false (e.g. 3-question micro sessions), misses stay in the notebook
  /// without extending the promised question count.
  final bool allowRequeue;
}

/// Outcome of answering one drill item on its first attempt in a session.
class DrillOutcome {
  const DrillOutcome({
    required this.itemId,
    required this.unitId,
    required this.grammarPointId,
    required this.correct,
    required this.hesitated,
    required this.usedHint,
    required this.durationMs,
    this.conjugationBucket,
    this.pitfallTag,
    this.countsForMastery = true,
    this.trackUnitProgress = true,
  });

  final String itemId;
  final String unitId;
  final String grammarPointId;
  final bool correct;
  final bool hesitated;
  final bool usedHint;
  final int durationMs;
  final String? conjugationBucket;
  final String? pitfallTag;

  /// False when a listening item could not play audio (never penalizes or inflates SRS).
  final bool countsForMastery;

  /// False for free conjugation sprints so out-of-scope verbs do not auto-promote units.
  final bool trackUnitProgress;
}

/// Aggregated result displayed when a session finishes.
class SessionSummary {
  const SessionSummary({
    required this.kind,
    required this.title,
    required this.outcomes,
    required this.requeuedCount,
    this.unscoredCount = 0,
  });

  final SessionKind kind;
  final String title;

  /// Scored first-try outcomes (unscored audio-unavailable items are excluded).
  final List<DrillOutcome> outcomes;
  final int requeuedCount;

  /// Number of completed items skipped from scoring (e.g. audio unavailable).
  final int unscoredCount;

  int get totalCount => outcomes.length;

  int get firstTryCorrectCount => outcomes.where((o) => o.correct).length;

  double get accuracy =>
      totalCount == 0 ? 0.0 : firstTryCorrectCount / totalCount;

  List<String> get missedItemIds => outcomes
      .where((o) => !o.correct)
      .map((o) => o.itemId)
      .toList(growable: false);
}
