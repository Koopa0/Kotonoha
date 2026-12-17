// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:math';

import 'package:kotonoha/domain/conjugation/distractor_generator.dart';
import 'package:kotonoha/domain/models/conjugation.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/domain/models/drill_item.dart';
import 'package:kotonoha/domain/models/drill_session.dart';
import 'package:kotonoha/domain/models/study_progress.dart';

/// Composes a rapid conjugation sprint (10 or 20 questions) from the lexicon.
abstract final class ConjugationSprintComposer {
  /// Counts distinct valid `(entry, form)` pairs for the current filter so the
  /// setup sheet honestly shows the exact achievable question count.
  static int countAvailablePairs({
    required List<LessonUnit> allUnits,
    required List<LexiconEntry> lexicon,
    required StudyProgress progress,
    Set<ConjugationForm>? selectedForms,
    Set<WordClass>? selectedClasses,
  }) {
    final activeIds = progress.activeUnitIds.toSet();
    final activeOrders = allUnits
        .where((u) => activeIds.contains(u.id))
        .map((u) => u.order)
        .toList(growable: false);
    final maxOrder = activeOrders.isEmpty
        ? 5
        : activeOrders.reduce((a, b) => a > b ? a : b);
    final effectiveOrder = max(maxOrder, 4);

    final forms = (selectedForms != null && selectedForms.isNotEmpty)
        ? selectedForms.toList(growable: false)
        : ConjugationForm.values
              .where((f) => f.introducedAtOrder <= effectiveOrder)
              .toList(growable: false);
    final effectiveForms = forms.isEmpty
        ? const [
            ConjugationForm.masu,
            ConjugationForm.masen,
            ConjugationForm.mashita,
            ConjugationForm.masendeshita,
          ]
        : forms;

    var count = 0;
    for (final entry in lexicon) {
      if (selectedClasses != null &&
          selectedClasses.isNotEmpty &&
          !selectedClasses.contains(entry.wordClass)) {
        continue;
      }
      if ((selectedForms == null || selectedForms.isEmpty) &&
          entry.unitOrder > max(effectiveOrder, 8)) {
        continue;
      }
      for (final form in effectiveForms) {
        if (form.supportedBy(entry.wordClass)) count++;
      }
    }
    return count;
  }

  static DrillSessionPlan compose({
    required List<LessonUnit> allUnits,
    required List<LexiconEntry> lexicon,
    required StudyProgress progress,
    Set<ConjugationForm>? selectedForms,
    Set<WordClass>? selectedClasses,
    int count = 10,
    Random? random,
  }) {
    final rng = random ?? Random();

    // Determine effective unlocked order from active studied units (floor at 4
    // so L01 learners can still try a ます形 sprint anytime).
    final activeIds = progress.activeUnitIds.toSet();
    final activeOrders = allUnits
        .where((u) => activeIds.contains(u.id))
        .map((u) => u.order)
        .toList(growable: false);
    final maxOrder = activeOrders.isEmpty
        ? 5
        : activeOrders.reduce((a, b) => a > b ? a : b);
    final effectiveOrder = max(maxOrder, 4);

    final forms = (selectedForms != null && selectedForms.isNotEmpty)
        ? selectedForms.toList(growable: false)
        : ConjugationForm.values
              .where((f) => f.introducedAtOrder <= effectiveOrder)
              .toList(growable: false);

    final effectiveForms = forms.isEmpty
        ? const [
            ConjugationForm.masu,
            ConjugationForm.masen,
            ConjugationForm.mashita,
            ConjugationForm.masendeshita,
          ]
        : forms;

    final filteredLex = lexicon
        .where((entry) {
          if (selectedClasses != null &&
              selectedClasses.isNotEmpty &&
              !selectedClasses.contains(entry.wordClass)) {
            return false;
          }
          // When user explicitly picks forms, include lexicon across all orders
          // so they can drill N4 forms freely without hard locks.
          if (selectedForms == null || selectedForms.isEmpty) {
            return entry.unitOrder <= max(effectiveOrder, 8);
          }
          return true;
        })
        .toList(growable: false);

    final pairs = <(LexiconEntry, ConjugationForm)>[];
    for (final entry in filteredLex) {
      for (final form in effectiveForms) {
        if (form.supportedBy(entry.wordClass)) {
          pairs.add((entry, form));
        }
      }
    }

    // Weight pairs whose conjugation bucket has lower accuracy or fewer attempts.
    pairs.sort((a, b) {
      final scoreA = _bucketPriority(a.$1.wordClass, a.$2, progress, rng);
      final scoreB = _bucketPriority(b.$1.wordClass, b.$2, progress, rng);
      return scoreB.compareTo(scoreA);
    });

    final picked = <ConjugationDrill>[];
    final usedEntries = <String>{};
    final usedPairs = <String>{};

    // First pass: prefer distinct words for variety.
    for (final pair in pairs) {
      if (picked.length >= count) break;
      final pairKey = '${pair.$1.id}:${pair.$2.name}';
      if (usedEntries.add(pair.$1.id) && usedPairs.add(pairKey)) {
        picked.add(
          DistractorGenerator.buildDrill(
            entry: pair.$1,
            form: pair.$2,
            random: rng,
            idOverride: 'sprint-${pair.$1.id}-${pair.$2.name}-${picked.length}',
          ),
        );
      }
    }

    // Second pass: add remaining distinct `(entry, form)` pairs without repeats.
    for (final pair in pairs) {
      if (picked.length >= count) break;
      final pairKey = '${pair.$1.id}:${pair.$2.name}';
      if (usedPairs.add(pairKey)) {
        picked.add(
          DistractorGenerator.buildDrill(
            entry: pair.$1,
            form: pair.$2,
            random: rng,
            idOverride: 'sprint-${pair.$1.id}-${pair.$2.name}-${picked.length}',
          ),
        );
      }
    }

    final formSummary = effectiveForms.length <= 3
        ? effectiveForms.map((f) => f.shortLabelZh).join('・')
        : '${effectiveForms.length} 種活用形態';

    return DrillSessionPlan(
      kind: SessionKind.conjugationSprint,
      title: '活用衝刺',
      subtitle: '$formSummary · ${picked.length} 題',
      items: List<DrillItem>.unmodifiable(picked),
    );
  }

  static double _bucketPriority(
    WordClass wordClass,
    ConjugationForm form,
    StudyProgress progress,
    Random rng,
  ) {
    final key = 'conj:${wordClass.name}:${form.name}';
    final rec = progress.mastery[key];
    final jitter = rng.nextDouble() * 1.5;
    if (rec == null) return 2.5 + jitter;
    return (1.0 - rec.accuracy) * 3.0 + (5 - rec.level) * 0.4 + jitter;
  }
}
