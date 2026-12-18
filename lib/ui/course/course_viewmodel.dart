// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:flutter/foundation.dart';
import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/domain/conjugation/conjugator.dart';
import 'package:kotonoha/domain/models/conjugation.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/domain/models/drill_item.dart';
import 'package:kotonoha/domain/models/drill_session.dart';
import 'package:kotonoha/domain/use_cases/daily_session_composer.dart';

/// Unified search match across units, grammar points, lexicon entries, and
/// reverse-deconjugated inflected forms.
sealed class CourseSearchHit {
  const CourseSearchHit();
}

final class UnitSearchHit extends CourseSearchHit {
  const UnitSearchHit(this.unit);
  final LessonUnit unit;
}

final class GrammarSearchHit extends CourseSearchHit {
  const GrammarSearchHit({required this.unit, required this.point});
  final LessonUnit unit;
  final GrammarPoint point;
}

final class LexiconSearchHit extends CourseSearchHit {
  const LexiconSearchHit(this.entry);
  final LexiconEntry entry;
}

final class ReverseLexiconSearchHit extends CourseSearchHit {
  const ReverseLexiconSearchHit(this.match);
  final ReverseConjugationMatch match;
}

/// ViewModel for the Course (J1–J4) curriculum roadmap tab.
class CourseViewModel extends ChangeNotifier {
  CourseViewModel({
    required CurriculumRepository curriculum,
    required StudyProgressRepository progress,
    SettingsRepository? settings,
    DateTime Function()? clock,
  }) : _curriculum = curriculum,
       _progressRepo = progress,
       _settingsRepo = settings,
       _clock = clock ?? DateTime.now,
       _selectedBookId = curriculum.books.isNotEmpty
           ? curriculum.books.first.id
           : 'j1' {
    _progressRepo.addListener(_onChanged);
  }

  static const int maxSearchResults = 30;

  final CurriculumRepository _curriculum;
  final StudyProgressRepository _progressRepo;
  final SettingsRepository? _settingsRepo;
  final DateTime Function() _clock;
  String _selectedBookId;
  bool _disposed = false;

  List<Book> get books => _curriculum.books;
  String get selectedBookId => _selectedBookId;
  Book? get selectedBook => _curriculum.bookById(_selectedBookId);

  List<LessonUnit> get unitsInSelectedBook =>
      _curriculum.unitsForBook(_selectedBookId);

  /// Searches all 29 units, 127 grammar points, 149 lexicon entries, and
  /// reverse-deconjugated forms (e.g. `食べなかった`, `待たされました`, `itte`).
  List<CourseSearchHit> search(String rawQuery) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return const [];

    final scored = <(CourseSearchHit, int)>[];

    // Offline reverse deconjugation first so inflected queries surface at top.
    final reverseHits = _curriculum.reverseLookup(rawQuery);
    final reverseEntryIds = <String>{};
    for (final match in reverseHits.take(6)) {
      reverseEntryIds.add(match.entry.id);
      scored.add((ReverseLexiconSearchHit(match), 110));
    }

    for (final entry in _curriculum.lexicon) {
      final w = entry.written.toLowerCase();
      final r = entry.reading.toLowerCase();
      final m = entry.meaningZh.toLowerCase();
      // Exact dictionary-form matches outrank reverse-deconjugated collisions
      // (e.g. `入れる` and `できる` stay above `入る` / `する` potential forms).
      if (w == q || r == q) {
        scored.add((LexiconSearchHit(entry), 115));
      } else if (reverseEntryIds.contains(entry.id)) {
        continue;
      } else if (w.startsWith(q) || r.startsWith(q) || m == q) {
        scored.add((LexiconSearchHit(entry), 85));
      } else if (w.contains(q) || r.contains(q) || m.contains(q)) {
        scored.add((LexiconSearchHit(entry), 60));
      }
    }
    for (final unit in _curriculum.units) {
      final code = unit.code.toLowerCase();
      final jp = unit.titleJp.toLowerCase();
      final zh = unit.titleZh.toLowerCase();
      final cq = unit.coreQuestionZh.toLowerCase();
      if (code == q) {
        scored.add((UnitSearchHit(unit), 95));
      } else if (code.contains(q) || jp.contains(q) || zh.contains(q)) {
        scored.add((UnitSearchHit(unit), 75));
      } else if (cq.contains(q)) {
        scored.add((UnitSearchHit(unit), 40));
      }
      for (final gp in unit.grammarPoints) {
        final pat = gp.pattern.toLowerCase();
        final m = gp.meaningZh.toLowerCase();
        final f = gp.formula.toLowerCase();
        final n = gp.nuanceZh.toLowerCase();
        if (pat.contains(q)) {
          scored.add((GrammarSearchHit(unit: unit, point: gp), 80));
        } else if (m.contains(q) || f.contains(q)) {
          scored.add((GrammarSearchHit(unit: unit, point: gp), 55));
        } else if (n.contains(q)) {
          scored.add((GrammarSearchHit(unit: unit, point: gp), 30));
        }
      }
    }
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    return scored
        .take(maxSearchResults)
        .map((e) => e.$1)
        .toList(growable: false);
  }

  /// Composes a cross-unit confusion drill pack honoring quiet mode.
  DrillSessionPlan buildConfusionPackPlan(ConfusionPackSpec pack) {
    final quiet = _settingsRepo?.settings.quietMode ?? false;
    return DailySessionComposer.composeConfusionPack(
      pack: pack,
      allUnits: _curriculum.units,
      progress: _progressRepo.progress,
      now: _clock(),
      excludeListening: quiet,
    );
  }

  void selectBook(String bookId) {
    if (_selectedBookId == bookId) return;
    _selectedBookId = bookId;
    _onChanged();
  }

  UnitStatus statusOf(String unitId) => _progressRepo.progress.statusOf(unitId);

  double masteryRatioOf(LessonUnit unit) {
    if (unit.grammarPoints.isEmpty) return 0.0;
    var sum = 0.0;
    for (final gp in unit.grammarPoints) {
      final rec = _progressRepo.progress.mastery[gp.id];
      if (rec != null) {
        sum += (rec.level / 5.0).clamp(0.0, 1.0);
      }
    }
    return sum / unit.grammarPoints.length;
  }

  Future<void> cycleUnitStatus(String unitId) async {
    final current = statusOf(unitId);
    final next = switch (current) {
      UnitStatus.unstudied => UnitStatus.studying,
      UnitStatus.studying => UnitStatus.completed,
      UnitStatus.completed => UnitStatus.unstudied,
    };
    await _progressRepo.setUnitStatus(unitId, next, _clock());
  }

  Future<void> setUnitStatus(String unitId, UnitStatus status) async {
    await _progressRepo.setUnitStatus(unitId, status, _clock());
  }

  DrillSessionPlan buildUnitPracticePlan(LessonUnit unit) {
    final quiet = _settingsRepo?.settings.quietMode ?? false;
    final items = quiet
        ? unit.drills.where((d) => d.kind != DrillKind.listen).toList()
        : unit.drills;
    return DrillSessionPlan(
      kind: SessionKind.unitPractice,
      title: '${unit.code} ${unit.titleJp}',
      subtitle: '${items.length} 題單課實戰',
      items: List.unmodifiable(items),
    );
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
