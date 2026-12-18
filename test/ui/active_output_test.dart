// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:flutter_test/flutter_test.dart';
import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/data/services/asset_curriculum_loader.dart';
import 'package:kotonoha/data/services/speech_service.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/domain/models/conjugation.dart';
import 'package:kotonoha/domain/models/drill_item.dart';
import 'package:kotonoha/domain/models/drill_session.dart';
import 'package:kotonoha/ui/drill/drill_screen.dart';
import 'package:kotonoha/ui/learn/interactive_conjugation_lab.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/fake_preferences_service.dart';

class _PlayingSpeechService implements SpeechService {
  @override
  int get generation => 1;

  @override
  Future<SpeechPlaybackResult> play(String text) async =>
      SpeechPlaybackResult.played;

  @override
  Future<void> setRate(double rate) async {}

  @override
  Future<void> speak(String text) async {}

  @override
  Future<void> stop({int? generation}) async {}
}

void main() {
  testWidgets(
    'DualSlotDrill gives split diagnostic feedback and BuildSentence accepts natural alt order',
    (tester) async {
      final prefs = FakePreferencesService();
      final progressRepo = await LocalStudyProgressRepository.load(
        prefs,
        now: DateTime(2026, 12, 17, 10),
      );
      final settingsRepo = await LocalSettingsRepository.load(prefs);
      final curriculum = LocalCurriculumRepository(
        const CurriculumBundle(books: [], units: [], lexicon: []),
      );

      const dualDrill = DualSlotDrill(
        id: 'dual-1',
        unitId: 'j4-n4-02',
        grammarPointId: 'j4-n4-02-gp-causative',
        promptZh: '老師讓學生每天寫日記。',
        sentenceTemplate: '先生[せんせい]は 学生[がくせい] ___ 毎日[まいにち] 日記[にっき]を ___。',
        slot1LabelZh: '被使役者助詞',
        slot1Options: ['に', 'を', 'が'],
        slot1CorrectIndex: 0,
        slot2LabelZh: '動詞語態',
        slot2Options: ['書かせます', '書かれます', '書きます'],
        slot2CorrectIndex: 0,
        fullSentence: '先生[せんせい]は 学生[がくせい]に 毎日[まいにち] 日記[にっき]を 書[か]かせます。',
        explanationZh: '他動詞使役句中，被使役者固定用助詞「に」。',
        ttsText: '先生は学生に毎日日記を書かせます。',
        pitfallTag: 'causative_double_o',
      );

      const altBuildDrill = BuildSentenceDrill(
        id: 'build-alt-1',
        unitId: 'j4-n4-02',
        grammarPointId: 'j4-n4-02-gp-causative-passive',
        promptZh: '我被朋友在車站前等了三十分鐘。',
        tiles: ['待たされました', '駅前で', '友達に', '三十分'],
        correctOrder: ['友達に', '駅前で', '三十分', '待たされました'],
        acceptableOrders: [
          ['駅前で', '友達に', '三十分', '待たされました'],
        ],
        fullSentence: '友達に駅前で三十分待たされました。',
        explanationZh: '時間與地點成分可自然互換。',
        ttsText: '友達に駅前で三十分待たされました。',
      );

      const plan = DrillSessionPlan(
        kind: SessionKind.unitPractice,
        title: 'N4-02 雙洞與語序測試',
        subtitle: '2 題',
        items: [dualDrill, altBuildDrill],
        allowRequeue: false,
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<CurriculumRepository>.value(value: curriculum),
            ChangeNotifierProvider<StudyProgressRepository>.value(
              value: progressRepo,
            ),
            ChangeNotifierProvider<SettingsRepository>.value(
              value: settingsRepo,
            ),
            Provider<SpeechService>.value(value: _PlayingSpeechService()),
          ],
          child: MaterialApp(
            theme: KotonohaTheme.light(),
            home: const DrillScreen(plan: plan),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Pick slot 1 right ('に'), slot 2 wrong ('書かれます') -> split error feedback
      await tester.tap(find.text('に'));
      await tester.tap(find.text('書かれます'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('確認兩格答案'));
      await tester.pumpAndSettle();
      expect(find.textContaining('被使役者助詞選對了'), findsOneWidget);
      expect(progressRepo.progress.pitfallCounts['causative_double_o'], 1);

      // Advance to BuildSentenceDrill and submit curated natural alternative order
      await tester.tap(find.text('下一題'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('駅前で'));
      await tester.tap(find.text('友達に'));
      await tester.tap(find.text('三十分'));
      await tester.tap(find.text('待たされました'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('確認語序'));
      await tester.pumpAndSettle();
      expect(find.text('答對了'), findsOneWidget);
      expect(find.textContaining('這樣排列也很自然'), findsOneWidget);
    },
  );

  testWidgets(
    'Response ListenDrill uses speak-first stage and does not punish unavailable audio',
    (tester) async {
      final prefs = FakePreferencesService();
      final progressRepo = await LocalStudyProgressRepository.load(
        prefs,
        now: DateTime(2026, 12, 17, 10),
      );
      final settingsRepo = await LocalSettingsRepository.load(prefs);
      final curriculum = LocalCurriculumRepository(
        const CurriculumBundle(books: [], units: [], lexicon: []),
      );

      const listenDrill = ListenDrill(
        id: 'listen-resp-1',
        unitId: 'j3-l14',
        grammarPointId: 'j3-l14-gp-mashouka',
        promptZh: '聽對方的提議，選出最禮貌接受幫忙的日語回答。',
        transcript: '傘[かさ]を 貸[か]しましょうか。',
        options: ['はい、借ります。', 'すみません、お願いします。'],
        correctIndex: 1,
        isResponsePrompt: true,
        explanationZh: '接受提議用「すみません、お願いします」。',
        ttsText: '傘を貸しましょうか。',
      );

      const plan = DrillSessionPlan(
        kind: SessionKind.unitPractice,
        title: '聽力測試',
        subtitle: '1 題',
        items: [listenDrill],
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<CurriculumRepository>.value(value: curriculum),
            ChangeNotifierProvider<StudyProgressRepository>.value(
              value: progressRepo,
            ),
            ChangeNotifierProvider<SettingsRepository>.value(
              value: settingsRepo,
            ),
            // SilentSpeechService reports SpeechPlaybackResult.unavailable!
            Provider<SpeechService>.value(value: const SilentSpeechService()),
          ],
          child: MaterialApp(
            theme: KotonohaTheme.light(),
            home: const DrillScreen(plan: plan),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Speak-before-reveal prompt + unavailable-audio non-punitive banner
      expect(find.text('我說完了，看選項驗證'), findsOneWidget);
      expect(find.textContaining('無法播放日語語音'), findsOneWidget);

      await tester.tap(find.text('我說完了，看選項驗證'));
      await tester.pumpAndSettle();

      // Deliberately pick wrong answer -> must NOT log mistake, requeue, or show in missed summary!
      await tester.tap(find.text('はい、借ります。'));
      await tester.pumpAndSettle();
      expect(find.textContaining('不計入熟練度與錯題紀錄'), findsOneWidget);
      expect(progressRepo.progress.unresolvedMistakes, isEmpty);
      expect(find.text('完成結算'), findsOneWidget);

      await tester.tap(find.text('完成結算'));
      await tester.pumpAndSettle();
      expect(find.textContaining('未播音不計分'), findsOneWidget);
      expect(find.textContaining('收錄至複習清單'), findsNothing);
    },
  );

  testWidgets(
    'InteractiveConjugationLab toggles sound-change matrix and recall mask',
    (tester) async {
      const entries = [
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
          id: 'v-kaku',
          written: '書く',
          reading: 'かく',
          meaningZh: '寫',
          wordClass: WordClass.godan,
          unitId: 'j2-l06',
          unitOrder: 6,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: KotonohaTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: InteractiveConjugationLab(
                entries: entries,
                forms: const [ConjugationForm.te, ConjugationForm.nai],
                speed: SpeechSpeed.normal,
                isSpeaking: false,
                onSpeak: (_) {},
                onToggleSpeed: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('音變對照表'));
      await tester.pumpAndSettle();
      expect(find.text('音變對照矩陣'), findsOneWidget);
      expect(find.text('いって'), findsOneWidget);
      expect(find.text('かいて'), findsOneWidget);

      await tester.tap(find.text('遮住回想'));
      await tester.pumpAndSettle();
      expect(find.text('點看'), findsWidgets);
      await tester.tap(find.text('點看').first);
      await tester.pumpAndSettle();
      expect(find.text('いって'), findsOneWidget);
    },
  );
}
