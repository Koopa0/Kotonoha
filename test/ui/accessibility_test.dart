// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/data/services/asset_curriculum_loader.dart';
import 'package:kotonoha/data/services/external_link_service.dart';
import 'package:kotonoha/data/services/speech_service.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/domain/models/drill_item.dart';
import 'package:kotonoha/domain/models/drill_session.dart';
import 'package:kotonoha/ui/drill/drill_screen.dart';
import 'package:kotonoha/ui/learn/lesson_learn_screen.dart';
import 'package:kotonoha/ui/practice/particle_space_lab_screen.dart';
import 'package:kotonoha/ui/practice/time_date_lab_screen.dart';
import 'package:kotonoha/ui/search/command_palette_dialog.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/widgets/furigana_text.dart';
import 'package:kotonoha/ui/widgets/speak_pill_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/fake_preferences_service.dart';

class _QuietSpeech implements SpeechService {
  @override
  int get generation => 0;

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

class _NoopLinks implements ExternalLinkService {
  @override
  Future<bool> openExternal(String url) async => true;
}

Future<Widget> _wrapApp(
  Widget child, {
  Brightness brightness = Brightness.light,
  Size size = const Size(412, 915),
  bool disableAnimations = false,
}) async {
  final prefs = FakePreferencesService();
  final settings = await LocalSettingsRepository.load(prefs);
  final progress = await LocalStudyProgressRepository.load(
    prefs,
    now: DateTime(2026, 12, 19),
  );
  final curriculum = LocalCurriculumRepository(
    const CurriculumBundle(books: [], units: [], lexicon: []),
  );
  final theme = brightness == Brightness.dark
      ? KotonohaTheme.dark()
      : KotonohaTheme.light();

  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SettingsRepository>.value(value: settings),
      ChangeNotifierProvider<StudyProgressRepository>.value(value: progress),
      Provider<CurriculumRepository>.value(value: curriculum),
      Provider<SpeechService>.value(value: _QuietSpeech()),
      Provider<ExternalLinkService>.value(value: _NoopLinks()),
    ],
    child: MaterialApp(
      theme: theme,
      home: MediaQuery(
        data: MediaQueryData(size: size, disableAnimations: disableAnimations),
        child: Scaffold(body: child),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'FuriganaText hides ruby from semantics and speaks blanks cleanly',
    (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        await _wrapApp(
          const FuriganaText(
            '私[わたし] ___ 学生[がくせい]です。',
            visibility: FuriganaVisibility.tapToReveal,
            highlightBlank: true,
          ),
        ),
      );

      final tree = tester.getSemantics(find.byType(FuriganaText));
      final flattened = tree.toStringDeep();
      expect(flattened.contains('わたし'), isFalse);
      expect(flattened.contains('がくせい'), isFalse);
      expect(flattened.contains('私'), isTrue);

      // Non-interactive mode collapses into one spoken label with 空格 instead of ___.
      await tester.pumpWidget(
        await _wrapApp(
          const FuriganaText(
            '私[わたし] ___ 学生[がくせい]です。',
            visibility: FuriganaVisibility.tapToReveal,
            allowTapToReveal: false,
            highlightBlank: true,
          ),
        ),
      );
      final collapsed = tester.getSemantics(find.byType(FuriganaText));
      expect(collapsed.label, contains('空格'));
      expect(collapsed.label, isNot(contains('___')));
      handle.dispose();
    },
  );

  testWidgets(
    'TimeDateLabScreen renders 12:30 at 412px without horizontal overflow',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(await _wrapApp(const TimeDateLabScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('12'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.textContaining('30分'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('30分'));
      await tester.pumpAndSettle();

      expect(find.textContaining('じゅうにじ'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'DrillScreen long kana options render without clipping and pass contrast',
    (tester) async {
      final handle = tester.ensureSemantics();
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const plan = DrillSessionPlan(
        kind: SessionKind.unitPractice,
        title: 'L12',
        subtitle: '1 題',
        items: [
          ParticleDrill(
            id: 'd-long',
            unitId: 'j3-l12',
            grammarPointId: 'gp-l12',
            promptZh: '昨天不熱鬧。',
            sentenceTemplate: '昨日[きのう]は ___。',
            fullSentence: '昨日[きのう]は にぎやかじゃありませんでした。',
            options: [
              'にぎやかじゃありませんでした',
              'にぎやかくなかったです',
              'にぎやかじゃありません',
              'にぎやかでした',
            ],
            correctIndex: 0,
            explanationZh: 'な形容詞過去否定用「じゃありませんでした」。',
            ttsText: '昨日はにぎやかじゃありませんでした。',
          ),
        ],
      );

      await tester.pumpWidget(await _wrapApp(const DrillScreen(plan: plan)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    },
  );

  testWidgets(
    'ParticleSpaceLabScreen dark mode quiz highlights pass guidelines',
    (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        await _wrapApp(
          const ParticleSpaceLabScreen(),
          brightness: Brightness.dark,
          size: const Size(840, 900),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('遮住助詞測驗'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('で'));
      await tester.pumpAndSettle();

      expect(find.textContaining('答對了'), findsOneWidget);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    },
  );

  testWidgets(
    'CommandPaletteDialog quick queries scroll and Esc closes cleanly',
    (tester) async {
      await tester.pumpWidget(
        await _wrapApp(CommandPaletteDialog(onSelectUnit: (_) {})),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'LessonLearnScreen turns pages cleanly when disableAnimations is true',
    (tester) async {
      const unit = LessonUnit(
        id: 'j1-l01',
        bookId: 'j1',
        order: 1,
        code: 'L01',
        titleJp: '〜は〜です',
        titleZh: '名詞句與自我介紹',
        coreQuestionZh: '怎麼介紹自己是誰？',
        notebookUrl: 'https://example.com',
        unlockedForms: [],
        skeleton: SkeletonCard(
          summaryZh: '主題助詞は加上丁寧斷定です。',
          formulas: ['N1 は N2 です'],
          examples: [SkeletonExample(jp: '私[わたし]は 学生[がくせい]です。', zh: '我是學生。')],
          pitfalls: [],
        ),
        grammarPoints: [
          GrammarPoint(
            id: 'gp-1',
            unitId: 'j1-l01',
            pattern: 'AはBです',
            meaningZh: 'A是B',
            formula: 'N1 は N2 です',
            category: GrammarCategory.particle,
            nuanceZh: '「は」標示主題。',
            tipZh: '發音唸作 wa。',
            examples: [SkeletonExample(jp: '私[わたし]は 学生[がくせい]です。', zh: '我是學生。')],
          ),
        ],
        drills: [],
      );

      await tester.pumpWidget(
        await _wrapApp(
          const LessonLearnScreen(unit: unit),
          disableAnimations: true,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('下一張'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('上一張'), findsOneWidget);

      await tester.tap(find.text('上一張'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Semantics replacement buttons preserve tap action', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var played = false;
    var toggled = false;
    await tester.pumpWidget(
      await _wrapApp(
        Column(
          children: [
            SpeakPillButton(
              onPlay: () => played = true,
              speed: SpeechSpeed.normal,
              onToggleSpeed: () => toggled = true,
            ),
            const FuriganaText(
              '私[わたし]は学生[がくせい]です。',
              visibility: FuriganaVisibility.tapToReveal,
            ),
          ],
        ),
      ),
    );

    final playFinder = find.semantics.byLabel('聽發音');
    final speedFinder = find.semantics.byLabel('目前常速，切換慢速');
    final kanjiFinder = find.semantics.byLabel('私');

    expect(
      tester
          .getSemantics(find.bySemanticsLabel('聽發音'))
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isTrue,
    );
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('目前常速，切換慢速'))
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isTrue,
    );
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('私'))
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isTrue,
    );

    tester.semantics.performAction(playFinder, SemanticsAction.tap);
    tester.semantics.performAction(speedFinder, SemanticsAction.tap);
    tester.semantics.performAction(kanjiFinder, SemanticsAction.tap);
    await tester.pumpAndSettle();

    expect(played, isTrue);
    expect(toggled, isTrue);
    expect(tester.getSemantics(find.bySemanticsLabel('私（わたし）')), isNotNull);
    handle.dispose();
  });
}
