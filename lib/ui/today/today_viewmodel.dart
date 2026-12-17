// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:flutter/foundation.dart';
import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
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
    required this.studyingUnits,
    required this.carouselUnits,
    required this.activeUnitCount,
    required this.totalUnitCount,
    required this.unresolvedMistakeCount,
    required this.answeredToday,
    required this.weeklyActivity,
    required this.hasSaveError,
  });

  final String greetingJp;
  final String greetingZh;
  final LessonUnit? focusUnit;
  final List<LessonUnit> studyingUnits;
  final List<LessonUnit> carouselUnits;
  final int activeUnitCount;
  final int totalUnitCount;
  final int unresolvedMistakeCount;
  final int answeredToday;

  /// 7 booleans ordered oldest -> today.
  final List<bool> weeklyActivity;
  final bool hasSaveError;
}

/// ViewModel for the Today home tab.
class TodayViewModel extends ChangeNotifier {
  TodayViewModel({
    required CurriculumRepository curriculum,
    required StudyProgressRepository progress,
    DateTime Function()? clock,
  }) : _curriculumRepo = curriculum,
       _progressRepo = progress,
       _clock = clock ?? DateTime.now {
    _progressRepo.addListener(_onChanged);
  }

  static const int lightReviewCount = 6;

  final CurriculumRepository _curriculumRepo;
  final StudyProgressRepository _progressRepo;
  final DateTime Function() _clock;
  bool _disposed = false;

  TodayState get state {
    final now = _clock();
    final p = _progressRepo.progress;
    final diag = WeaknessAnalyzer.analyze(
      books: _curriculumRepo.books,
      units: _curriculumRepo.units,
      progress: p,
      now: now,
    );
    final studying = _curriculumRepo.units
        .where((u) => p.statusOf(u.id) == UnitStatus.studying)
        .toList(growable: false);
    final focus = studying.isNotEmpty
        ? studying.first
        : (_curriculumRepo.units.isNotEmpty
              ? _curriculumRepo.units.first
              : null);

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
      return (p.dailyActivity[key]?.answeredCount ?? 0) > 0;
    }, growable: false);

    return TodayState(
      greetingJp: greetingJp,
      greetingZh: greetingZh,
      focusUnit: focus,
      studyingUnits: studying,
      carouselUnits: List<LessonUnit>.unmodifiable(carousel),
      activeUnitCount: p.activeUnitIds.length,
      totalUnitCount: _curriculumRepo.units.length,
      unresolvedMistakeCount: diag.unresolvedMistakeCount,
      answeredToday: diag.totalAnsweredToday,
      weeklyActivity: weekly,
      hasSaveError: _progressRepo.hasPendingSaveError,
    );
  }

  /// Varied 5-question warm-up for a specific lesson unit (rotates unseen/weak).
  DrillSessionPlan composeUnitWarmup(LessonUnit unit) {
    return DailySessionComposer.composeUnitWarmup(
      unit: unit,
      progress: _progressRepo.progress,
      now: _clock(),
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
    );
  }

  DrillSessionPlan composeMistakeReview() {
    final items = <DrillItem>[];
    for (final mistake in _progressRepo.progress.unresolvedMistakes.take(10)) {
      final drill = _curriculumRepo.drillById(mistake.itemId);
      if (drill != null) {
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
    super.dispose();
  }
}
