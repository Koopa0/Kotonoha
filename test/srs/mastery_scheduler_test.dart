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
