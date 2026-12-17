// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/domain/models/conjugation.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/domain/models/study_progress.dart';

/// Coverage stats for one NotebookLM book (J1–J4).
class BookCoverage {
  const BookCoverage({
    required this.book,
    required this.totalUnits,
    required this.studyingUnits,
    required this.completedUnits,
    required this.masteredGrammarPoints,
    required this.totalGrammarPoints,
  });

  final Book book;
  final int totalUnits;
  final int studyingUnits;
  final int completedUnits;
  final int masteredGrammarPoints;
  final int totalGrammarPoints;

  double get activeRatio =>
      totalUnits == 0 ? 0.0 : (studyingUnits + completedUnits) / totalUnits;
}

/// Accuracy cell in the conjugation mastery heatmap.
class ConjugationCellStat {
  const ConjugationCellStat({
    required this.wordClass,
    required this.form,
    required this.attempts,
    required this.accuracy,
    required this.level,
  });

  final WordClass wordClass;
  final ConjugationForm form;
  final int attempts;
  final double accuracy;
  final int level;
}

/// Ranked weak grammar point for targeted drill-down.
class WeakGrammarPoint {
  const WeakGrammarPoint({
    required this.point,
    required this.unit,
    required this.attempts,
    required this.accuracy,
    required this.lapseCount,
  });

  final GrammarPoint point;
  final LessonUnit unit;
  final int attempts;
  final double accuracy;
  final int lapseCount;
}

/// Snapshot of learner diagnostics rendered on the Mastery tab.
class MasteryDiagnostics {
  const MasteryDiagnostics({
    required this.bookCoverages,
    required this.categoryAccuracy,
    required this.conjugationCells,
    required this.weakPoints,
    required this.dueGrammarCount,
    required this.unresolvedMistakeCount,
    required this.totalAnsweredToday,
    required this.streakDays,
  });

  final List<BookCoverage> bookCoverages;
  final Map<GrammarCategory, double?> categoryAccuracy;
  final List<ConjugationCellStat> conjugationCells;
  final List<WeakGrammarPoint> weakPoints;
  final int dueGrammarCount;
  final int unresolvedMistakeCount;
  final int totalAnsweredToday;
  final int streakDays;
}

/// Pure analyzer computing mastery diagnostics from curriculum + progress.
abstract final class WeaknessAnalyzer {
  static MasteryDiagnostics analyze({
    required List<Book> books,
    required List<LessonUnit> units,
    required StudyProgress progress,
    required DateTime now,
  }) {
    final unitById = {for (final u in units) u.id: u};
    final activeIds = progress.activeUnitIds.toSet();

    final bookCoverages = <BookCoverage>[];
    for (final book in books) {
      var studying = 0;
      var completed = 0;
      var totalGps = 0;
      var masteredGps = 0;
      for (final uid in book.unitIds) {
        final unit = unitById[uid];
        if (unit == null) continue;
        final status = progress.statusOf(uid);
        if (status == UnitStatus.studying) studying++;
        if (status == UnitStatus.completed) completed++;
        for (final gp in unit.grammarPoints) {
          totalGps++;
          final rec = progress.mastery[gp.id];
          if (rec != null && rec.level >= 3) masteredGps++;
        }
      }
      bookCoverages.add(
        BookCoverage(
          book: book,
          totalUnits: book.unitIds.length,
          studyingUnits: studying,
          completedUnits: completed,
          masteredGrammarPoints: masteredGps,
          totalGrammarPoints: totalGps,
        ),
      );
    }

    final catCorrect = <GrammarCategory, int>{};
    final catTotal = <GrammarCategory, int>{};
    final weakPoints = <WeakGrammarPoint>[];
    var dueCount = 0;

    for (final unit in units) {
      final isActive = activeIds.contains(unit.id);
      for (final gp in unit.grammarPoints) {
        final rec = progress.mastery[gp.id];
        if (rec != null && rec.totalAttempts > 0) {
          catCorrect[gp.category] =
              (catCorrect[gp.category] ?? 0) + rec.correctCount;
          catTotal[gp.category] =
              (catTotal[gp.category] ?? 0) + rec.totalAttempts;
          if (isActive && rec.isDue(now)) {
            dueCount++;
          }
          if (rec.accuracy < 0.85 || rec.lapseCount > 0) {
            weakPoints.add(
              WeakGrammarPoint(
                point: gp,
                unit: unit,
                attempts: rec.totalAttempts,
                accuracy: rec.accuracy,
                lapseCount: rec.lapseCount,
              ),
            );
          }
        } else if (isActive) {
          dueCount++;
        }
      }
    }

    weakPoints.sort((a, b) {
      final accCmp = a.accuracy.compareTo(b.accuracy);
      if (accCmp != 0) return accCmp;
      return b.lapseCount.compareTo(a.lapseCount);
    });

    final categoryAccuracy = <GrammarCategory, double?>{};
    for (final cat in GrammarCategory.values) {
      final total = catTotal[cat] ?? 0;
      categoryAccuracy[cat] = total == 0
          ? null
          : (catCorrect[cat] ?? 0) / total;
    }

    final conjugationCells = <ConjugationCellStat>[];
    for (final entry in progress.mastery.entries) {
      if (!entry.key.startsWith('conj:')) continue;
      final parts = entry.key.split(':');
      if (parts.length != 3) continue;
      try {
        final wc = WordClass.fromWire(parts[1]);
        final form = ConjugationForm.fromWire(parts[2]);
        conjugationCells.add(
          ConjugationCellStat(
            wordClass: wc,
            form: form,
            attempts: entry.value.totalAttempts,
            accuracy: entry.value.accuracy,
            level: entry.value.level,
          ),
        );
      } catch (_) {
        // Ignore unrecognized legacy or malformed bucket keys.
      }
    }
    conjugationCells.sort((a, b) => a.accuracy.compareTo(b.accuracy));

    final todayKey = StudyProgress.dateKeyOf(now);
    final todayAnswered = progress.dailyActivity[todayKey]?.answeredCount ?? 0;
    final streak = _computeStreak(progress.dailyActivity, now);

    return MasteryDiagnostics(
      bookCoverages: List<BookCoverage>.unmodifiable(bookCoverages),
      categoryAccuracy: Map<GrammarCategory, double?>.unmodifiable(
        categoryAccuracy,
      ),
      conjugationCells: List<ConjugationCellStat>.unmodifiable(
        conjugationCells,
      ),
      weakPoints: List<WeakGrammarPoint>.unmodifiable(weakPoints.take(8)),
      dueGrammarCount: dueCount,
      unresolvedMistakeCount: progress.unresolvedMistakes.length,
      totalAnsweredToday: todayAnswered,
      streakDays: streak,
    );
  }

  static int _computeStreak(Map<String, DailyActivity> daily, DateTime now) {
    var streak = 0;
    var cursor = DateTime(now.year, now.month, now.day);
    // Allow counting from yesterday if the learner has not started today yet.
    if ((daily[StudyProgress.dateKeyOf(cursor)]?.answeredCount ?? 0) == 0) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    while (true) {
      final key = StudyProgress.dateKeyOf(cursor);
      if ((daily[key]?.answeredCount ?? 0) <= 0) break;
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }
}
