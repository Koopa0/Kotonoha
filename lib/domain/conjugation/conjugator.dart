// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/domain/conjugation/kana_normalizer.dart';
import 'package:kotonoha/domain/models/conjugation.dart';

/// Reverse deconjugation match mapping an inflected surface/reading back to its
/// base [LexiconEntry] and grammatical form label.
class ReverseConjugationMatch {
  const ReverseConjugationMatch({
    required this.entry,
    required this.form,
    required this.matchedSurface,
    required this.formLabelZh,
  });

  final LexiconEntry entry;
  final ConjugationForm form;
  final String matchedSurface;
  final String formLabelZh;
}

/// Deterministic Japanese verb & adjective conjugation engine for N5–N4.
///
/// Covers all Godan sound-change rows, irregular exceptions (`行く`, `ある`,
/// `する`, `来る`, `いい`), Ichidan verbs, and い / な adjectives across every
/// [ConjugationForm] introduced in J1–J4.
abstract final class Conjugator {
  static const Map<String, String> _uToI = {
    'う': 'い',
    'く': 'き',
    'ぐ': 'ぎ',
    'す': 'し',
    'つ': 'ち',
    'ぬ': 'に',
    'ぶ': 'び',
    'む': 'み',
    'る': 'り',
  };

  static const Map<String, String> _uToA = {
    'う': 'わ',
    'く': 'か',
    'ぐ': 'が',
    'す': 'さ',
    'つ': 'た',
    'ぬ': 'な',
    'ぶ': 'ば',
    'む': 'ま',
    'る': 'ら',
  };

  static const Map<String, String> _uToE = {
    'う': 'え',
    'く': 'け',
    'ぐ': 'げ',
    'す': 'せ',
    'つ': 'て',
    'ぬ': 'ね',
    'ぶ': 'べ',
    'む': 'め',
    'る': 'れ',
  };

  static const Map<String, String> _uToO = {
    'う': 'お',
    'く': 'こ',
    'ぐ': 'ご',
    'す': 'そ',
    'つ': 'と',
    'ぬ': 'の',
    'ぶ': 'ぼ',
    'む': 'も',
    'る': 'ろ',
  };

  /// Conjugates [entry] into [form]. Throws [ArgumentError] if unsupported.
  static ConjugationResult conjugate(LexiconEntry entry, ConjugationForm form) {
    if (!form.supportedBy(entry.wordClass)) {
      throw ArgumentError(
        'Form ${form.name} is not supported for ${entry.wordClass.name}',
      );
    }

    return switch (entry.wordClass) {
      WordClass.godan => _conjugateGodan(entry, form),
      WordClass.ichidan => _conjugateIchidan(entry, form),
      WordClass.suru => _conjugateSuru(entry, form),
      WordClass.kuru => _conjugateKuru(entry, form),
      WordClass.iAdjective => _conjugateIAdjective(entry, form),
      WordClass.naAdjective => _conjugateNaAdjective(entry, form),
    };
  }

  /// Additional valid surface/reading forms accepted in keyboard typing mode
  /// (e.g. contracted Godan causative-passive `書かされる`, polite `〜ではありません`).
  static List<String> acceptedKeyboardInputs(
    LexiconEntry entry,
    ConjugationForm form,
  ) {
    final result = conjugate(entry, form);
    final accepted = <String>{result.fullWritten, result.fullReading};

    if (entry.wordClass == WordClass.godan &&
        form == ConjugationForm.causativePassive) {
      final ending = _lastChar(entry.reading);
      if (ending != 'す') {
        final aRow = _uToA[ending]!;
        accepted.add('${_dropLast(entry.written, 1)}$aRowされる');
        accepted.add('${_dropLast(entry.reading, 1)}$aRowされる');
      }
    }

    if (entry.wordClass == WordClass.naAdjective) {
      if (form == ConjugationForm.masen) {
        accepted.add('${entry.written}ではありません');
        accepted.add('${entry.reading}ではありません');
      } else if (form == ConjugationForm.masendeshita) {
        accepted.add('${entry.written}ではありませんでした');
        accepted.add('${entry.reading}ではありませんでした');
      }
    }

    if (entry.wordClass == WordClass.iAdjective) {
      if (form == ConjugationForm.masen) {
        final base = entry.isIrregularIi ? 'よ' : _dropLast(entry.written, 1);
        final baseR = entry.isIrregularIi ? 'よ' : _dropLast(entry.reading, 1);
        accepted.add('$baseくありません');
        accepted.add('$baseRくありません');
      } else if (form == ConjugationForm.masendeshita) {
        final base = entry.isIrregularIi ? 'よ' : _dropLast(entry.written, 1);
        final baseR = entry.isIrregularIi ? 'よ' : _dropLast(entry.reading, 1);
        accepted.add('$baseくありませんでした');
        accepted.add('$baseRくありませんでした');
      }
    }

    return List<String>.unmodifiable(accepted);
  }

  static ConjugationResult _conjugateGodan(
    LexiconEntry entry,
    ConjugationForm form,
  ) {
    final ending = _lastChar(entry.reading);
    final stemW = _dropLast(entry.written, 1);
    final stemR = _dropLast(entry.reading, 1);

    final iRow = _uToI[ending];
    final aRow = _uToA[ending];
    final eRow = _uToE[ending];
    final oRow = _uToO[ending];
    if (iRow == null || aRow == null || eRow == null || oRow == null) {
      throw ArgumentError(
        'Invalid godan ending "$ending" for ${entry.written}',
      );
    }

    late final String infl;
    late final String rule;

    switch (form) {
      case ConjugationForm.masu:
        infl = '$iRowます';
        rule = '五段動詞「$ending」轉い段「$iRow」＋ます';
      case ConjugationForm.masen:
        infl = '$iRowません';
        rule = '五段動詞「$ending」轉い段「$iRow」＋ません';
      case ConjugationForm.mashita:
        infl = '$iRowました';
        rule = '五段動詞「$ending」轉い段「$iRow」＋ました';
      case ConjugationForm.masendeshita:
        infl = '$iRowませんでした';
        rule = '五段動詞「$ending」轉い段「$iRow」＋ませんでした';
      case ConjugationForm.te:
        if (entry.isIrregularIku) {
          infl = 'って';
          rule = '「行く」て形為特例促音便，不變「いて」而變「って」';
        } else {
          final pair = _godanTeSuffix(ending);
          infl = pair.$1;
          rule = pair.$2;
        }
      case ConjugationForm.ta:
        if (entry.isIrregularIku) {
          infl = 'った';
          rule = '「行く」た形與て形同為特例促音便：行って → 行った';
        } else {
          final pair = _godanTeSuffix(ending);
          infl = pair.$1.endsWith('て')
              ? '${_dropLast(pair.$1, 1)}た'
              : '${_dropLast(pair.$1, 1)}だ';
          rule = 'た形與て形音便規則完全相同（て→た、で→だ）';
        }
      case ConjugationForm.nai:
        if (entry.isIrregularAru) {
          return ConjugationResult(
            entry: entry,
            form: form,
            stemWritten: '',
            inflectionWritten: 'ない',
            stemReading: '',
            inflectionReading: 'ない',
            ruleExplanationZh: '「ある」的普通否定為特例「ない」（絕非「あらない」）',
          );
        }
        infl = '$aRowない';
        rule = ending == 'う'
            ? '五段「う」結尾轉ない形時，改為「わ」＋ない（非「あない」）'
            : '五段動詞「$ending」轉あ段「$aRow」＋ない';
      case ConjugationForm.nakatta:
        if (entry.isIrregularAru) {
          return ConjugationResult(
            entry: entry,
            form: form,
            stemWritten: '',
            inflectionWritten: 'なかった',
            stemReading: '',
            inflectionReading: 'なかった',
            ruleExplanationZh: '「ある」的過去否定由特例「ない」轉為「なかった」',
          );
        }
        infl = '$aRowなかった';
        rule = '由ない形（$aRowない）去「い」改接「かった」';
      case ConjugationForm.potential:
        infl = '$eRowる';
        rule = '五段動詞「$ending」轉え段「$eRow」＋る（變為一段動詞，對象助詞常用「が」）';
      case ConjugationForm.volitional:
        infl = '$oRowう';
        rule = '五段動詞「$ending」轉お段「$oRow」＋う';
      case ConjugationForm.imperative:
        infl = eRow;
        rule = '五段動詞「$ending」直接轉え段「$eRow」即為命令形';
      case ConjugationForm.baConditional:
        infl = '$eRowば';
        rule = '五段動詞「$ending」轉え段「$eRow」＋ば';
      case ConjugationForm.passive:
        infl = '$aRowれる';
        rule = '五段動詞「$ending」轉あ段「$aRow」＋れる';
      case ConjugationForm.causative:
        infl = '$aRowせる';
        rule = '五段動詞「$ending」轉あ段「$aRow」＋せる';
      case ConjugationForm.causativePassive:
        infl = '$aRowせられる';
        rule = ending == 'す'
            ? '五段「す」結尾的使役受身只用「させられる」（不可縮約）'
            : '五段使役形（$aRowせる）再轉受身「$aRowせられる」（口語亦常見縮約「$aRowされる」）';
    }

    return ConjugationResult(
      entry: entry,
      form: form,
      stemWritten: stemW,
      inflectionWritten: infl,
      stemReading: stemR,
      inflectionReading: infl,
      ruleExplanationZh: rule,
    );
  }

  static (String, String) _godanTeSuffix(String ending) => switch (ending) {
    'う' || 'つ' || 'る' => ('って', '五段「う・つ・る」結尾發生促音便 → って'),
    'む' || 'ぶ' || 'ぬ' => ('んで', '五段「む・ぶ・ぬ」結尾發生撥音便 → んで（濁音）'),
    'く' => ('いて', '五段「く」結尾發生イ音便 → いて'),
    'ぐ' => ('いで', '五段「ぐ」結尾發生濁イ音便 → いで（濁音）'),
    'す' => ('して', '五段「す」結尾不發生音便 → して'),
    _ => throw ArgumentError('Unsupported godan ending: $ending'),
  };

  static ConjugationResult _conjugateIchidan(
    LexiconEntry entry,
    ConjugationForm form,
  ) {
    final stemW = _dropLast(entry.written, 1);
    final stemR = _dropLast(entry.reading, 1);
    final (infl, rule) = switch (form) {
      ConjugationForm.masu => ('ます', '一段動詞直接去「る」＋ます'),
      ConjugationForm.masen => ('ません', '一段動詞直接去「る」＋ません'),
      ConjugationForm.mashita => ('ました', '一段動詞直接去「る」＋ました'),
      ConjugationForm.masendeshita => ('ませんでした', '一段動詞直接去「る」＋ませんでした'),
      ConjugationForm.te => ('て', '一段動詞直接去「る」＋て（無音便）'),
      ConjugationForm.nai => ('ない', '一段動詞直接去「る」＋ない'),
      ConjugationForm.ta => ('た', '一段動詞直接去「る」＋た'),
      ConjugationForm.nakatta => ('なかった', '一段動詞直接去「る」＋なかった'),
      ConjugationForm.potential => ('られる', '一段動詞去「る」＋られる（與受身同形，依語境判斷）'),
      ConjugationForm.volitional => ('よう', '一段動詞去「る」＋よう'),
      ConjugationForm.imperative => ('ろ', '一段動詞去「る」＋ろ'),
      ConjugationForm.baConditional => ('れば', '一段動詞去「る」＋れば'),
      ConjugationForm.passive => ('られる', '一段動詞去「る」＋られる'),
      ConjugationForm.causative => ('させる', '一段動詞去「る」＋させる'),
      ConjugationForm.causativePassive => ('させられる', '一段動詞去「る」＋させられる'),
    };
    return ConjugationResult(
      entry: entry,
      form: form,
      stemWritten: stemW,
      inflectionWritten: infl,
      stemReading: stemR,
      inflectionReading: infl,
      ruleExplanationZh: rule,
    );
  }

  static ConjugationResult _conjugateSuru(
    LexiconEntry entry,
    ConjugationForm form,
  ) {
    final stemW = _dropLast(entry.written, 2);
    final stemR = _dropLast(entry.reading, 2);
    final (infl, rule) = switch (form) {
      ConjugationForm.masu => ('します', 'サ變「する」→ します'),
      ConjugationForm.masen => ('しません', 'サ變「する」→ しません'),
      ConjugationForm.mashita => ('しました', 'サ變「する」→ しました'),
      ConjugationForm.masendeshita => ('しませんでした', 'サ變「する」→ しませんでした'),
      ConjugationForm.te => ('して', 'サ變「する」→ して'),
      ConjugationForm.nai => ('しない', 'サ變「する」→ しない'),
      ConjugationForm.ta => ('した', 'サ變「する」→ した'),
      ConjugationForm.nakatta => ('しなかった', 'サ變「する」→ しなかった'),
      ConjugationForm.potential => ('できる', 'サ變「する」的可能形為特例「できる」'),
      ConjugationForm.volitional => ('しよう', 'サ變「する」意向形 → しよう'),
      ConjugationForm.imperative => ('しろ', 'サ變「する」命令形 → しろ'),
      ConjugationForm.baConditional => ('すれば', 'サ變「する」ば條件形 → すれば'),
      ConjugationForm.passive => ('される', 'サ變「する」受身形 → される'),
      ConjugationForm.causative => ('させる', 'サ變「する」使役形 → させる'),
      ConjugationForm.causativePassive => ('させられる', 'サ變「する」使役受身 → させられる'),
    };
    return ConjugationResult(
      entry: entry,
      form: form,
      stemWritten: stemW,
      inflectionWritten: infl,
      stemReading: stemR,
      inflectionReading: infl,
      ruleExplanationZh: rule,
    );
  }

  static ConjugationResult _conjugateKuru(
    LexiconEntry entry,
    ConjugationForm form,
  ) {
    final hasKanji = entry.written.endsWith('来る');
    final stemW = hasKanji
        ? _dropLast(entry.written, 1)
        : _dropLast(entry.written, 2);
    final stemR = _dropLast(entry.reading, 2);

    final (inflW, inflR, rule) = switch (form) {
      ConjugationForm.masu => ('ます', 'きます', 'カ變「来る（くる）」ます形讀音改為「き」→ きます'),
      ConjugationForm.masen => ('ません', 'きません', 'カ變「来る」否定丁寧形讀作「きません」'),
      ConjugationForm.mashita => ('ました', 'きました', 'カ變「来る」過去丁寧形讀作「きました」'),
      ConjugationForm.masendeshita => (
        'ませんでした',
        'きませんでした',
        'カ變「来る」過去否定讀作「きませんでした」',
      ),
      ConjugationForm.te => ('て', 'きて', 'カ變「来る」て形讀作「きて」'),
      ConjugationForm.nai => ('ない', 'こない', 'カ變「来る」ない形讀音改為「こ」→ こない'),
      ConjugationForm.ta => ('た', 'きた', 'カ變「来る」た形讀作「きた」'),
      ConjugationForm.nakatta => ('なかった', 'こなかった', 'カ變「来る」過去否定讀作「こなかった」'),
      ConjugationForm.potential => ('られる', 'こられる', 'カ變「来る」可能形讀作「こられる」'),
      ConjugationForm.volitional => ('よう', 'こよう', 'カ變「来る」意向形讀作「こよう」'),
      ConjugationForm.imperative => ('い', 'こい', 'カ變「来る」命令形讀作「こい」'),
      ConjugationForm.baConditional => ('れば', 'くれば', 'カ變「来る」ば條件形讀作「くれば」'),
      ConjugationForm.passive => ('られる', 'こられる', 'カ變「来る」受身形讀作「こられる」'),
      ConjugationForm.causative => ('させる', 'こさせる', 'カ變「来る」使役形讀作「こさせる」'),
      ConjugationForm.causativePassive => (
        'させられる',
        'こさせられる',
        'カ變「来る」使役受身讀作「こさせられる」',
      ),
    };

    return ConjugationResult(
      entry: entry,
      form: form,
      stemWritten: stemW,
      inflectionWritten: hasKanji ? inflW : inflR,
      stemReading: stemR,
      inflectionReading: inflR,
      ruleExplanationZh: rule,
    );
  }

  static ConjugationResult _conjugateIAdjective(
    LexiconEntry entry,
    ConjugationForm form,
  ) {
    if (entry.isIrregularIi) {
      if (form == ConjugationForm.masu) {
        return ConjugationResult(
          entry: entry,
          form: form,
          stemWritten: 'いい',
          inflectionWritten: 'です',
          stemReading: 'いい',
          inflectionReading: 'です',
          ruleExplanationZh: '「いい」現在肯定維持「いいです」，其餘所有活用一律以「よ」為語幹',
        );
      }
      final (infl, rule) = switch (form) {
        ConjugationForm.masen => ('くないです', '「いい」活用時改用語幹「よ」→ よくないです'),
        ConjugationForm.mashita => ('かったです', '「いい」過去肯定用「よ」→ よかったです'),
        ConjugationForm.masendeshita => ('くなかったです', '「いい」過去否定用「よ」→ よくなかったです'),
        ConjugationForm.te => ('くて', '「いい」て形用「よ」→ よくて'),
        ConjugationForm.nai => ('くない', '「いい」普通否定用「よ」→ よくない'),
        ConjugationForm.ta => ('かった', '「いい」普通過去用「よ」→ よかった'),
        ConjugationForm.nakatta => ('くなかった', '「いい」普通過去否定用「よ」→ よくなかった'),
        ConjugationForm.baConditional => ('ければ', '「いい」ば條件形用「よ」→ よければ'),
        _ => throw ArgumentError('Unsupported form $form'),
      };
      return ConjugationResult(
        entry: entry,
        form: form,
        stemWritten: 'よ',
        inflectionWritten: infl,
        stemReading: 'よ',
        inflectionReading: infl,
        ruleExplanationZh: rule,
      );
    }

    final stemW = _dropLast(entry.written, 1);
    final stemR = _dropLast(entry.reading, 1);
    final (infl, rule) = switch (form) {
      ConjugationForm.masu => ('いです', 'い形容詞現在丁寧形：保留「い」直接＋です'),
      ConjugationForm.masen => ('くないです', 'い形容詞否定：去「い」改接「くないです」（絕不加「じゃありません」）'),
      ConjugationForm.mashita => ('かったです', 'い形容詞過去肯定：去「い」改接「かったです」'),
      ConjugationForm.masendeshita => ('くなかったです', 'い形容詞過去否定：去「い」改接「くなかったです」'),
      ConjugationForm.te => ('くて', 'い形容詞連接て形：去「い」改接「くて」'),
      ConjugationForm.nai => ('くない', 'い形容詞普通否定：去「い」改接「くない」'),
      ConjugationForm.ta => ('かった', 'い形容詞普通過去：去「い」改接「かった」'),
      ConjugationForm.nakatta => ('くなかった', 'い形容詞普通過去否定：去「い」改接「くなかった」'),
      ConjugationForm.baConditional => ('ければ', 'い形容詞ば條件形：去「い」改接「ければ」'),
      _ => throw ArgumentError('Unsupported form $form'),
    };
    return ConjugationResult(
      entry: entry,
      form: form,
      stemWritten: stemW,
      inflectionWritten: infl,
      stemReading: stemR,
      inflectionReading: infl,
      ruleExplanationZh: rule,
    );
  }

  static ConjugationResult _conjugateNaAdjective(
    LexiconEntry entry,
    ConjugationForm form,
  ) {
    final (infl, rule) = switch (form) {
      ConjugationForm.masu => ('です', 'な形容詞結尾不加「な」，直接接「です」'),
      ConjugationForm.masen => ('じゃありません', 'な形容詞否定與名詞相同：語幹＋じゃありません'),
      ConjugationForm.mashita => ('でした', 'な形容詞過去肯定與名詞相同：語幹＋でした'),
      ConjugationForm.masendeshita => ('じゃありませんでした', 'な形容詞過去否定：語幹＋じゃありませんでした'),
      ConjugationForm.te => ('で', 'な形容詞連接て形：語幹＋で（與い形容詞「くて」區隔）'),
      ConjugationForm.nai => ('じゃない', 'な形容詞普通否定：語幹＋じゃない'),
      ConjugationForm.ta => ('だった', 'な形容詞普通過去：語幹＋だった'),
      ConjugationForm.nakatta => ('じゃなかった', 'な形容詞普通過去否定：語幹＋じゃなかった'),
      ConjugationForm.baConditional => ('なら', 'な形容詞條件形接「なら」'),
      _ => throw ArgumentError('Unsupported form $form'),
    };
    return ConjugationResult(
      entry: entry,
      form: form,
      stemWritten: entry.written,
      inflectionWritten: infl,
      stemReading: entry.reading,
      inflectionReading: infl,
      ruleExplanationZh: rule,
    );
  }

  /// Builds an offline reverse lookup map from normalized inflected forms
  /// (including ichidan-derived polite chains like `待たされました` / `食べられました`)
  /// back to their source [LexiconEntry] and [ConjugationForm].
  static Map<String, List<ReverseConjugationMatch>> buildReverseIndex(
    List<LexiconEntry> lexicon,
  ) {
    final index = <String, List<ReverseConjugationMatch>>{};
    final seen = <String>{};

    void add(
      String keyRaw,
      LexiconEntry entry,
      ConjugationForm form,
      String surface,
      String labelZh,
    ) {
      final key = KanaNormalizer.normalize(keyRaw);
      if (key.isEmpty) return;
      final dedup = '$key|${entry.id}|$labelZh';
      if (!seen.add(dedup)) return;
      index
          .putIfAbsent(key, () => [])
          .add(
            ReverseConjugationMatch(
              entry: entry,
              form: form,
              matchedSurface: surface,
              formLabelZh: labelZh,
            ),
          );
    }

    const derivedIchidanForms = {
      ConjugationForm.potential,
      ConjugationForm.passive,
      ConjugationForm.causative,
      ConjugationForm.causativePassive,
    };
    const politeChainSuffixes = [
      ('ます', 'ます形'),
      ('ません', 'ません形'),
      ('ました', 'ました形'),
      ('ませんでした', 'ませんでした形'),
      ('て', 'て形'),
      ('ない', 'ない形'),
      ('た', 'た形'),
      ('なかった', 'なかった形'),
    ];

    for (final entry in lexicon) {
      for (final form in ConjugationForm.values) {
        if (!form.supportedBy(entry.wordClass)) continue;
        final res = conjugate(entry, form);
        add(res.fullWritten, entry, form, res.fullWritten, form.shortLabelZh);
        add(res.fullReading, entry, form, res.fullWritten, form.shortLabelZh);

        // Index formal adjective negative alternatives accepted in typing mode
        // (e.g. `静かではありません`, `高くないです` / `高くありません`).
        if (entry.wordClass == WordClass.naAdjective) {
          if (form == ConjugationForm.masen) {
            final altW = '${entry.written}ではありません';
            final altR = '${entry.reading}ではありません';
            add(altW, entry, form, altW, '${form.shortLabelZh}（書面）');
            add(altR, entry, form, altW, '${form.shortLabelZh}（書面）');
          } else if (form == ConjugationForm.masendeshita) {
            final altW = '${entry.written}ではありませんでした';
            final altR = '${entry.reading}ではありませんでした';
            add(altW, entry, form, altW, '${form.shortLabelZh}（書面）');
            add(altR, entry, form, altW, '${form.shortLabelZh}（書面）');
          }
        } else if (entry.wordClass == WordClass.iAdjective) {
          final baseW = entry.isIrregularIi ? 'よ' : _dropLast(entry.written, 1);
          final baseR = entry.isIrregularIi ? 'よ' : _dropLast(entry.reading, 1);
          if (form == ConjugationForm.masen) {
            final altW = '$baseWくありません';
            final altR = '$baseRくありません';
            add(altW, entry, form, altW, '${form.shortLabelZh}（書面）');
            add(altR, entry, form, altW, '${form.shortLabelZh}（書面）');
          } else if (form == ConjugationForm.masendeshita) {
            final altW = '$baseWくありませんでした';
            final altR = '$baseRくありませんでした';
            add(altW, entry, form, altW, '${form.shortLabelZh}（書面）');
            add(altR, entry, form, altW, '${form.shortLabelZh}（書面）');
          }
        }

        // Derived ichidan stems (potential/passive/causative/causativePassive)
        // also conjugate into polite/te/nai/ta chains (e.g. 食べられました).
        if (derivedIchidanForms.contains(form) &&
            res.fullWritten.endsWith('る') &&
            res.fullReading.endsWith('る')) {
          void indexDerivedChain(
            String baseWritten,
            String baseReading,
            String prefixLabel,
          ) {
            final dStemW = _dropLast(baseWritten, 1);
            final dStemR = _dropLast(baseReading, 1);
            for (final (suffix, subLabel) in politeChainSuffixes) {
              final surface = '$dStemW$suffix';
              final reading = '$dStemR$suffix';
              final label = '$prefixLabel・$subLabel';
              add(surface, entry, form, surface, label);
              add(reading, entry, form, surface, label);
            }
          }

          indexDerivedChain(
            res.fullWritten,
            res.fullReading,
            form.shortLabelZh,
          );

          // Non-す Godan verbs also have the natural contracted causative-passive
          // stem `〜される` (e.g. 待たされる → 待たされました, 飲まされました).
          if (form == ConjugationForm.causativePassive &&
              entry.wordClass == WordClass.godan &&
              !entry.reading.endsWith('す') &&
              res.fullWritten.endsWith('せられる') &&
              res.fullReading.endsWith('せられる')) {
            final shortW = '${_dropLast(res.fullWritten, 4)}される';
            final shortR = '${_dropLast(res.fullReading, 4)}される';
            add(shortW, entry, form, shortW, '${form.shortLabelZh}（縮約）');
            add(shortR, entry, form, shortW, '${form.shortLabelZh}（縮約）');
            indexDerivedChain(shortW, shortR, '${form.shortLabelZh}（縮約）');
          }
        }
      }
    }
    return index;
  }

  // Ordered longest-first so compound endings (`いませんでした` before `います`)
  // match accurately without inflating the eager reverse index.
  static const List<(String suffix, String label)> _teChainSuffixes = [
    ('いませんでした', 'ていませんでした'),
    ('もいいですか', 'てもいいですか'),
    ('はいけません', 'てはいけません'),
    ('はいけなかった', 'てはいけなかった'),
    ('はいけない', 'てはいけない'),
    ('しまいません', 'てしまう（否定）'),
    ('しまいました', 'てしまいました'),
    ('しまいます', 'てしまいます'),
    ('しまった', 'てしまった'),
    ('しまう', 'てしまう'),
    ('みませんでした', 'てみる（過去否定）'),
    ('みました', 'てみました'),
    ('みます', 'てみます'),
    ('みません', 'てみる（否定）'),
    ('みた', 'てみた'),
    ('みる', 'てみる'),
    ('おきました', 'ておきました'),
    ('おきます', 'ておきます'),
    ('おいた', 'ておいた'),
    ('おく', 'ておく'),
    ('いません', 'ていません'),
    ('いました', 'ていました'),
    ('います', 'ています'),
    ('いなかった', 'ていなかった'),
    ('いない', 'ていない'),
    ('いた', 'ていた'),
    ('いる', 'ている'),
    ('ください', 'てください'),
    ('もいいです', 'てもいいです'),
    ('もいい', 'てもいい'),
    ('から', 'てから'),
  ];

  static const List<(String suffix, String label)> _taChainSuffixes = [
    ('ことがありませんでした', 'たことがありませんでした'),
    ('ことがありません', 'たことがありません'),
    ('ことがあります', 'たことがあります'),
    ('ことがある', 'たことがある'),
    ('ことのない', 'たことがない'),
    ('ことはない', 'たことがない'),
    ('ら', 'たら（條件）'),
    ('り', 'たり（列舉）'),
  ];

  /// Looks up [query] in [index], falling back to longest-match stripping of
  /// high-frequency `て`/`た` auxiliary chains (including on derived stems such
  /// as `待たされています`, `食べられています`, `書いてください`, `行ったことがあります`).
  static List<ReverseConjugationMatch> lookupReverse(
    Map<String, List<ReverseConjugationMatch>> index,
    String query,
  ) {
    final normalized = KanaNormalizer.normalize(query);
    if (normalized.isEmpty) return const [];

    final direct = index[normalized];
    if (direct != null && direct.isNotEmpty) return direct;

    final derived = <ReverseConjugationMatch>[];
    final seen = <String>{};

    void trySuffixTable(
      List<(String suffix, String label)> table,
      ConjugationForm requiredForm,
    ) {
      for (final (suffix, chainLabel) in table) {
        if (normalized.length <= suffix.length ||
            !normalized.endsWith(suffix)) {
          continue;
        }
        final base = normalized.substring(0, normalized.length - suffix.length);
        final candidates = index[base];
        if (candidates == null) continue;
        for (final match in candidates) {
          if (!match.entry.wordClass.isVerb) continue;
          final isBaseForm = match.form == requiredForm;
          final isDerivedChain =
              requiredForm == ConjugationForm.te &&
              (match.formLabelZh.endsWith('・て形'));
          final isDerivedTaChain =
              requiredForm == ConjugationForm.ta &&
              (match.formLabelZh.endsWith('・た形'));
          if (!isBaseForm && !isDerivedChain && !isDerivedTaChain) continue;
          final label = isBaseForm
              ? chainLabel
              : '${match.formLabelZh.replaceFirst(RegExp(r'・[てた]形$'), '')}・$chainLabel';
          final dedup = '${match.entry.id}|$label';
          if (!seen.add(dedup)) continue;
          derived.add(
            ReverseConjugationMatch(
              entry: match.entry,
              form: match.form,
              matchedSurface: '${match.matchedSurface}$suffix',
              formLabelZh: label,
            ),
          );
        }
        if (derived.isNotEmpty) return;
      }
    }

    trySuffixTable(_teChainSuffixes, ConjugationForm.te);
    if (derived.isEmpty) {
      trySuffixTable(_taChainSuffixes, ConjugationForm.ta);
    }
    return derived;
  }

  static String _lastChar(String s) => s.substring(s.length - 1);

  static String _dropLast(String s, int count) =>
      s.length <= count ? '' : s.substring(0, s.length - count);
}
