// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:flutter/foundation.dart';
import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/domain/models/drill_item.dart';
import 'package:kotonoha/domain/models/drill_session.dart';
import 'package:kotonoha/domain/models/study_progress.dart';
import 'package:kotonoha/domain/use_cases/daily_session_composer.dart';
import 'package:kotonoha/domain/use_cases/weakness_analyzer.dart';

/// Immutable presentation snapshot for the calm, study-first Today tab.
class TodayState {
  const TodayState({
    required this.greetingJp,
    required this.greetingZh,
    required this.focusUnit,
    required this.focusSavedCardIndex,
    required this.studyingUnits,
    required this.carouselUnits,
    required this.activeUnitCount,
    required this.totalUnitCount,
    required this.unresolvedMistakeCount,
    required this.answeredToday,
    required this.dailyGoal,
    required this.quietMode,
    required this.weeklyActivity,
    required this.topPitfall,
    required this.hasSaveError,
  });

  final String greetingJp;
  final String greetingZh;
  final LessonUnit? focusUnit;

  /// Saved 0-based page index inside [focusUnit]'s Learn Cards (`0` if fresh).
  final int focusSavedCardIndex;
  final List<LessonUnit> studyingUnits;
  final List<LessonUnit> carouselUnits;
  final int activeUnitCount;
  final int totalUnitCount;
  final int unresolvedMistakeCount;
  final int answeredToday;
  final int dailyGoal;
  final bool quietMode;

  /// 7 booleans ordered oldest -> today (lights up on drills OR learn cards).
  final List<bool> weeklyActivity;

  /// Most frequent recurring Taiwan-learner pitfall, if any.
  final PitfallStat? topPitfall;
  final bool hasSaveError;
}

/// ViewModel for the Today home tab.
class TodayViewModel extends ChangeNotifier {
  TodayViewModel({
    required CurriculumRepository curriculum,
    required StudyProgressRepository progress,
    SettingsRepository? settings,
    DateTime Function()? clock,
  }) : _curriculumRepo = curriculum,
       _progressRepo = progress,
       _settingsRepo = settings,
       _clock = clock ?? DateTime.now {
    _progressRepo.addListener(_onChanged);
    _settingsRepo?.addListener(_onChanged);
  }

  static const int lightReviewCount = 6;

  final CurriculumRepository _curriculumRepo;
  final StudyProgressRepository _progressRepo;
  final SettingsRepository? _settingsRepo;
  final DateTime Function() _clock;
  bool _disposed = false;

  AppSettings get _settings => _settingsRepo?.settings ?? const AppSettings();

  TodayState get state {
    final now = _clock();
    final p = _progressRepo.progress;
    final s = _settings;
    final diag = WeaknessAnalyzer.analyze(
      books: _curriculumRepo.books,
      units: _curriculumRepo.units,
      progress: p,
      now: now,
    );
    final studying = _curriculumRepo.units
        .where((u) => p.statusOf(u.id) == UnitStatus.studying)
        .toList(growable: false);

    // Prefer the most recently interacted studying unit so returning learners
    // resume right where they left off instead of snapping back to L01.
    LessonUnit? focus;
    final lastId = p.lastActiveUnitId;
    if (lastId != null) {
      for (final u in studying) {
        if (u.id == lastId) {
          focus = u;
          break;
        }
      }
    }
    focus ??= studying.isNotEmpty
        ? studying.first
        : (_curriculumRepo.units.isNotEmpty
              ? _curriculumRepo.units.first
              : null);

    final savedCardIndex = focus == null
        ? 0
        : (p.learnCardPositions[focus.id] ?? 0);

    // Carousel shows other studying units first, then upcoming units after focus.
    final carousel = <LessonUnit>[];
    final seen = <String>{if (focus != null) focus.id};
    for (final u in studying) {
      if (seen.add(u.id)) carousel.add(u);
    }
    if (focus != null) {
      for (final u in _curriculumRepo.units) {
        if (u.order > focus.order && seen.add(u.id)) {
          carousel.add(u);
          if (carousel.length >= 6) break;
        }
      }
    }

    final (greetingJp, greetingZh) = _greetingForHour(now.hour);
    final todayDate = DateTime(now.year, now.month, now.day);
    final weekly = List<bool>.generate(7, (offset) {
      final day = todayDate.subtract(Duration(days: 6 - offset));
      final key = StudyProgress.dateKeyOf(day);
      return p.dailyActivity[key]?.hasActivity ?? false;
    }, growable: false);

    return TodayState(
      greetingJp: greetingJp,
      greetingZh: greetingZh,
      focusUnit: focus,
      focusSavedCardIndex: savedCardIndex,
      studyingUnits: studying,
      carouselUnits: List<LessonUnit>.unmodifiable(carousel),
      activeUnitCount: p.activeUnitIds.length,
      totalUnitCount: _curriculumRepo.units.length,
      unresolvedMistakeCount: diag.unresolvedMistakeCount,
      answeredToday: diag.totalAnsweredToday,
      dailyGoal: s.dailyGoal,
      quietMode: s.quietMode,
      weeklyActivity: weekly,
      topPitfall: diag.pitfallStats.isEmpty ? null : diag.pitfallStats.first,
      hasSaveError: _progressRepo.hasPendingSaveError,
    );
  }

  /// Bite-sized 3-question micro-practice with a guaranteed finish (no requeue).
  DrillSessionPlan composeMicroPractice(LessonUnit unit) {
    final plan = DailySessionComposer.composeUnitWarmup(
      unit: unit,
      progress: _progressRepo.progress,
      now: _clock(),
      count: 3,
      excludeListening: _settings.quietMode,
      allowRequeue: false,
    );
    return DrillSessionPlan(
      kind: plan.kind,
      title: '${unit.code} 3 題微練習',
      subtitle: '約 1 分鐘 · 做完即收工',
      items: plan.items,
      allowRequeue: false,
    );
  }

  /// Varied 5-question warm-up for a specific lesson unit (rotates unseen/weak).
  DrillSessionPlan composeUnitWarmup(LessonUnit unit) {
    return DailySessionComposer.composeUnitWarmup(
      unit: unit,
      progress: _progressRepo.progress,
      now: _clock(),
      excludeListening: _settings.quietMode,
    );
  }

  /// Bite-sized 6-question review across studied units.
  DrillSessionPlan composeLightReview() {
    return DailySessionComposer.compose(
      allUnits: _curriculumRepo.units,
      lexicon: _curriculumRepo.lexicon,
      progress: _progressRepo.progress,
      now: _clock(),
      targetCount: lightReviewCount,
      excludeListening: _settings.quietMode,
    );
  }

  /// Targeted 3-question drill focusing on a recurring Taiwan-learner pitfall.
  DrillSessionPlan composePitfallSession(PitfallStat pitfall) {
    final quiet = _settings.quietMode;
    final matching = <DrillItem>[];
    for (final unit in _curriculumRepo.units) {
      for (final drill in unit.drills) {
        if (drill.pitfallTag != pitfall.tag) continue;
        if (quiet && drill is ListenDrill) continue;
        matching.add(drill);
      }
    }
    // If the pitfall only has 1-2 tagged drills, supplement from the same grammar point.
    if (matching.length < 3 && matching.isNotEmpty) {
      final gpIds = matching.map((d) => d.grammarPointId).toSet();
      final seenIds = matching.map((d) => d.id).toSet();
      for (final unit in _curriculumRepo.units) {
        for (final drill in unit.drills) {
          if (seenIds.contains(drill.id)) continue;
          if (!gpIds.contains(drill.grammarPointId)) continue;
          if (quiet && drill is ListenDrill) continue;
          matching.add(drill);
          seenIds.add(drill.id);
          if (matching.length >= 3) break;
        }
        if (matching.length >= 3) break;
      }
    }
    final picked = matching.take(3).toList(growable: false);
    return DrillSessionPlan(
      kind: SessionKind.unitPractice,
      title: pitfall.labelZh,
      subtitle: '${picked.length} 題常錯專練',
      items: picked,
    );
  }

  DrillSessionPlan composeMistakeReview() {
    final quiet = _settings.quietMode;
    final items = <DrillItem>[];
    for (final mistake in _progressRepo.progress.unresolvedMistakes.take(10)) {
      final drill = _curriculumRepo.drillById(mistake.itemId);
      if (drill != null && (!quiet || drill is! ListenDrill)) {
        items.add(drill);
      }
    }
    return DrillSessionPlan(
      kind: SessionKind.mistakeReview,
      title: '上次猶豫的句子',
      subtitle: '${items.length} 題溫習',
      items: List<DrillItem>.unmodifiable(items),
    );
  }

  Future<bool> retrySave() => _progressRepo.retrySave();

  static (String, String) _greetingForHour(int hour) {
    if (hour >= 5 && hour < 11) {
      return ('おはよう', '早安，從輕鬆預習或小練開始');
    }
    if (hour >= 11 && hour < 18) {
      return ('こんにちは', '午安，抽幾分鐘看一課或複習');
    }
    return ('こんばんは', '晚安，睡前慢慢聽幾句日文');
  }

  void _onChanged() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _progressRepo.removeListener(_onChanged);
    _settingsRepo?.removeListener(_onChanged);
    super.dispose();
  }
}
