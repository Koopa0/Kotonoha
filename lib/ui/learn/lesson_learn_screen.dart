// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/data/services/external_link_service.dart';
import 'package:kotonoha/data/services/speech_playback_scope.dart';
import 'package:kotonoha/data/services/speech_service.dart';
import 'package:kotonoha/domain/conjugation/furigana_parser.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/domain/use_cases/daily_session_composer.dart';
import 'package:kotonoha/ui/drill/drill_screen.dart';
import 'package:kotonoha/ui/learn/interactive_conjugation_lab.dart';
import 'package:kotonoha/ui/learn/lesson_examples_page.dart';
import 'package:kotonoha/ui/learn/lesson_grammar_page.dart';
import 'package:kotonoha/ui/learn/lesson_lab_builder.dart';
import 'package:kotonoha/ui/learn/lesson_summary_pages.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/widgets/focus_utils.dart';
import 'package:kotonoha/ui/widgets/top_progress_rule.dart';
import 'package:kotonoha/ui/widgets/washi_scaffold.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Editorial book-page lesson walkthrough: zero card-in-card clutter,
/// example-first Japanese typography, bespoke margin-note disclosure, and
/// embedded live conjugation lab + sound-change matrix.
class LessonLearnScreen extends StatefulWidget {
  const LessonLearnScreen({
    required this.unit,
    super.key,
    this.initialGrammarPointId,
  });

  final LessonUnit unit;

  /// Optional jump target (e.g. from Course SearchAnchor) directly onto a card.
  final String? initialGrammarPointId;

  static Route<void> route(LessonUnit unit, {String? initialGrammarPointId}) =>
      MaterialPageRoute<void>(
        builder: (_) => LessonLearnScreen(
          unit: unit,
          initialGrammarPointId: initialGrammarPointId,
        ),
      );

  @override
  State<LessonLearnScreen> createState() => _LessonLearnScreenState();
}

class _LessonLearnScreenState extends State<LessonLearnScreen> {
  late final PageController _pageController;
  late final SpeechPlaybackScope _speechScope;
  late final StudyProgressRepository _progressRepo;
  final FocusNode _keyboardFocusNode = FocusNode(debugLabel: 'learn-keyboard');
  int _pageIndex = 0;
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    _progressRepo = context.read<StudyProgressRepository>();
    var startPage = 0;
    if (widget.initialGrammarPointId != null) {
      final gpIdx = widget.unit.grammarPoints.indexWhere(
        (g) => g.id == widget.initialGrammarPointId,
      );
      if (gpIdx >= 0) {
        startPage = 1 + gpIdx;
      }
    } else {
      startPage =
          _progressRepo.progress.learnCardPositions[widget.unit.id] ?? 0;
    }
    final maxPage =
        _estimatedPageCount(context.read<CurriculumRepository>()) - 1;
    startPage = startPage.clamp(0, maxPage < 0 ? 0 : maxPage);
    _pageIndex = startPage;
    _pageController = PageController(initialPage: startPage);
    _speechScope = SpeechPlaybackScope(context.read<SpeechService>());
  }

  int _estimatedPageCount(CurriculumRepository curriculum) {
    final hasLab = buildLessonLabData(widget.unit, curriculum) != null;
    return 1 + widget.unit.grammarPoints.length + (hasLab ? 1 : 0) + 3;
  }

  void _recordPage(int pageIndex, int totalPages) {
    final isLast = pageIndex >= totalPages - 1;
    unawaited(
      _progressRepo.recordLearnProgress(
        unitId: widget.unit.id,
        pageIndex: isLast ? 0 : pageIndex,
        now: DateTime.now(),
        markActivity: pageIndex >= 1,
      ),
    );
  }

  @override
  void dispose() {
    unawaited(_speechScope.dispose());
    _keyboardFocusNode.dispose();
    _pageController.dispose();
    super.dispose();
  }

  String? _primarySpeakTextForPage(int safeIndex, bool hasLab) {
    if (safeIndex == 0) return widget.unit.titleJp;
    final gpIndex = safeIndex - 1;
    if (gpIndex >= 0 && gpIndex < widget.unit.grammarPoints.length) {
      final gp = widget.unit.grammarPoints[gpIndex];
      return gp.examples.isNotEmpty ? gp.examples.first.jp : gp.pattern;
    }
    final examplesIndex =
        1 + widget.unit.grammarPoints.length + (hasLab ? 1 : 0);
    if (safeIndex == examplesIndex &&
        widget.unit.skeleton.examples.isNotEmpty) {
      return widget.unit.skeleton.examples.first.jp;
    }
    return null;
  }

  KeyEventResult _handleKeyEvent(
    KeyEvent event, {
    required int totalPages,
    required int safeIndex,
    required bool hasLab,
  }) {
    if (event is! KeyDownEvent || isTextFieldFocused()) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.pageDown) {
      _goNext(totalPages);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.pageUp) {
      _goPrev();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space) {
      final text = _primarySpeakTextForPage(safeIndex, hasLab);
      if (text != null) {
        unawaited(_speak(text));
        return KeyEventResult.handled;
      }
    }
    if (key == LogicalKeyboardKey.escape) {
      Navigator.of(context).pop();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _speak(String textOrMarkup) async {
    final settings = context.read<SettingsRepository>().settings;
    await _speechScope.play(
      FuriganaParser.stripToWritten(textOrMarkup),
      rate: settings.speechSpeed.ttsRate,
      onStateChanged: (speaking, _) {
        if (mounted) {
          setState(() => _isSpeaking = speaking);
        }
      },
    );
  }

  Future<void> _toggleSpeed() async {
    final repo = context.read<SettingsRepository>();
    final next = repo.settings.speechSpeed == SpeechSpeed.normal
        ? SpeechSpeed.slow
        : SpeechSpeed.normal;
    await repo.update(repo.settings.copyWith(speechSpeed: next));
  }

  void _goNext(int totalPages) {
    HapticFeedback.selectionClick();
    if (_pageIndex < totalPages - 1) {
      final target = _pageIndex + 1;
      if (MediaQuery.disableAnimationsOf(context)) {
        _pageController.jumpToPage(target);
      } else {
        unawaited(
          _pageController.animateToPage(
            target,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
          ),
        );
      }
    }
  }

  void _goPrev() {
    if (_pageIndex > 0) {
      final target = _pageIndex - 1;
      if (MediaQuery.disableAnimationsOf(context)) {
        _pageController.jumpToPage(target);
      } else {
        unawaited(
          _pageController.animateToPage(
            target,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
          ),
        );
      }
    }
  }

  void _launchWarmup({required int count}) {
    final quiet = context.read<SettingsRepository>().settings.quietMode;
    final plan = DailySessionComposer.composeUnitWarmup(
      unit: widget.unit,
      progress: context.read<StudyProgressRepository>().progress,
      now: DateTime.now(),
      count: count,
      excludeListening: quiet,
    );
    unawaited(Navigator.of(context).pushReplacement(DrillScreen.route(plan)));
  }

  void _showCardDirectory(List<String> titles, int currentIndex) {
    HapticFeedback.selectionClick();
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        builder: (sheetCtx) {
          final scheme = Theme.of(sheetCtx).colorScheme;
          return SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                  child: Text(
                    '本課卡片目錄',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: titles.length,
                    itemBuilder: (_, i) {
                      final active = i == currentIndex;
                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        selected: active,
                        selectedTileColor: scheme.primaryContainer.withValues(
                          alpha: 0.45,
                        ),
                        leading: Text(
                          (i + 1).toString().padLeft(2, '0'),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: active
                                ? scheme.primary
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                        title: Text(titles[i]),
                        onTap: () {
                          Navigator.of(sheetCtx).pop();
                          if (MediaQuery.disableAnimationsOf(context)) {
                            _pageController.jumpToPage(i);
                          } else {
                            unawaited(
                              _pageController.animateToPage(
                                i,
                                duration: const Duration(milliseconds: 260),
                                curve: Curves.easeOutCubic,
                              ),
                            );
                          }
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final curriculum = context.read<CurriculumRepository>();
    final speed = context.watch<SettingsRepository>().settings.speechSpeed;
    final progressRepo = context.watch<StudyProgressRepository>();
    final unit = widget.unit;
    final labData = buildLessonLabData(unit, curriculum);

    final pageTitles = <String>[
      '本課總覽',
      for (final gp in unit.grammarPoints) gp.pattern,
      if (labData != null) '互動活用實驗台',
      '例句跟讀',
      '常踩的坑對照',
      '預習完成',
    ];

    final pages = <Widget>[
      LessonOverviewPage(unit: unit),
      for (final gp in unit.grammarPoints)
        LessonGrammarPage(
          point: gp,
          speed: speed,
          isSpeaking: _isSpeaking,
          onSpeak: (jp) => unawaited(_speak(jp)),
          onToggleSpeed: () => unawaited(_toggleSpeed()),
        ),
      if (labData != null)
        InteractiveConjugationLab(
          entries: labData.$1,
          forms: labData.$2,
          speed: speed,
          isSpeaking: _isSpeaking,
          onSpeak: (text) => unawaited(_speak(text)),
          onToggleSpeed: () => unawaited(_toggleSpeed()),
        ),
      LessonExamplesPage(
        examples: unit.skeleton.examples,
        speed: speed,
        isSpeaking: _isSpeaking,
        onSpeak: (jp) => unawaited(_speak(jp)),
        onToggleSpeed: () => unawaited(_toggleSpeed()),
      ),
      LessonPitfallsPage(pitfalls: unit.skeleton.pitfalls),
      LessonFinishPage(
        unit: unit,
        status: progressRepo.progress.statusOf(unit.id),
        onMarkStudying: () => unawaited(
          progressRepo.setUnitStatus(
            unit.id,
            UnitStatus.studying,
            DateTime.now(),
          ),
        ),
        onStartWarmup: () => _launchWarmup(count: 5),
        onOpenNotebook: () => unawaited(
          context.read<ExternalLinkService>().openExternal(unit.notebookUrl),
        ),
        onDone: () => Navigator.of(context).pop(),
      ),
    ];

    final safeIndex = _pageIndex.clamp(0, pages.length - 1);
    final isLast = safeIndex >= pages.length - 1;
    final isWide = MediaQuery.sizeOf(context).width >= 840;

    return Focus(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: (_, event) => _handleKeyEvent(
        event,
        totalPages: pages.length,
        safeIndex: safeIndex,
        hasLab: labData != null,
      ),
      child: WashiBackdrop(
        child: Scaffold(
          body: SafeArea(
            child: EditorialColumn(
              maxWidth: isWide ? 780 : 600,
              child: Column(
                children: [
                  TopProgressRule(
                    progress: (safeIndex + 1) / pages.length,
                    duration: const Duration(milliseconds: 240),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 6, 16, 4),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded, size: 21),
                          tooltip: '離開學習',
                        ),
                        Text(
                          unit.code,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: scheme.primary,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Container(
                            width: 1,
                            height: 12,
                            color: palette.hairline,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            unit.titleZh,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Semantics(
                          button: true,
                          label:
                              '開啟本課卡片目錄，目前第 ${safeIndex + 1} 張，共 ${pages.length} 張',
                          onTap: () =>
                              _showCardDirectory(pageTitles, safeIndex),
                          excludeSemantics: true,
                          child: InkWell(
                            onTap: () =>
                                _showCardDirectory(pageTitles, safeIndex),
                            borderRadius: BorderRadius.circular(8),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 44),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '${safeIndex + 1} / ${pages.length}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    Icon(
                                      Icons.expand_more_rounded,
                                      size: 16,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: pages.length,
                      onPageChanged: (i) {
                        setState(() => _pageIndex = i);
                        _recordPage(i, pages.length);
                      },
                      itemBuilder: (_, i) => SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
                        child: SelectionArea(child: pages[i]),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: palette.hairline, width: 0.8),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            if (safeIndex > 0) ...[
                              OutlinedButton(
                                onPressed: _goPrev,
                                child: const Text('上一張'),
                              ),
                              if (!isLast) const SizedBox(width: 12),
                            ],
                            if (!isLast)
                              Expanded(
                                child: FilledButton(
                                  onPressed: () => _goNext(pages.length),
                                  child: const Text('下一張'),
                                ),
                              ),
                          ],
                        ),
                        if (isWide) ...[
                          const SizedBox(height: 8),
                          Text(
                            '← → 翻頁  ·  Space 朗讀  ·  Esc 返回',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
