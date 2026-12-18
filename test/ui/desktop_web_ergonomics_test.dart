// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/data/services/asset_curriculum_loader.dart';
import 'package:kotonoha/data/services/external_link_service.dart';
import 'package:kotonoha/data/services/speech_service.dart';
import 'package:kotonoha/domain/models/conjugation.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/domain/models/drill_item.dart';
import 'package:kotonoha/domain/models/drill_session.dart';
import 'package:kotonoha/main.dart';
import 'package:kotonoha/ui/course/course_screen.dart';
import 'package:kotonoha/ui/course/unit_detail_sheet.dart';
import 'package:kotonoha/ui/drill/drill_screen.dart';
import 'package:kotonoha/ui/drill/session_summary_screen.dart';
import 'package:kotonoha/ui/learn/lesson_learn_screen.dart';
import 'package:kotonoha/ui/navigation/kotonoha_location.dart';
import 'package:kotonoha/ui/practice/particle_space_lab_screen.dart';
import 'package:kotonoha/ui/practice/practice_screen.dart';
import 'package:kotonoha/ui/practice/time_date_lab_screen.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/fake_preferences_service.dart';
import '../services/fake_snapshot_file_port.dart';

class _RecordingSpeechService implements SpeechService {
  final List<String> spoken = [];
  int _generation = 0;

  @override
  int get generation => _generation;

  @override
  Future<SpeechPlaybackResult> play(String text) async {
    _generation++;
    spoken.add(text);
    return SpeechPlaybackResult.played;
  }

  @override
  Future<void> setRate(double rate) async {}

  @override
  Future<void> speak(String text) async {
    await play(text);
  }

  @override
  Future<void> stop({int? generation}) async {}
}

class _NoopLinks implements ExternalLinkService {
  @override
  Future<bool> openExternal(String url) async => true;
}

const _sampleUnit = LessonUnit(
  id: 'j1-l01',
  bookId: 'j1',
  order: 1,
  code: 'L01',
  titleJp: '〜は〜です',
  titleZh: '名詞句與自我介紹',
  coreQuestionZh: '名詞句怎麼構成？',
  notebookUrl: 'https://notebook.google.com/notebook/nb1',
  unlockedForms: [],
  grammarPoints: [
    GrammarPoint(
      id: 'gp-1',
      unitId: 'j1-l01',
      pattern: 'AはBです',
      meaningZh: 'A是B',
      formula: 'N1 は N2 です',
      category: GrammarCategory.particle,
      nuanceZh: '「は」用來標示句子的主題。',
      tipZh: '助詞「は」發音唸作 wa。',
      examples: [SkeletonExample(jp: '私[わたし]は 学生[がくせい]です。', zh: '我是學生。')],
    ),
  ],
  skeleton: SkeletonCard(
    summaryZh: '主題助詞は加上丁寧斷定です。',
    formulas: ['N1 は N2 です'],
    examples: [SkeletonExample(jp: '私[わたし]は 学生[がくせい]です。', zh: '我是學生。')],
    pitfalls: [
      PitfallNote(wrong: '私は加藤さんです。', right: '私は加藤です。', reasonZh: '不可對自己加さん。'),
    ],
  ),
  drills: [
    ParticleDrill(
      id: 'd-part',
      unitId: 'j1-l01',
      grammarPointId: 'gp-1',
      promptZh: '我是學生。',
      sentenceTemplate: '私[わたし] ___ 学生[がくせい]です。',
      fullSentence: '私[わたし]は 学生[がくせい]です。',
      options: ['は', 'が', 'を', 'に'],
      correctIndex: 0,
      explanationZh: '主題標記用「は」。',
      ttsText: '私は学生です。',
    ),
  ],
);

class _FakeLoader implements CurriculumLoader {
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
      units: [_sampleUnit],
      lexicon: [],
    );
  }
}

Future<void> _setSurfaceSize(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Future<Widget> _wrapScreen({
  required Widget child,
  required SpeechService speech,
}) async {
  final prefs = FakePreferencesService();
  final curriculum = await LocalCurriculumRepository.load(_FakeLoader());
  final settings = await LocalSettingsRepository.load(prefs);
  final progress = await LocalStudyProgressRepository.load(prefs);

  return MultiProvider(
    providers: [
      Provider<CurriculumRepository>.value(value: curriculum),
      ChangeNotifierProvider<SettingsRepository>.value(value: settings),
      ChangeNotifierProvider<StudyProgressRepository>.value(value: progress),
      Provider<SpeechService>.value(value: speech),
      Provider<ExternalLinkService>.value(value: _NoopLinks()),
    ],
    child: MaterialApp(theme: KotonohaTheme.light(), home: child),
  );
}

void main() {
  testWidgets(
    'AppShell uses NavigationRail on desktop/web widths and switches tabs',
    (tester) async {
      await _setSurfaceSize(tester, const Size(1280, 800));
      final app = await bootstrap(
        prefs: FakePreferencesService(),
        curriculumLoader: _FakeLoader(),
        speech: const SilentSpeechService(),
        externalLinks: _NoopLinks(),
        snapshotFiles: FakeSnapshotFilePort(),
        clock: () => DateTime(2026, 4, 15, 10),
      );

      await tester.pumpWidget(app);
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('言の葉'), findsOneWidget);
      expect(find.text('快速練習'), findsOneWidget);
      expect(find.text('搜尋・反查'), findsOneWidget);

      await tester.tap(find.text('課程'));
      await tester.pumpAndSettle();
      expect(find.byType(CourseScreen), findsOneWidget);
      // Master-Detail split inspector is embedded live on desktop widths.
      expect(find.byType(UnitDetailContent), findsOneWidget);

      // Navigate to Practice tab, then resize across the 840px breakpoint and
      // verify active tab and state stay intact without remounting.
      await tester.tap(find.text('練習'));
      await tester.pumpAndSettle();
      expect(find.byType(PracticeScreen), findsOneWidget);
      expect(find.text('跨課混淆專練'), findsOneWidget);

      tester.view.physicalSize = const Size(412, 915);
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('跨課混淆專練'), findsOneWidget);

      tester.view.physicalSize = const Size(1280, 800);
      await tester.pumpAndSettle();
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.text('跨課混淆專練'), findsOneWidget);

      // Open global Settings directly from the sidebar (1 click from any tab!).
      await tester.tap(find.text('設定').first);
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('偏好設定與備份'), findsOneWidget);
    },
  );

  test('KotonohaLocation parses and serializes Web hash routes', () {
    expect(
      KotonohaLocation.fromUri(Uri.parse('/')),
      const KotonohaLocation.today(),
    );
    expect(
      KotonohaLocation.fromUri(Uri.parse('/course/l14')),
      const KotonohaLocation(tab: AppTab.course, courseUnitCode: 'L14'),
    );
    expect(
      const KotonohaLocation(
        tab: AppTab.course,
        courseUnitCode: 'L14',
      ).toUri().path,
      '/course/L14',
    );
    expect(
      KotonohaLocation.fromUri(Uri.parse('/practice')).tab,
      AppTab.practice,
    );
    expect(
      KotonohaLocation.fromUri(Uri.parse('/progress')).tab,
      AppTab.progress,
    );
    const percentLoc = KotonohaLocation(
      tab: AppTab.course,
      courseUnitCode: '100%',
    );
    expect(KotonohaLocation.fromUri(percentLoc.toUri()), percentLoc);
  });

  testWidgets('P2 interactive ParticleSpaceLab and TimeDateLab work offline', (
    tester,
  ) async {
    await _setSurfaceSize(tester, const Size(1280, 800));
    final speech = _RecordingSpeechService();

    // 1. Spatial particle lab (に・で・へ・と)
    await tester.pumpWidget(
      await _wrapScreen(child: const ParticleSpaceLabScreen(), speech: speech),
    );
    await tester.pumpAndSettle();
    expect(find.text('に・で・へ・と 空間情境圖解'), findsOneWidget);
    await tester.tap(find.text('遮住助詞測驗'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('で'));
    await tester.pumpAndSettle();
    expect(find.textContaining('答對了'), findsOneWidget);

    // 2. Clock & Calendar sound-change lab
    await tester.pumpWidget(
      await _wrapScreen(child: const TimeDateLabScreen(), speech: speech),
    );
    await tester.pumpAndSettle();
    expect(find.text('時鐘與月曆音變互動盤'), findsOneWidget);
    expect(find.textContaining('よじ'), findsOneWidget);
    await tester.tap(find.text('L05 · 月曆特殊日期'));
    await tester.pumpAndSettle();
    expect(find.text('よっか'), findsOneWidget);
    await tester.tap(find.text('8'));
    await tester.pumpAndSettle();
    expect(find.text('ようか'), findsOneWidget);
    expect(speech.spoken, contains('ようか'));
  });

  testWidgets('AppShell keeps bottom NavigationBar on compact mobile widths', (
    tester,
  ) async {
    await _setSurfaceSize(tester, const Size(412, 915));
    final app = await bootstrap(
      prefs: FakePreferencesService(),
      curriculumLoader: _FakeLoader(),
      speech: const SilentSpeechService(),
      externalLinks: _NoopLinks(),
      snapshotFiles: FakeSnapshotFilePort(),
      clock: () => DateTime(2026, 4, 15, 10),
    );

    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets(
    'DrillScreen supports 1-4 selection, R audio replay, and Enter advance on desktop',
    (tester) async {
      await _setSurfaceSize(tester, const Size(1280, 800));
      final speech = _RecordingSpeechService();
      final plan = DrillSessionPlan(
        kind: SessionKind.unitPractice,
        title: 'L01 暖身',
        subtitle: '名詞句與自我介紹',
        items: _sampleUnit.drills,
      );

      await tester.pumpWidget(
        await _wrapScreen(
          child: DrillScreen(plan: plan),
          speech: speech,
        ),
      );
      await tester.pumpAndSettle();

      // Wide viewport shows shortcut keycaps and hint line.
      expect(find.text('1'), findsOneWidget);
      expect(find.textContaining('1–4 選擇'), findsOneWidget);

      // Press R to hear the current item.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyR);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyR);
      await tester.pumpAndSettle();
      expect(speech.spoken, hasLength(1));

      // Press 1 to pick the first (correct) option.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.digit1);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.digit1);
      await tester.pumpAndSettle();
      expect(find.text('答對了'), findsOneWidget);

      // Press Enter to finish and navigate to summary.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(SessionSummaryScreen), findsOneWidget);
    },
  );

  testWidgets(
    'DrillScreen ignores number/R shortcuts while typing in KanaTypingField',
    (tester) async {
      await _setSurfaceSize(tester, const Size(1280, 800));
      final speech = _RecordingSpeechService();

      const conj = ConjugationDrill(
        id: 'd-conj',
        unitId: 'j1-l01',
        grammarPointId: 'gp-1',
        promptZh: '請轉換為「て形」',
        ttsText: 'かいて',
        baseWritten: '書く',
        baseReading: 'かく',
        meaningZh: '寫',
        wordClass: WordClass.godan,
        targetForm: ConjugationForm.te,
        options: [
          ConjugationOption(
            written: '書いて',
            reading: 'かいて',
            stem: '書',
            inflection: 'いて',
          ),
          ConjugationOption(
            written: '書って',
            reading: 'かって',
            stem: '書',
            inflection: 'って',
          ),
        ],
        correctIndex: 0,
        acceptedInputs: ['書いて', 'かいて'],
        explanationZh: 'く 結尾音便為 いて。',
      );

      await tester.pumpWidget(
        await _wrapScreen(
          speech: speech,
          child: const DrillScreen(
            plan: DrillSessionPlan(
              kind: SessionKind.unitPractice,
              title: '活用測試',
              subtitle: 'て形',
              items: [conj],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to typing mode and focus the TextField.
      await tester.tap(find.byTooltip('切換為日文鍵盤手打'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();

      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyR);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyR);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.digit1);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.digit1);
      await tester.pumpAndSettle();

      // Neither TTS replay nor option reveal should have been hijacked.
      expect(speech.spoken, isEmpty);
      expect(find.text('答對了'), findsNothing);
    },
  );

  testWidgets('LessonLearnScreen supports arrow keys and Space to speak', (
    tester,
  ) async {
    await _setSurfaceSize(tester, const Size(1280, 800));
    final speech = _RecordingSpeechService();

    await tester.pumpWidget(
      await _wrapScreen(
        speech: speech,
        child: const LessonLearnScreen(unit: _sampleUnit),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 / 5'), findsOneWidget);
    expect(find.textContaining('← → 翻頁'), findsOneWidget);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('2 / 5'), findsOneWidget);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(speech.spoken, contains('私は 学生です。'));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(find.text('1 / 5'), findsOneWidget);
  });
}
