// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/domain/models/conjugation.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/domain/models/drill_item.dart';
import 'package:kotonoha/domain/models/drill_session.dart';
import 'package:kotonoha/domain/models/study_progress.dart';
import 'package:kotonoha/domain/use_cases/conjugation_sprint_composer.dart';
import 'package:kotonoha/domain/use_cases/daily_session_composer.dart';
import 'package:kotonoha/domain/use_cases/mastery_scheduler.dart';
import 'package:kotonoha/domain/use_cases/progress_backup_service.dart';
import 'package:kotonoha/domain/use_cases/weakness_analyzer.dart';

void main() {
  final now = DateTime(2026, 12, 17, 10);

  test(
    'MasteryScheduler advances interval on clean recall and logs mistakes',
    () {
      var progress = StudyProgress.initial(now);
      progress = MasteryScheduler.applyOutcome(
        progress: progress,
        outcome: const DrillOutcome(
          itemId: 'j1-l01-d01',
          unitId: 'j1-l01',
          grammarPointId: 'j1-l01-gp-wa',
          correct: false,
          hesitated: false,
          usedHint: false,
          durationMs: 4200,
        ),
        now: now,
      );
      expect(progress.unresolvedMistakes.length, 1);
      expect(progress.mastery['j1-l01-gp-wa']!.lapseCount, 1);

      // Resolving the mistake cleanly marks it resolved and promotes level.
      progress = MasteryScheduler.applyOutcome(
        progress: progress,
        outcome: const DrillOutcome(
          itemId: 'j1-l01-d01',
          unitId: 'j1-l01',
          grammarPointId: 'j1-l01-gp-wa',
          correct: true,
          hesitated: false,
          usedHint: false,
          durationMs: 3100,
        ),
        now: now.add(const Duration(days: 1)),
      );
      expect(progress.unresolvedMistakes, isEmpty);
      expect(progress.mastery['j1-l01-gp-wa']!.level, 1);
      expect(progress.mastery['j1-l01-gp-wa']!.intervalDays, 1);
    },
  );

  test(
    'DailySessionComposer and ConjugationSprintComposer compose valid sessions',
    () {
      final unit = _sampleUnit();
      const lexicon = [
        LexiconEntry(
          id: 'v-iku',
          written: '行く',
          reading: 'いく',
          meaningZh: '去',
          wordClass: WordClass.godan,
          unitId: 'j1-l04',
          unitOrder: 4,
          isIrregularIku: true,
        ),
        LexiconEntry(
          id: 'v-taberu',
          written: '食べる',
          reading: 'たべる',
          meaningZh: '吃',
          wordClass: WordClass.ichidan,
          unitId: 'j1-l04',
          unitOrder: 4,
        ),
      ];
      final progress = StudyProgress.initial(now)
          .copyWith(unitStatuses: const {'j1-l04': UnitStatus.studying});

      final daily = DailySessionComposer.compose(
        allUnits: [unit],
        lexicon: lexicon,
        progress: progress,
        now: now,
        random: Random(7),
        targetCount: 4,
      );
      expect(daily.items.length, 4);

      final sprint = ConjugationSprintComposer.compose(
        allUnits: [unit],
        lexicon: lexicon,
        progress: progress,
        count: 4,
        random: Random(7),
      );
      expect(sprint.items.length, 4);
      expect(sprint.items.every((i) => i is ConjugationDrill), isTrue);

      final diag = WeaknessAnalyzer.analyze(
        books: const [
          Book(
            id: 'j1',
            order: 'J1',
            title: 'J1',
            subtitle: 'sub',
            levelTag: 'N5',
            notebookId: 'nb1',
            notebookUrl: 'https://notebook.google.com/notebook/nb1',
            unitIds: ['j1-l04'],
          ),
        ],
        units: [unit],
        progress: progress,
        now: now,
      );
      expect(diag.bookCoverages.first.studyingUnits, 1);
    },
  );

  test('ProgressBackupCodec round-trips and rejects tampered payload', () {
    final progress = StudyProgress.initial(now);
    const settings = AppSettings(
      theme: AppThemePreference.dark,
      speechSpeed: SpeechSpeed.slow,
    );
    final raw = ProgressBackupCodec.encode(
      progress: progress,
      settings: settings,
      exportedAt: now,
    );
    final decoded = ProgressBackupCodec.tryDecode(raw, fallbackNow: now);
    expect(decoded, isNotNull);
    expect(decoded!.settings.theme, AppThemePreference.dark);
    expect(decoded.settings.speechSpeed, SpeechSpeed.slow);

    final tampered = raw.replaceFirst('"dark"', '"light"');
    expect(ProgressBackupCodec.tryDecode(tampered, fallbackNow: now), isNull);
  });

  test('P0-1 & P0-2 & P1-5: audio guard, sprint isolation, same-day cap, and pitfall tracking', () {
    var progress = StudyProgress.initial(now);

    // P0-1: Unplayed audio (countsForMastery: false) must not record mistakes or alter mastery.
    final afterSilentFail = MasteryScheduler.applyOutcome(
      progress: progress,
      outcome: const DrillOutcome(
        itemId: 'j1-l01-d11',
        unitId: 'j1-l01',
        grammarPointId: 'j1-l01-gp-wa',
        correct: false,
        hesitated: false,
        usedHint: false,
        durationMs: 2500,
        countsForMastery: false,
      ),
      now: now,
    );
    expect(afterSilentFail.unresolvedMistakes, isEmpty);
    expect(afterSilentFail.mastery, isEmpty);

    // P0-2: Conjugation sprint (trackUnitProgress: false) must NOT pollute unitStatuses.
    progress = MasteryScheduler.applyOutcome(
      progress: progress,
      outcome: const DrillOutcome(
        itemId: 'conj:v-mottekuru:te',
        unitId: 'j3-l17',
        grammarPointId: 'conj:kuru:te',
        correct: true,
        hesitated: false,
        usedHint: false,
        durationMs: 3000,
        conjugationBucket: 'kuru:te',
        trackUnitProgress: false,
      ),
      now: now,
    );
    expect(progress.statusOf('j3-l17'), UnitStatus.unstudied);
    expect(progress.mastery['conj:kuru:te']?.correctCount, 1);

    // P1-5: Same-day rapid recalls cap level at 2 (never instantly mastered);
    // cross-day recall promotes cleanly to level 3.
    for (var i = 0; i < 4; i++) {
      progress = MasteryScheduler.applyOutcome(
        progress: progress,
        outcome: DrillOutcome(
          itemId: 'j1-l01-d0$i',
          unitId: 'j1-l01',
          grammarPointId: 'j1-l01-gp-mo',
          correct: true,
          hesitated: false,
          usedHint: false,
          durationMs: 2000,
        ),
        now: now.add(Duration(minutes: i)),
      );
    }
    expect(progress.mastery['j1-l01-gp-mo']!.level, 2);

    progress = MasteryScheduler.applyOutcome(
      progress: progress,
      outcome: const DrillOutcome(
        itemId: 'j1-l01-d01',
        unitId: 'j1-l01',
        grammarPointId: 'j1-l01-gp-mo',
        correct: true,
        hesitated: false,
        usedHint: false,
        durationMs: 2000,
      ),
      now: now.add(const Duration(days: 1)),
    );
    expect(progress.mastery['j1-l01-gp-mo']!.level, 3);
    final earnedInterval = progress.mastery['j1-l01-gp-mo']!.intervalDays;
    final earnedDueAt = progress.mastery['j1-l01-gp-mo']!.dueAt;

    // Another clean recall later on that same day must preserve level 3 and
    // its earned interval (never demoting back to level 2).
    progress = MasteryScheduler.applyOutcome(
      progress: progress,
      outcome: const DrillOutcome(
        itemId: 'j1-l01-d02',
        unitId: 'j1-l01',
        grammarPointId: 'j1-l01-gp-mo',
        correct: true,
        hesitated: false,
        usedHint: false,
        durationMs: 2000,
      ),
      now: now.add(const Duration(days: 1, minutes: 5)),
    );
    expect(progress.mastery['j1-l01-gp-mo']!.level, 3);
    expect(progress.mastery['j1-l01-gp-mo']!.intervalDays, earnedInterval);
    expect(progress.mastery['j1-l01-gp-mo']!.dueAt, earnedDueAt);

    // Pitfall counter increments on miss and decrements back down on clean recall.
    progress = MasteryScheduler.applyOutcome(
      progress: progress,
      outcome: const DrillOutcome(
        itemId: 'j1-l01-d03',
        unitId: 'j1-l01',
        grammarPointId: 'j1-l01-gp-mo',
        correct: false,
        hesitated: false,
        usedHint: false,
        durationMs: 3000,
        pitfallTag: 'wa_mo_overlap',
      ),
      now: now.add(const Duration(days: 2)),
    );
    expect(progress.pitfallCounts['wa_mo_overlap'], 1);

    progress = MasteryScheduler.applyOutcome(
      progress: progress,
      outcome: const DrillOutcome(
        itemId: 'j1-l01-d03',
        unitId: 'j1-l01',
        grammarPointId: 'j1-l01-gp-mo',
        correct: true,
        hesitated: false,
        usedHint: false,
        durationMs: 2500,
        pitfallTag: 'wa_mo_overlap',
      ),
      now: now.add(const Duration(days: 3)),
    );
    expect(progress.pitfallCounts['wa_mo_overlap'], isNull);
  });

  test('ConjugationSprintComposer avoids duplicate verb-form pairs on narrow filters', () {
    const lexicon = [
      LexiconEntry(
        id: 'v-kuru',
        written: '来る',
        reading: 'くる',
        meaningZh: '來',
        wordClass: WordClass.kuru,
        unitId: 'j1-l05',
        unitOrder: 5,
      ),
      LexiconEntry(
        id: 'v-mottekuru',
        written: '持って来る',
        reading: 'もってくる',
        meaningZh: '帶來',
        wordClass: WordClass.kuru,
        unitId: 'j3-l17',
        unitOrder: 17,
      ),
    ];
    final progress = StudyProgress.initial(now);
    final available = ConjugationSprintComposer.countAvailablePairs(
      allUnits: [_sampleUnit()],
      lexicon: lexicon,
      progress: progress,
      selectedForms: const {ConjugationForm.te},
      selectedClasses: const {WordClass.kuru},
    );
    expect(available, 2);

    final plan = ConjugationSprintComposer.compose(
      allUnits: [_sampleUnit()],
      lexicon: lexicon,
      progress: progress,
      selectedForms: const {ConjugationForm.te},
      selectedClasses: const {WordClass.kuru},
      random: Random(1),
    );
    expect(plan.items.length, 2);
    expect(plan.items.map((e) => e.id).toSet().length, 2);
  });

  test('MasteryScheduler clears legacy pitfall aliases, freezes same-day ease, and scales high-level hints', () {
    const aliases = {'他動詞使役雙重を': 'causative_double_o'};
    const labels = {'causative_double_o': '他動詞使役避免雙重「を」'};
    var progress = StudyProgress.initial(now).copyWith(
      pitfallCounts: const {'他動詞使役雙重を': 1},
      mastery: {
        'gp-lv5': MasteryRecord(
          skillId: 'gp-lv5',
          level: 5,
          ease: 2.5,
          intervalDays: 30,
          dueAt: now,
          correctCount: 8,
          wrongCount: 0,
          lapseCount: 0,
          lastReviewedAt: now.subtract(const Duration(days: 30)),
        ),
      },
    );

    final diag = WeaknessAnalyzer.analyze(
      books: const [],
      units: [_sampleUnit()],
      progress: progress,
      now: now,
      pitfallLabels: labels,
      pitfallAliases: aliases,
      drillExists: (id) => id == 'd1',
    );
    expect(diag.pitfallStats.single.tag, 'causative_double_o');
    expect(diag.pitfallStats.single.labelZh, '他動詞使役避免雙重「を」');

    // Answering canonical drill cleanly clears the legacy persisted key.
    progress = MasteryScheduler.applyOutcome(
      progress: progress,
      outcome: const DrillOutcome(
        itemId: 'd1',
        unitId: 'j1-l04',
        grammarPointId: 'gp-1',
        correct: true,
        hesitated: false,
        usedHint: false,
        durationMs: 2000,
        pitfallTag: 'causative_double_o',
      ),
      now: now,
      pitfallAliases: aliases,
    );
    expect(progress.pitfallCounts, isEmpty);

    // Same-day second clean recall must NOT bump ease a second time.
    final firstEase = progress.mastery['gp-1']!.ease;
    progress = MasteryScheduler.applyOutcome(
      progress: progress,
      outcome: const DrillOutcome(
        itemId: 'd2',
        unitId: 'j1-l04',
        grammarPointId: 'gp-1',
        correct: true,
        hesitated: false,
        usedHint: false,
        durationMs: 2000,
      ),
      now: now.add(const Duration(minutes: 5)),
    );
    expect(progress.mastery['gp-1']!.ease, firstEase);

    // Single hint on a Lv.5 (30d) record halves proportionally to 15d, not 2d.
    progress = MasteryScheduler.applyOutcome(
      progress: progress,
      outcome: const DrillOutcome(
        itemId: 'd1',
        unitId: 'j1-l04',
        grammarPointId: 'gp-lv5',
        correct: true,
        hesitated: false,
        usedHint: true,
        durationMs: 2500,
      ),
      now: now,
    );
    expect(progress.mastery['gp-lv5']!.intervalDays, 15);
  });
}

LessonUnit _sampleUnit() {
  return const LessonUnit(
    id: 'j1-l04',
    bookId: 'j1',
    order: 4,
    code: 'L04',
    titleJp: '〜ます形と時間',
    titleZh: 'ます形與時間',
    coreQuestionZh: '時間助詞怎麼用？',
    notebookUrl: 'https://notebook.google.com/notebook/fd65f279',
    unlockedForms: ['masu'],
    grammarPoints: [
      GrammarPoint(
        id: 'gp-1',
        unitId: 'j1-l04',
        pattern: '時間＋に',
        meaningZh: '具體時間點',
        formula: 'N(時刻) + に',
        category: GrammarCategory.particle,
      ),
    ],
    skeleton: SkeletonCard(
      summaryZh: '摘要',
      formulas: ['NにVます'],
      examples: [SkeletonExample(jp: '6時[じ]に起[お]きます。', zh: '六點起床。')],
      pitfalls: [PitfallNote(wrong: '今日に', right: '今日', reasonZh: '相對時間不加に')],
    ),
    drills: [
      ParticleDrill(
        id: 'd1',
        unitId: 'j1-l04',
        grammarPointId: 'gp-1',
        promptZh: '早上六點起床',
        sentenceTemplate: '朝[あさ] 6時[じ] ___ 起[お]きます。',
        options: ['に', 'で', 'へ', 'を'],
        correctIndex: 0,
        fullSentence: '朝[あさ] 6時[じ]に 起[お]きます。',
        explanationZh: '具體鐘點加「に」。',
        ttsText: '朝6時に起きます。',
      ),
      ParticleDrill(
        id: 'd2',
        unitId: 'j1-l04',
        grammarPointId: 'gp-1',
        promptZh: '從九點工作到五點',
        sentenceTemplate: '9時[じ] ___ 5時[じ]まで 働[はたら]きます。',
        options: ['から', 'まで', 'に', 'で'],
        correctIndex: 0,
        fullSentence: '9時[じ]から 5時[じ]まで 働[はたら]きます。',
        explanationZh: '起點用「から」。',
        ttsText: '9時から5時まで働きます。',
      ),
    ],
  );
}
