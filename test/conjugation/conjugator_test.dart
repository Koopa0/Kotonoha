// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kotonoha/domain/conjugation/conjugator.dart';
import 'package:kotonoha/domain/conjugation/distractor_generator.dart';
import 'package:kotonoha/domain/conjugation/furigana_parser.dart';
import 'package:kotonoha/domain/conjugation/kana_normalizer.dart';
import 'package:kotonoha/domain/models/conjugation.dart';

void main() {
  group('Conjugator golden morphology tests', () {
    test('handles every Godan sound-change row accurately', () {
      const cases = <(LexiconEntry, Map<ConjugationForm, String>)>[
        (
          LexiconEntry(
            id: 'kau',
            written: '買う',
            reading: 'かう',
            meaningZh: '買',
            wordClass: WordClass.godan,
            unitId: 'j2-l06',
            unitOrder: 6,
          ),
          {
            ConjugationForm.masu: '買います',
            ConjugationForm.te: '買って',
            ConjugationForm.nai: '買わない',
            ConjugationForm.ta: '買った',
            ConjugationForm.potential: '買える',
            ConjugationForm.volitional: '買おう',
            ConjugationForm.passive: '買われる',
            ConjugationForm.causative: '買わせる',
          },
        ),
        (
          LexiconEntry(
            id: 'kaku',
            written: '書く',
            reading: 'かく',
            meaningZh: '寫',
            wordClass: WordClass.godan,
            unitId: 'j2-l06',
            unitOrder: 6,
          ),
          {
            ConjugationForm.te: '書いて',
            ConjugationForm.ta: '書いた',
            ConjugationForm.nai: '書かない',
            ConjugationForm.baConditional: '書けば',
          },
        ),
        (
          LexiconEntry(
            id: 'oyogu',
            written: '泳ぐ',
            reading: 'およぐ',
            meaningZh: '游泳',
            wordClass: WordClass.godan,
            unitId: 'j3-l13',
            unitOrder: 13,
          ),
          {
            ConjugationForm.te: '泳いで',
            ConjugationForm.ta: '泳いだ',
            ConjugationForm.nai: '泳がない',
          },
        ),
        (
          LexiconEntry(
            id: 'nomu',
            written: '飲む',
            reading: 'のむ',
            meaningZh: '喝',
            wordClass: WordClass.godan,
            unitId: 'j2-l06',
            unitOrder: 6,
          ),
          {
            ConjugationForm.te: '飲んで',
            ConjugationForm.ta: '飲んだ',
            ConjugationForm.causativePassive: '飲ませられる',
          },
        ),
        (
          LexiconEntry(
            id: 'hanasu',
            written: '話す',
            reading: 'はなす',
            meaningZh: '說',
            wordClass: WordClass.godan,
            unitId: 'j3-l14',
            unitOrder: 14,
          ),
          {
            ConjugationForm.masu: '話します',
            ConjugationForm.te: '話して',
            ConjugationForm.causativePassive: '話させられる',
          },
        ),
      ];

      for (final (entry, expectations) in cases) {
        for (final exp in expectations.entries) {
          final res = Conjugator.conjugate(entry, exp.key);
          expect(
            res.fullWritten,
            exp.value,
            reason: '${entry.written} -> ${exp.key.name}',
          );
        }
      }
    });

    test('handles irregular exceptions: 行く, ある, する, 来る, いい', () {
      const iku = LexiconEntry(
        id: 'iku',
        written: '行く',
        reading: 'いく',
        meaningZh: '去',
        wordClass: WordClass.godan,
        unitId: 'j1-l05',
        unitOrder: 5,
        isIrregularIku: true,
      );
      expect(Conjugator.conjugate(iku, ConjugationForm.te).fullWritten, '行って');
      expect(Conjugator.conjugate(iku, ConjugationForm.ta).fullWritten, '行った');

      const aru = LexiconEntry(
        id: 'aru',
        written: 'ある',
        reading: 'ある',
        meaningZh: '有',
        wordClass: WordClass.godan,
        unitId: 'j2-l10',
        unitOrder: 10,
        isIrregularAru: true,
      );
      expect(Conjugator.conjugate(aru, ConjugationForm.nai).fullWritten, 'ない');
      expect(
        Conjugator.conjugate(aru, ConjugationForm.nakatta).fullWritten,
        'なかった',
      );

      const kuru = LexiconEntry(
        id: 'kuru',
        written: '来る',
        reading: 'くる',
        meaningZh: '來',
        wordClass: WordClass.kuru,
        unitId: 'j1-l05',
        unitOrder: 5,
      );
      expect(
        Conjugator.conjugate(kuru, ConjugationForm.masu).fullReading,
        'きます',
      );
      expect(
        Conjugator.conjugate(kuru, ConjugationForm.nai).fullReading,
        'こない',
      );
      expect(Conjugator.conjugate(kuru, ConjugationForm.te).fullReading, 'きて');
      expect(
        Conjugator.conjugate(kuru, ConjugationForm.potential).fullReading,
        'こられる',
      );
      expect(
        Conjugator.conjugate(kuru, ConjugationForm.baConditional).fullReading,
        'くれば',
      );

      const suru = LexiconEntry(
        id: 'benkyou',
        written: '勉強する',
        reading: 'べんきょうする',
        meaningZh: '學習',
        wordClass: WordClass.suru,
        unitId: 'j1-l04',
        unitOrder: 4,
      );
      expect(
        Conjugator.conjugate(suru, ConjugationForm.potential).fullWritten,
        '勉強できる',
      );
      expect(
        Conjugator.conjugate(suru, ConjugationForm.passive).fullWritten,
        '勉強される',
      );

      const ii = LexiconEntry(
        id: 'ii',
        written: 'いい',
        reading: 'いい',
        meaningZh: '好',
        wordClass: WordClass.iAdjective,
        unitId: 'j2-l08',
        unitOrder: 8,
        isIrregularIi: true,
      );
      expect(
        Conjugator.conjugate(ii, ConjugationForm.masu).fullWritten,
        'いいです',
      );
      expect(Conjugator.conjugate(ii, ConjugationForm.nai).fullWritten, 'よくない');
      expect(Conjugator.conjugate(ii, ConjugationForm.ta).fullWritten, 'よかった');
      expect(Conjugator.conjugate(ii, ConjugationForm.te).fullWritten, 'よくて');
    });

    test(
      'DistractorGenerator produces 4 distinct options containing truth',
      () {
        const entry = LexiconEntry(
          id: 'kaeru',
          written: '帰る',
          reading: 'かえる',
          meaningZh: '回家',
          wordClass: WordClass.godan,
          unitId: 'j1-l05',
          unitOrder: 5,
        );
        final drill = DistractorGenerator.buildDrill(
          entry: entry,
          form: ConjugationForm.te,
          random: Random(42),
        );
        expect(drill.options.length, 4);
        expect(drill.correctOption.written, '帰って');
        final keys = drill.options
            .map((o) => '${o.written}|${o.reading}')
            .toSet();
        expect(keys.length, 4);
      },
    );
  });

  group('FuriganaParser & KanaNormalizer', () {
    test('parses kanji ruby markup and strips cleanly', () {
      const sample = '私[わたし]は 学生[がくせい]です。';
      expect(FuriganaParser.isValidMarkup(sample), isTrue);
      expect(FuriganaParser.stripToWritten(sample), '私は 学生です。');
      expect(FuriganaParser.toReading(sample), 'わたしは がくせいです。');
      expect(FuriganaParser.isValidMarkup('壊れた[未閉合'), isFalse);
      expect(FuriganaParser.isValidMarkup('空[]'), isFalse);
    });

    test('normalizes katakana, spaces, romaji, and punctuation for keyboard answers', () {
      expect(KanaNormalizer.matchesAny(' イッテ。 ', ['行って', 'いって']), isTrue);
      expect(KanaNormalizer.matchesAny('買わなかった', ['買わなかった', 'かわなかった']), isTrue);
      expect(KanaNormalizer.romajiToHiragana('itte'), 'いって');
      expect(KanaNormalizer.romajiToHiragana('kawanai'), 'かわない');
      expect(KanaNormalizer.romajiToHiragana('konakatta'), 'こなかった');
      expect(KanaNormalizer.romajiToHiragana('tabesaserareru'), 'たべさせられる');
      expect(KanaNormalizer.romajiToHiragana('konnichiwa'), 'こんにちわ');
      expect(KanaNormalizer.romajiToHiragana('minna'), 'みんな');
      expect(KanaNormalizer.normalize('hon o'), 'ほんお');
      expect(KanaNormalizer.romajiToHiragana('xtsu'), 'っ');
      expect(KanaNormalizer.romajiToHiragana('fa'), 'ふぁ');
      expect(KanaNormalizer.romajiToHiragana('she'), 'しぇ');
      expect(KanaNormalizer.matchesAny('itte', ['行って', 'いって']), isTrue);
    });

    test(
      'buildReverseIndex deconjugates standard forms and derived polite chains',
      () {
        const entries = [
          LexiconEntry(
            id: 'v-taberu',
            written: '食べる',
            reading: 'たべる',
            meaningZh: '吃',
            wordClass: WordClass.ichidan,
            unitId: 'j2-l06',
            unitOrder: 6,
          ),
          LexiconEntry(
            id: 'v-matsu',
            written: '待つ',
            reading: 'まつ',
            meaningZh: '等',
            wordClass: WordClass.godan,
            unitId: 'j3-l14',
            unitOrder: 14,
          ),
          LexiconEntry(
            id: 'v-iku',
            written: '行く',
            reading: 'いく',
            meaningZh: '去',
            wordClass: WordClass.godan,
            unitId: 'j1-l05',
            unitOrder: 5,
            isIrregularIku: true,
          ),
          LexiconEntry(
            id: 'a-shizuka',
            written: '静か',
            reading: 'しずか',
            meaningZh: '安靜',
            wordClass: WordClass.naAdjective,
            unitId: 'j2-l08',
            unitOrder: 8,
          ),
          LexiconEntry(
            id: 'a-takai',
            written: '高い',
            reading: 'たかい',
            meaningZh: '貴／高',
            wordClass: WordClass.iAdjective,
            unitId: 'j2-l08',
            unitOrder: 8,
          ),
          LexiconEntry(
            id: 'a-ii',
            written: 'いい',
            reading: 'いい',
            meaningZh: '好',
            wordClass: WordClass.iAdjective,
            unitId: 'j2-l08',
            unitOrder: 8,
            isIrregularIi: true,
          ),
        ];
        final index = Conjugator.buildReverseIndex(entries);

        final tabenakatta = index[KanaNormalizer.normalize('食べなかった')];
        expect(tabenakatta, isNotNull);
        expect(tabenakatta!.first.entry.id, 'v-taberu');
        expect(tabenakatta.first.form, ConjugationForm.nakatta);

        final matasaremashita = index[KanaNormalizer.normalize('待たされました')];
        expect(matasaremashita, isNotNull);
        expect(matasaremashita!.first.entry.id, 'v-matsu');
        expect(matasaremashita.first.form, ConjugationForm.causativePassive);

        final teKudasai = Conjugator.lookupReverse(index, '食べて下さい');
        expect(teKudasai, isEmpty);
        final teKudasaiKana = Conjugator.lookupReverse(index, '食べてください');
        expect(teKudasaiKana, isNotEmpty);
        expect(teKudasaiKana.first.entry.id, 'v-taberu');
        expect(teKudasaiKana.first.formLabelZh, 'てください');

        final derivedTeImasu = Conjugator.lookupReverse(index, '待たされています');
        expect(derivedTeImasu, isNotEmpty);
        expect(derivedTeImasu.first.entry.id, 'v-matsu');
        expect(derivedTeImasu.first.form, ConjugationForm.causativePassive);

        expect(
          Conjugator.lookupReverse(index, '行ったことがあります').first.entry.id,
          'v-iku',
        );
        expect(
          Conjugator.lookupReverse(index, '食べたら').first.entry.id,
          'v-taberu',
        );
        expect(
          Conjugator.lookupReverse(index, '静かではありません').first.entry.id,
          'a-shizuka',
        );
        expect(
          Conjugator.lookupReverse(index, '高くありません').first.entry.id,
          'a-takai',
        );
        expect(
          Conjugator.lookupReverse(index, 'よくありません').first.entry.id,
          'a-ii',
        );
      },
    );
  });
}
