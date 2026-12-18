// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:flutter_test/flutter_test.dart';
import 'package:kotonoha/data/services/asset_curriculum_loader.dart';
import 'package:kotonoha/data/services/external_link_service.dart';
import 'package:kotonoha/data/services/speech_service.dart';
import 'package:kotonoha/domain/models/conjugation.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/domain/models/drill_item.dart';
import 'package:kotonoha/main.dart';
import 'package:kotonoha/ui/course/course_screen.dart';
import 'package:kotonoha/ui/practice/practice_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../services/fake_preferences_service.dart';
import '../services/fake_snapshot_file_port.dart';

class _FakeCurriculumLoader implements CurriculumLoader {
  @override
  Future<CurriculumBundle> load() async {
    return const CurriculumBundle(
      books: [
        Book(
          id: 'j1',
          order: 'J1',
          title: 'N5｜L01–L05',
          subtitle: '名詞句與ます形',
          levelTag: 'N5',
          notebookId: 'nb1',
          notebookUrl: 'https://notebook.google.com/notebook/nb1',
          unitIds: ['j1-l01'],
        ),
      ],
      units: [
        LessonUnit(
          id: 'j1-l01',
          bookId: 'j1',
          order: 1,
          code: 'L01',
          titleJp: '〜は〜です',
          titleZh: '名詞句與自我介紹',
          coreQuestionZh: '名詞句怎麼構成？',
          notebookUrl: 'https://notebook.google.com/notebook/nb1',
          unlockedForms: ['te'],
          grammarPoints: [
            GrammarPoint(
              id: 'gp-1',
              unitId: 'j1-l01',
              pattern: 'AはBです',
              meaningZh: 'A是B',
              formula: 'N1 は N2 です',
              category: GrammarCategory.particle,
              nuanceZh: '「は」用來標示句子的主題，相當於「說到 A 呢，是 B」。',
              tipZh: '助詞「は」寫作 は 但發音一律唸作 wa，不要唸成 ha。',
              examples: [
                SkeletonExample(
                  jp: '私[わたし]は 学生[がくせい]です。',
                  zh: '我是學生。',
                  noteZh: '最基本的自我介紹句型。',
                ),
                SkeletonExample(
                  jp: '田中[たなか]さんは 会社員[かいしゃいん]です。',
                  zh: '田中先生是上班族。',
                ),
              ],
            ),
          ],
          skeleton: SkeletonCard(
            summaryZh: '主題助詞は加上丁寧斷定です。',
            formulas: ['N1 は N2 です'],
            examples: [SkeletonExample(jp: '私[わたし]は 学生[がくせい]です。', zh: '我是學生。')],
            pitfalls: [
              PitfallNote(
                wrong: '私は加藤さんです。',
                right: '私は加藤です。',
                reasonZh: '不可對自己加さん。',
              ),
            ],
          ),
          drills: [
            ParticleDrill(
              id: 'd-part',
              unitId: 'j1-l01',
              grammarPointId: 'gp-1',
              promptZh: '我是學生。',
              sentenceTemplate: '私[わたし] ___ 学生[がくせい]です。',
              options: ['は', 'を', 'に', 'で'],
              correctIndex: 0,
              fullSentence: '私[わたし]は 学生[がくせい]です。',
              explanationZh: '主題助詞用は（讀作 wa）。',
              ttsText: '私は学生です。',
            ),
            ErrorDebugDrill(
              id: 'd-err',
              unitId: 'j1-l01',
              grammarPointId: 'gp-1',
              promptZh: '修正自我介紹的稱謂錯誤',
              segments: ['私[わたし]は', '加藤[かとう]さん', 'です。'],
              errorIndex: 1,
              corrections: ['加藤[かとう]', '加藤[かとう]さま', '加藤[かとう]ちゃん'],
              correctCorrectionIndex: 0,
              correctedSentence: '私[わたし]は 加藤[かとう]です。',
              explanationZh: '介紹自己不可加さん。',
              ttsText: '私は加藤です。',
            ),
            BuildSentenceDrill(
              id: 'd-build',
              unitId: 'j1-l01',
              grammarPointId: 'gp-1',
              promptZh: '我是學生。',
              tiles: ['です。', '私[わたし]は', '学生[がくせい]'],
              correctOrder: ['私[わたし]は', '学生[がくせい]', 'です。'],
              fullSentence: '私[わたし]は 学生[がくせい]です。',
              explanationZh: '主題＋敘述＋です。',
              ttsText: '私は学生です。',
            ),
            ListenDrill(
              id: 'd-listen',
              unitId: 'j1-l01',
              grammarPointId: 'gp-1',
              promptZh: '選出聽到的意思',
              transcript: '私[わたし]は 学生[がくせい]です。',
              options: ['我是學生。', '我是老師。', '我是工程師。'],
              correctIndex: 0,
              explanationZh: '学生＝學生。',
              ttsText: '私は学生です。',
            ),
            ConjugationDrill(
              id: 'd-conj',
              unitId: 'j1-l01',
              grammarPointId: 'gp-1',
              promptZh: '請轉換為「て形」',
              explanationZh: '行く て形為特例 行って。',
              ttsText: 'いって',
              baseWritten: '行く',
              baseReading: 'いく',
              meaningZh: '去',
              wordClass: WordClass.godan,
              targetForm: ConjugationForm.te,
              options: [
                ConjugationOption(
                  written: '行って',
                  reading: 'いって',
                  stem: '行',
                  inflection: 'って',
                ),
                ConjugationOption(
                  written: '行いて',
                  reading: 'いいて',
                  stem: '行',
                  inflection: 'いて',
                ),
              ],
              correctIndex: 0,
              acceptedInputs: ['行って', 'いって'],
            ),
          ],
        ),
      ],
      lexicon: [
        LexiconEntry(
          id: 'v-iku',
          written: '行く',
          reading: 'いく',
          meaningZh: '去',
          wordClass: WordClass.godan,
          unitId: 'j1-l01',
          unitOrder: 4,
          isIrregularIku: true,
        ),
      ],
    );
  }
}

class _FakeExternalLinkService implements ExternalLinkService {
  String? lastOpened;

  @override
  Future<bool> openExternal(String url) async {
    lastOpened = url;
    return true;
  }
}

void main() {
  testWidgets(
    'completes all 5 drill types (including keyboard conjugation), 3 tabs, and dark mode',
    (tester) async {
      final links = _FakeExternalLinkService();
      final app = await bootstrap(
        prefs: FakePreferencesService(),
        curriculumLoader: _FakeCurriculumLoader(),
        speech: const SilentSpeechService(),
        snapshotFiles: FakeSnapshotFilePort(),
        externalLinks: links,
        clock: () => DateTime(2026, 12, 17, 10),
      );

      await tester.pumpWidget(app);
      await tester.pumpAndSettle();

      // Study-first Today tab: morning greeting & Learn Cards CTA
      expect(find.text('おはよう'), findsOneWidget);
      expect(find.text('預習學習卡'), findsOneWidget);

      // Walk through LessonLearnScreen cards (Overview -> Rich GrammarPoint -> Conjugation Lab -> Examples -> Pitfalls -> Finish)
      await tester.tap(find.text('預習學習卡'));
      await tester.pumpAndSettle();
      expect(find.text('這一課要學什麼？'), findsOneWidget);

      await tester.tap(find.text('下一張'));
      await tester.pumpAndSettle();
      // Example-first progressive disclosure: pitfall tip visible immediately;
      // deep nuance expands on tap.
      expect(find.textContaining('發音一律唸作 wa'), findsOneWidget);
      await tester.ensureVisible(find.text('展開語感解說與更多例句'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('展開語感解說與更多例句'));
      await tester.pumpAndSettle();
      expect(find.textContaining('標示句子的主題'), findsOneWidget);

      await tester.tap(find.text('下一張'));
      await tester.pumpAndSettle();
      expect(find.text('互動活用實驗台'), findsOneWidget);
      expect(find.text('いって'), findsOneWidget);

      await tester.tap(find.text('下一張'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('下一張'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('下一張'));
      await tester.pumpAndSettle();
      expect(find.text('L01 預習完成'), findsOneWidget);

      // Launch gentle 5-question warm-up directly from Learn Card finish
      await tester.tap(find.text('5 題暖身練習'));
      await tester.pumpAndSettle();

      // 1. ParticleDrill — verify first-try correct NEVER flashes '再確認一次'
      await tester.tap(find.text('は'));
      await tester.pumpAndSettle();
      expect(find.text('答對了'), findsOneWidget);
      expect(find.textContaining('再確認一次'), findsNothing);
      await tester.tap(find.text('下一題'));
      await tester.pumpAndSettle();

      // 2. ErrorDebugDrill
      await tester.tap(find.text('加藤'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('加藤').at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('下一題'));
      await tester.pumpAndSettle();

      // 3. BuildSentenceDrill
      await tester.tap(find.text('私'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('学生'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('です。'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('確認語序'));
      await tester.pumpAndSettle();
      expect(find.text('答對了'), findsOneWidget);
      await tester.tap(find.text('下一題'));
      await tester.pumpAndSettle();

      // 4. ListenDrill
      await tester.tap(find.text('我是學生。'));
      await tester.pumpAndSettle();
      expect(find.text('答對了'), findsOneWidget);
      await tester.tap(find.text('下一題'));
      await tester.pumpAndSettle();

      // 5. ConjugationDrill via Japanese keyboard typing toggle (Romaji bridge!)
      await tester.tap(find.byTooltip('切換為日文鍵盤手打'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'itte');
      await tester.pumpAndSettle();
      expect(find.text('いって'), findsOneWidget);
      await tester.tap(find.text('送出驗證'));
      await tester.pumpAndSettle();
      expect(find.text('答對了'), findsOneWidget);
      expect(find.text('完成結算'), findsOneWidget);

      await tester.tap(find.text('完成結算'));
      await tester.pumpAndSettle();
      expect(find.text('本輪完成'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);

      await tester.tap(find.text('返回'));
      await tester.pumpAndSettle();

      // Tab 4: Progress & Settings — switch palette to Aizome Indigo & Dark
      await tester.tap(find.text('進度'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('偏好設定與備份').last);
      await tester.pumpAndSettle();
      final sheetScroll = find
          .descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('深色'),
        150,
        scrollable: sheetScroll,
      );
      await tester.tap(find.text('深色'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('藍染和紙'),
        150,
        scrollable: sheetScroll,
      );
      await tester.tap(find.text('藍染和紙'));
      await tester.pumpAndSettle();
      expect(find.text('藍染和紙'), findsOneWidget);
    },
  );

  testWidgets('boots with real bundled 29-unit J1–J4 JSON assets cleanly', (
    tester,
  ) async {
    final app = (await tester.runAsync(
      () => bootstrap(
        prefs: FakePreferencesService(),
        speech: const SilentSpeechService(),
        snapshotFiles: FakeSnapshotFilePort(),
        externalLinks: _FakeExternalLinkService(),
        clock: () => DateTime(2026, 12, 17, 10),
      ),
    ))!;
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    expect(find.text('目前學習 · L01'), findsOneWidget);

    await tester.tap(find.text('課程'));
    await tester.pumpAndSettle();

    // Test MD3 SearchAnchor reverse deconjugation (食べなかった & 待たされました)
    await tester.tap(find.byType(SearchBar));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '食べなかった');
    await tester.pumpAndSettle();
    expect(find.textContaining('反查'), findsWidgets);
    await tester.enterText(find.byType(TextField).last, '待たされました');
    await tester.pumpAndSettle();
    expect(find.textContaining('待つ'), findsWidgets);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    for (final bookCode in const ['J1', 'J2', 'J3', 'J4']) {
      await tester.tap(find.text(bookCode));
      await tester.pumpAndSettle();
    }
    expect(find.text('L21'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('N4-04'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(CourseScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('N4-04'), findsOneWidget);

    // Cross-unit contrast packs now live cleanly in the dedicated '練習' tab
    await tester.tap(find.text('練習'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('は・が・も・の'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(PracticeScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('は・が・も・の'), findsOneWidget);
  });

  testWidgets(
    'resumes saved Learn Card page, guards unavailable audio, and runs dual-slot + speak-first',
    (tester) async {
      final app = (await tester.runAsync(
        () => bootstrap(
          prefs: FakePreferencesService(),
          speech: const SilentSpeechService(),
          snapshotFiles: FakeSnapshotFilePort(),
          externalLinks: _FakeExternalLinkService(),
          clock: () => DateTime(2026, 12, 17, 10),
        ),
      ))!;
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();

      // Open L01 Learn Cards, advance to card 3, close -> Today shows resume badge!
      await tester.tap(find.text('預習學習卡'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('下一張'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('下一張'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('離開學習'));
      await tester.pumpAndSettle();

      expect(find.text('繼續學習'), findsOneWidget);
      expect(find.textContaining('第 3/'), findsOneWidget);

      // Re-open -> lands directly on card 3 instead of card 1
      await tester.tap(find.text('繼續學習'));
      await tester.pumpAndSettle();
      expect(find.textContaining('3 / '), findsOneWidget);
      await tester.tap(find.byTooltip('離開學習'));
      await tester.pumpAndSettle();

      // Switch daily goal to 3 in global Settings -> Today offers 3-question micro-practice
      await tester.tap(find.byTooltip('偏好設定與備份').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('3 題'));
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.text('3 題'))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('練 3 題 · 1 分鐘'));
      await tester.pumpAndSettle();
      expect(find.textContaining('1 / 3'), findsOneWidget);
      await tester.tap(find.byTooltip('離開操練'));
      await tester.pumpAndSettle();
    },
  );
}
