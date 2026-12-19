// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/domain/models/conjugation.dart';
import 'package:kotonoha/domain/models/curriculum.dart';

const Map<String, List<String>> _priorityLabEntriesByUnit = {
  'j3-l14': [
    'v-iku',
    'v-kaku',
    'v-isogu',
    'v-nomu',
    'v-matsu',
    'v-taberu',
    'v-kuru',
  ],
  'j3-l17': ['v-kau', 'v-aru', 'v-kuru', 'v-suru', 'v-kaku', 'v-taberu'],
  'j3-l19': ['v-iku', 'v-nomu', 'v-oyogu', 'v-kaku', 'v-taberu', 'v-kuru'],
  'j3-l20': ['v-taberu', 'v-kau', 'v-iku', 'v-aru', 'v-kuru', 'v-suru'],
  'j4-n4-01': ['v-iku', 'v-kaku', 'v-taberu', 'v-miru', 'v-kuru', 'v-suru'],
  'j4-n4-02': ['v-matsu', 'v-kaku', 'v-nomu', 'v-taberu', 'v-kuru', 'v-suru'],
};

/// Selects representative verbs/adjectives and unlocked forms for a unit's
/// embedded interactive conjugation lab, or `null` if the unit has none.
(List<LexiconEntry>, List<ConjugationForm>)? buildLessonLabData(
  LessonUnit unit,
  CurriculumRepository curriculum,
) {
  final forms = <ConjugationForm>[];
  final seenForms = <ConjugationForm>{};
  void addForm(ConjugationForm form) {
    if (seenForms.add(form)) {
      forms.add(form);
    }
  }

  for (final wire in unit.unlockedForms) {
    try {
      addForm(ConjugationForm.fromWire(wire));
    } catch (_) {}
  }
  if (unit.id == 'j2-l08' || unit.id == 'j3-l12') {
    for (final form in const [
      ConjugationForm.masu,
      ConjugationForm.masen,
      ConjugationForm.mashita,
      ConjugationForm.masendeshita,
    ]) {
      addForm(form);
    }
  }
  if (forms.isEmpty) return null;

  final entries = <LexiconEntry>[];
  final seen = <String>{};
  final byId = {for (final e in curriculum.lexicon) e.id: e};

  final priorityIds = _priorityLabEntriesByUnit[unit.id] ?? const [];
  for (final id in priorityIds) {
    final e = byId[id];
    if (e != null &&
        forms.any((f) => f.supportedBy(e.wordClass)) &&
        seen.add(e.id)) {
      entries.add(e);
    }
  }

  for (final e in curriculum.lexicon) {
    if (entries.length >= 6) break;
    if (e.unitId == unit.id &&
        forms.any((f) => f.supportedBy(e.wordClass)) &&
        seen.add(e.id)) {
      entries.add(e);
    }
  }
  if (entries.length < 4) {
    for (final e in curriculum.lexicon) {
      if (e.unitOrder <= unit.order &&
          forms.any((f) => f.supportedBy(e.wordClass)) &&
          seen.add(e.id)) {
        entries.add(e);
        if (entries.length >= 6) break;
      }
    }
  }
  if (entries.isEmpty) return null;
  return (
    List<LexiconEntry>.unmodifiable(entries),
    List<ConjugationForm>.unmodifiable(forms),
  );
}
