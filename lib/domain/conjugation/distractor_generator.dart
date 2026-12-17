// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:math';

import 'package:kotonoha/domain/conjugation/conjugator.dart';
import 'package:kotonoha/domain/models/conjugation.dart';
import 'package:kotonoha/domain/models/drill_item.dart';

/// Builds linguistically plausible distractors and [ConjugationDrill] items.
abstract final class DistractorGenerator {
  /// Generates a complete 4-choice [ConjugationDrill] from [entry] and [form].
  static ConjugationDrill buildDrill({
    required LexiconEntry entry,
    required ConjugationForm form,
    required Random random,
    String? idOverride,
  }) {
    final target = Conjugator.conjugate(entry, form);
    final correctOpt = ConjugationOption(
      written: target.fullWritten,
      reading: target.fullReading,
      stem: target.stemWritten,
      inflection: target.inflectionWritten,
    );

    final distractors = _generateDistractors(entry, form, target);
    final options = <ConjugationOption>[correctOpt, ...distractors];
    options.shuffle(random);
    final correctIndex = options.indexWhere(
      (o) => o.written == correctOpt.written && o.reading == correctOpt.reading,
    );

    final note = entry.ruleNoteZh.isEmpty
        ? target.ruleExplanationZh
        : '${target.ruleExplanationZh}（${entry.ruleNoteZh}）';

    return ConjugationDrill(
      id: idOverride ?? 'conj-${entry.id}-${form.name}',
      unitId: entry.unitId,
      grammarPointId: 'conj-${entry.wordClass.name}-${form.name}',
      promptZh: '請轉換為「${form.labelZh}」',
      explanationZh: note,
      ttsText: target.fullReading,
      baseWritten: entry.written,
      baseReading: entry.reading,
      meaningZh: entry.meaningZh,
      wordClass: entry.wordClass,
      targetForm: form,
      options: List<ConjugationOption>.unmodifiable(options),
      correctIndex: correctIndex,
      acceptedInputs: Conjugator.acceptedKeyboardInputs(entry, form),
    );
  }

  /// Deterministically reconstructs a generated `sprint-*`, `daily-conj-*`, or
  /// `conj-*` drill from its ID and [lexiconById] so recorded mistakes remain
  /// reviewable across sessions.
  static ConjugationDrill? tryReconstructById(
    String id,
    Map<String, LexiconEntry> lexiconById,
  ) {
    String rest;
    if (id.startsWith('sprint-')) {
      rest = id.substring('sprint-'.length);
      final trailingIndex = RegExp(r'-\d+$');
      if (trailingIndex.hasMatch(rest)) {
        rest = rest.replaceFirst(trailingIndex, '');
      }
    } else if (id.startsWith('daily-conj-')) {
      rest = id.substring('daily-conj-'.length);
    } else if (id.startsWith('conj-')) {
      rest = id.substring('conj-'.length);
    } else {
      return null;
    }

    final split = rest.lastIndexOf('-');
    if (split <= 0 || split >= rest.length - 1) return null;
    final entryId = rest.substring(0, split);
    final formName = rest.substring(split + 1);
    final entry = lexiconById[entryId];
    if (entry == null) return null;

    ConjugationForm? form;
    for (final candidate in ConjugationForm.values) {
      if (candidate.name == formName) {
        form = candidate;
        break;
      }
    }
    if (form == null || !form.supportedBy(entry.wordClass)) return null;

    return buildDrill(
      entry: entry,
      form: form,
      random: Random(id.hashCode),
      idOverride: id,
    );
  }

  static List<ConjugationOption> _generateDistractors(
    LexiconEntry entry,
    ConjugationForm form,
    ConjugationResult correct,
  ) {
    final pool = <ConjugationOption>[];
    final seen = <String>{'${correct.fullWritten}|${correct.fullReading}'};

    void addCandidate(String stemW, String inflW, String stemR, String inflR) {
      final w = '$stemW$inflW';
      final r = '$stemR$inflR';
      final key = '$w|$r';
      if (seen.contains(key)) return;
      seen.add(key);
      pool.add(
        ConjugationOption(
          written: w,
          reading: r,
          stem: stemW,
          inflection: inflW,
        ),
      );
    }

    final stemW1 = entry.written.length > 1
        ? entry.written.substring(0, entry.written.length - 1)
        : '';
    final stemR1 = entry.reading.length > 1
        ? entry.reading.substring(0, entry.reading.length - 1)
        : '';

    switch (entry.wordClass) {
      case WordClass.godan:
        final ending = entry.reading.substring(entry.reading.length - 1);
        if (form == ConjugationForm.te || form == ConjugationForm.ta) {
          final isTa = form == ConjugationForm.ta;
          final suffixes = isTa
              ? const ['いた', 'いだ', 'った', 'んだ', 'した', 'た']
              : const ['いて', 'いで', 'って', 'んで', 'して', 'て'];
          if (entry.isIrregularIku) {
            addCandidate(
              stemW1,
              isTa ? 'いた' : 'いて',
              stemR1,
              isTa ? 'いた' : 'いて',
            );
          }
          for (final s in suffixes) {
            addCandidate(stemW1, s, stemR1, s);
          }
        } else if (form == ConjugationForm.nai ||
            form == ConjugationForm.nakatta) {
          final tail = form == ConjugationForm.nai ? 'ない' : 'なかった';
          if (entry.isIrregularAru) {
            addCandidate('あら', tail, 'あら', tail);
          }
          if (ending == 'う') {
            addCandidate(stemW1, 'あ$tail', stemR1, 'あ$tail');
          }
          addCandidate(stemW1, tail, stemR1, tail);
          addCandidate(stemW1, 'い$tail', stemR1, 'い$tail');
          addCandidate(entry.written, tail, entry.reading, tail);
        } else if (form == ConjugationForm.masu ||
            form == ConjugationForm.masen ||
            form == ConjugationForm.mashita ||
            form == ConjugationForm.masendeshita) {
          final tail = switch (form) {
            ConjugationForm.masu => 'ます',
            ConjugationForm.masen => 'ません',
            ConjugationForm.mashita => 'ました',
            _ => 'ませんでした',
          };
          addCandidate(stemW1, tail, stemR1, tail);
          addCandidate(entry.written, tail, entry.reading, tail);
          addCandidate(stemW1, 'れ$tail', stemR1, 'れ$tail');
        } else if (form == ConjugationForm.potential ||
            form == ConjugationForm.passive ||
            form == ConjugationForm.causative ||
            form == ConjugationForm.causativePassive) {
          for (final alt in const [
            ConjugationForm.potential,
            ConjugationForm.passive,
            ConjugationForm.causative,
            ConjugationForm.volitional,
            ConjugationForm.baConditional,
          ]) {
            if (alt == form) continue;
            final other = Conjugator.conjugate(entry, alt);
            addCandidate(
              other.stemWritten,
              other.inflectionWritten,
              other.stemReading,
              other.inflectionReading,
            );
          }
          addCandidate(stemW1, 'られる', stemR1, 'られる');
        } else {
          for (final alt in const [
            ConjugationForm.volitional,
            ConjugationForm.imperative,
            ConjugationForm.baConditional,
            ConjugationForm.potential,
            ConjugationForm.te,
          ]) {
            if (alt == form) continue;
            final other = Conjugator.conjugate(entry, alt);
            addCandidate(
              other.stemWritten,
              other.inflectionWritten,
              other.stemReading,
              other.inflectionReading,
            );
          }
        }
      case WordClass.ichidan:
        if (form == ConjugationForm.te) {
          addCandidate(stemW1, 'って', stemR1, 'って');
          addCandidate(stemW1, 'んで', stemR1, 'んで');
          addCandidate(stemW1, 'いて', stemR1, 'いて');
        } else if (form == ConjugationForm.ta) {
          addCandidate(stemW1, 'った', stemR1, 'った');
          addCandidate(stemW1, 'んだ', stemR1, 'んだ');
          addCandidate(stemW1, 'いた', stemR1, 'いた');
        } else if (form == ConjugationForm.nai) {
          addCandidate(stemW1, 'らない', stemR1, 'らない');
          addCandidate(entry.written, 'ない', entry.reading, 'ない');
          addCandidate(stemW1, 'れない', stemR1, 'れない');
        } else if (form == ConjugationForm.masu) {
          addCandidate(stemW1, 'ります', stemR1, 'ります');
          addCandidate(entry.written, 'ます', entry.reading, 'ます');
          addCandidate(stemW1, 'れます', stemR1, 'れます');
        } else {
          for (final alt in const [
            ConjugationForm.potential,
            ConjugationForm.volitional,
            ConjugationForm.causative,
            ConjugationForm.baConditional,
            ConjugationForm.imperative,
            ConjugationForm.nai,
          ]) {
            if (alt == form) continue;
            final other = Conjugator.conjugate(entry, alt);
            addCandidate(
              other.stemWritten,
              other.inflectionWritten,
              other.stemReading,
              other.inflectionReading,
            );
          }
        }
      case WordClass.suru:
        final baseW = entry.written.substring(0, entry.written.length - 2);
        final baseR = entry.reading.substring(0, entry.reading.length - 2);
        for (final infl in const [
          'します',
          'して',
          'しない',
          'した',
          'できる',
          'しよう',
          'される',
          'させる',
          'すれば',
          'すます',
        ]) {
          addCandidate(baseW, infl, baseR, infl);
        }
      case WordClass.kuru:
        final hasKanji = entry.written.endsWith('来る');
        final baseW = hasKanji
            ? entry.written.substring(0, entry.written.length - 1)
            : entry.written.substring(0, entry.written.length - 2);
        final baseR = entry.reading.substring(0, entry.reading.length - 2);
        // Include reading-confusion distractors (き vs こ vs く) — top N5/N4 trap!
        for (final pair in const [
          ('ます', 'くます'),
          ('ない', 'きない'),
          ('て', 'こて'),
          ('た', 'こた'),
          ('られる', 'きられる'),
          ('よう', 'きよう'),
          ('れば', 'これば'),
          ('させる', 'きさせる'),
        ]) {
          addCandidate(baseW, hasKanji ? pair.$1 : pair.$2, baseR, pair.$2);
        }
      case WordClass.iAdjective:
        if (entry.isIrregularIi) {
          addCandidate('い', 'くない', 'い', 'くない');
          addCandidate('い', 'かった', 'い', 'かった');
          addCandidate('いい', 'じゃありません', 'いい', 'じゃありません');
          addCandidate('い', 'くて', 'い', 'くて');
        } else {
          addCandidate(entry.written, 'じゃありません', entry.reading, 'じゃありません');
          addCandidate(entry.written, 'でした', entry.reading, 'でした');
          addCandidate(stemW1, 'で', stemR1, 'で');
          addCandidate(stemW1, 'じゃない', stemR1, 'じゃない');
        }
        for (final alt in const [
          ConjugationForm.masen,
          ConjugationForm.mashita,
          ConjugationForm.te,
          ConjugationForm.nai,
          ConjugationForm.ta,
          ConjugationForm.baConditional,
        ]) {
          if (alt == form) continue;
          final other = Conjugator.conjugate(entry, alt);
          addCandidate(
            other.stemWritten,
            other.inflectionWritten,
            other.stemReading,
            other.inflectionReading,
          );
        }
      case WordClass.naAdjective:
        addCandidate(entry.written, 'くないです', entry.reading, 'くないです');
        addCandidate(entry.written, 'かったです', entry.reading, 'かったです');
        addCandidate(entry.written, 'くて', entry.reading, 'くて');
        addCandidate(entry.written, 'なです', entry.reading, 'なです');
        for (final alt in const [
          ConjugationForm.masen,
          ConjugationForm.mashita,
          ConjugationForm.te,
          ConjugationForm.nai,
          ConjugationForm.ta,
        ]) {
          if (alt == form) continue;
          final other = Conjugator.conjugate(entry, alt);
          addCandidate(
            other.stemWritten,
            other.inflectionWritten,
            other.stemReading,
            other.inflectionReading,
          );
        }
    }

    // Fallback to sibling forms if fewer than 3 distractors were collected.
    for (final alt in ConjugationForm.values) {
      if (pool.length >= 3) break;
      if (alt == form || !alt.supportedBy(entry.wordClass)) continue;
      final other = Conjugator.conjugate(entry, alt);
      addCandidate(
        other.stemWritten,
        other.inflectionWritten,
        other.stemReading,
        other.inflectionReading,
      );
    }

    return pool.take(3).toList(growable: false);
  }
}
