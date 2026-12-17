// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:math';

import 'package:kotonoha/domain/conjugation/distractor_generator.dart';
import 'package:kotonoha/domain/models/conjugation.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/domain/models/drill_item.dart';
import 'package:kotonoha/domain/models/drill_session.dart';
import 'package:kotonoha/domain/models/study_progress.dart';

/// Composes a focused 12-item daily mixed session from active studied units:
/// ~50% due/weak grammar points & unresolved mistakes,
/// ~35% fresh drills from currently-studying units,
/// ~15% dynamic conjugation drills matching unlocked forms.
abstract final class DailySessionComposer {
  static const int defaultSessionSize = 12;

  static DrillSessionPlan compose({
    required List<LessonUnit> allUnits,
    required List<LexiconEntry> lexicon,
    required StudyProgress progress,
    required DateTime now,
    Random? random,
    int targetCount = defaultSessionSize,
  }) {
    final rng = random ?? Random();
    final activeIds = progress.activeUnitIds.toSet();
    final activeUnits = allUnits
        .where((u) => activeIds.contains(u.id))
        .toList(growable: false);
    final effectiveUnits = activeUnits.isNotEmpty
        ? activeUnits
        : (allUnits.isNotEmpty ? [allUnits.first] : const <LessonUnit>[]);

    if (effectiveUnits.isEmpty) {
      return const DrillSessionPlan(
        kind: SessionKind.dailyMix,
        title: '今日練習',
        subtitle: '尚無可用題目',
        items: [],
      );
    }

    final itemById = <String, DrillItem>{};
    for (final unit in allUnits) {
      for (final drill in unit.drills) {
        itemById[drill.id] = drill;
      }
    }

    final selected = <DrillItem>[];
    final selectedIds = <String>{};

    void tryAdd(DrillItem item) {
      if (selected.length >= targetCount) return;
      if (selectedIds.add(item.id)) {
        selected.add(item);
      }
    }

    final lexiconById = {for (final e in lexicon) e.id: e};

    // 1. Unresolved mistakes inside active scope (up to 3 items).
    final activeMistakes = progress.unresolvedMistakes
        .where((m) => activeIds.contains(m.unitId))
        .toList(growable: false);
    for (final m in activeMistakes.take(3)) {
      final item =
          itemById[m.itemId] ??
          DistractorGenerator.tryReconstructById(m.itemId, lexiconById);
      if (item != null) tryAdd(item);
    }

    // 2. Due or weakest grammar points across active units (target ~50% total).
    final reviewTarget = (targetCount * 0.5).round();
    final scoredPool = <(DrillItem, double)>[];
    for (final unit in effectiveUnits) {
      for (final drill in unit.drills) {
        if (selectedIds.contains(drill.id)) continue;
        final rec = progress.mastery[drill.grammarPointId];
        final priority = _priorityScore(rec, now, rng);
        scoredPool.add((drill, priority));
      }
    }
    scoredPool.sort((a, b) => b.$2.compareTo(a.$2));
    for (final pair in scoredPool) {
      if (selected.length >= reviewTarget) break;
      tryAdd(pair.$1);
    }

    // 3. Dynamic conjugation drills for unlocked forms (target ~15-20% = 2 items).
    final maxOrder = effectiveUnits
        .map((u) => u.order)
        .reduce((a, b) => a > b ? a : b);
    final unlockedForms = ConjugationForm.values
        .where((f) => f.introducedAtOrder <= maxOrder)
        .toList(growable: false);
    final eligibleLexicon = lexicon
        .where((e) => e.unitOrder <= maxOrder)
        .toList(growable: false);

    if (unlockedForms.isNotEmpty && eligibleLexicon.isNotEmpty) {
      final conjTarget = min(2, targetCount - selected.length);
      final shuffledLex = List<LexiconEntry>.of(eligibleLexicon)..shuffle(rng);
      var addedConj = 0;
      for (final entry in shuffledLex) {
        if (addedConj >= conjTarget) break;
        final validForms = unlockedForms
            .where((f) => f.supportedBy(entry.wordClass))
            .toList(growable: false);
        if (validForms.isEmpty) continue;
        final chosenForm = validForms[rng.nextInt(validForms.length)];
        final drill = DistractorGenerator.buildDrill(
          entry: entry,
          form: chosenForm,
          random: rng,
          idOverride: 'daily-conj-${entry.id}-${chosenForm.name}',
        );
        tryAdd(drill);
        addedConj++;
      }
    }

    // 4. Fill remaining slots prioritizing currently-studying units, then pool.
    final studyingIds = progress.studyingUnitIds.toSet();
    final studyingDrills = <DrillItem>[];
    for (final unit in effectiveUnits) {
      if (studyingIds.contains(unit.id)) {
        studyingDrills.addAll(unit.drills);
      }
    }
    studyingDrills.shuffle(rng);
    for (final drill in studyingDrills) {
      tryAdd(drill);
    }
    for (final pair in scoredPool) {
      tryAdd(pair.$1);
    }

    // Lightly shuffle while keeping unresolved mistakes near the front half.
    final headCount = min(2, selected.length);
    final tail = selected.sublist(headCount)..shuffle(rng);
    final finalOrder = [...selected.take(headCount), ...tail];

    final unitCodes = effectiveUnits.map((u) => u.code).toList(growable: false);
    final scopeLabel = unitCodes.length <= 3
        ? unitCodes.join('・')
        : '${unitCodes.first}–${unitCodes.last}（共 ${unitCodes.length} 課）';

    return DrillSessionPlan(
      kind: SessionKind.dailyMix,
      title: '今日練習',
      subtitle: '涵蓋 $scopeLabel · ${finalOrder.length} 題混排',
      items: List<DrillItem>.unmodifiable(finalOrder),
    );
  }

  /// Composes a varied, non-repetitive warm-up for a single [LessonUnit].
  ///
  /// Prioritizes unresolved mistakes and unseen/lowest-mastery grammar points,
  /// while round-robining across all available drill kinds so learners get a
  /// lively mix of particle, sentence-builder, error-debug, and listening items.
  static DrillSessionPlan composeUnitWarmup({
    required LessonUnit unit,
    required StudyProgress progress,
    required DateTime now,
    int count = 5,
    Random? random,
  }) {
    final rng = random ?? Random();
    if (unit.drills.length <= count) {
      return DrillSessionPlan(
        kind: SessionKind.unitPractice,
        title: '${unit.code} 暖身練習',
        subtitle: '${unit.drills.length} 題練習',
        items: List<DrillItem>.unmodifiable(unit.drills),
      );
    }

    final unresolvedIds = {
      for (final m in progress.unresolvedMistakes)
        if (m.unitId == unit.id) m.itemId,
    };

    // Group drills by kind, sorting each bucket by unseen/weakness priority.
    final byKind = <DrillKind, List<DrillItem>>{};
    for (final drill in unit.drills) {
      byKind.putIfAbsent(drill.kind, () => []).add(drill);
    }
    for (final bucket in byKind.values) {
      final scores = <String, double>{
        for (final d in bucket)
          d.id:
              (unresolvedIds.contains(d.id) ? 6.0 : 0.0) +
              _priorityScore(progress.mastery[d.grammarPointId], now, rng),
      };
      bucket.sort((a, b) => scores[b.id]!.compareTo(scores[a.id]!));
    }

    // Round-robin across available drill kinds for rich variety.
    final kindOrder = byKind.keys.toList();
    final selected = <DrillItem>[];
    final seenIds = <String>{};
    var round = 0;
    while (selected.length < count) {
      var addedAny = false;
      for (final kind in kindOrder) {
        if (selected.length >= count) break;
        final bucket = byKind[kind]!;
        if (round < bucket.length) {
          final item = bucket[round];
          if (seenIds.add(item.id)) {
            selected.add(item);
            addedAny = true;
          }
        }
      }
      if (!addedAny) break;
      round++;
    }

    return DrillSessionPlan(
      kind: SessionKind.unitPractice,
      title: '${unit.code} 暖身練習',
      subtitle: '${selected.length} 題多元練習',
      items: List<DrillItem>.unmodifiable(selected),
    );
  }

  static double _priorityScore(MasteryRecord? rec, DateTime now, Random rng) {
    final jitter = rng.nextDouble() * 0.4;
    if (rec == null) return 2.0 + jitter;
    var score = 0.0;
    if (rec.isDue(now)) {
      final overdueDays = now.difference(rec.dueAt).inHours / 24.0;
      score += 4.0 + overdueDays.clamp(0.0, 5.0);
    }
    score += (5 - rec.level) * 0.6;
    score += (1.0 - rec.accuracy) * 2.5;
    score += rec.lapseCount * 0.4;
    return score + jitter;
  }
}
