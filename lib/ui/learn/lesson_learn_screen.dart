// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/data/services/external_link_service.dart';
import 'package:kotonoha/data/services/speech_service.dart';
import 'package:kotonoha/domain/conjugation/furigana_parser.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/domain/models/conjugation.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/domain/use_cases/daily_session_composer.dart';
import 'package:kotonoha/ui/drill/drill_screen.dart';
import 'package:kotonoha/ui/learn/interactive_conjugation_lab.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/widgets/furigana_text.dart';
import 'package:kotonoha/ui/widgets/speak_pill_button.dart';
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
  static const Map<String, List<String>> _priorityLabEntriesByUnit = {
    'j3-l14': [
      'v-iku',
      'v-kaku',
      'v-isogu',
      'v-nomu',
      'v-matsu',
      'v-taberu',
      'v-kuru',
    ],
    'j3-l17': ['v-kau', 'v-aru', 'v-kuru', 'v-suru', 'v-kaku', 'v-taberu'],
    'j3-l19': ['v-iku', 'v-nomu', 'v-oyogu', 'v-kaku', 'v-taberu', 'v-kuru'],
    'j3-l20': ['v-taberu', 'v-kau', 'v-iku', 'v-aru', 'v-kuru', 'v-suru'],
    'j4-n4-01': ['v-iku', 'v-kaku', 'v-taberu', 'v-miru', 'v-kuru', 'v-suru'],
    'j4-n4-02': ['v-matsu', 'v-kaku', 'v-nomu', 'v-taberu', 'v-kuru', 'v-suru'],
  };

  late final PageController _pageController;
  late final SpeechService _speech;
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
    _speech = context.read<SpeechService>();
  }

  int _estimatedPageCount(CurriculumRepository curriculum) {
    final hasLab = _buildLabData(curriculum) != null;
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
    unawaited(_speech.stop());
    _keyboardFocusNode.dispose();
    _pageController.dispose();
    super.dispose();
  }

  bool _isTextFieldFocused() {
    final focusContext = FocusManager.instance.primaryFocus?.context;
    if (focusContext == null) return false;
    return focusContext.widget is EditableText ||
        focusContext.findAncestorStateOfType<EditableTextState>() != null;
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
    if (event is! KeyDownEvent || _isTextFieldFocused()) {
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
    setState(() => _isSpeaking = true);
    await _speech.setRate(settings.speechSpeed.ttsRate);
    await _speech.play(FuriganaParser.stripToWritten(textOrMarkup));
    if (mounted) {
      setState(() => _isSpeaking = false);
    }
  }

  Future<void> _toggleSpeed() async {
    final repo = context.read<SettingsRepository>();
    final next = repo.settings.speechSpeed == SpeechSpeed.normal
        ? SpeechSpeed.slow
        : SpeechSpeed.normal;
    await repo.update(repo.settings.copyWith(speechSpeed: next));
    await _speech.setRate(next.ttsRate);
  }

  void _goNext(int totalPages) {
    HapticFeedback.selectionClick();
    if (_pageIndex < totalPages - 1) {
      unawaited(
        _pageController.nextPage(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  void _goPrev() {
    if (_pageIndex > 0) {
      unawaited(
        _pageController.previousPage(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        ),
      );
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
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              itemCount: titles.length,
              itemBuilder: (_, i) {
                final active = i == currentIndex;
                return ListTile(
                  dense: true,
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
                      color: active ? scheme.primary : scheme.onSurfaceVariant,
                    ),
                  ),
                  title: Text(titles[i]),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    unawaited(
                      _pageController.animateToPage(
                        i,
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                      ),
                    );
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }

  (List<LexiconEntry>, List<ConjugationForm>)? _buildLabData(
    CurriculumRepository curriculum,
  ) {
    final unit = widget.unit;
    final forms = <ConjugationForm>[];
    for (final wire in unit.unlockedForms) {
      try {
        forms.add(ConjugationForm.fromWire(wire));
      } catch (_) {}
    }
    if (unit.id == 'j2-l08' || unit.id == 'j3-l12') {
      forms.addAll(const [
        ConjugationForm.masu,
        ConjugationForm.masen,
        ConjugationForm.mashita,
        ConjugationForm.masendeshita,
      ]);
    }
    if (forms.isEmpty) return null;

    final entries = <LexiconEntry>[];
    final seen = <String>{};
    final byId = {for (final e in curriculum.lexicon) e.id: e};

    final priorityIds = _priorityLabEntriesByUnit[unit.id] ?? const [];
    for (final id in priorityIds) {
      final e = byId[id];
      if (e != null &&
          forms.any((f) => f.supportedBy(e.wordClass)) &&
          seen.add(e.id)) {
        entries.add(e);
      }
    }

    for (final e in curriculum.lexicon) {
      if (entries.length >= 6) break;
      if (e.unitId == unit.id &&
          forms.any((f) => f.supportedBy(e.wordClass)) &&
          seen.add(e.id)) {
        entries.add(e);
      }
    }
    if (entries.length < 4) {
      for (final e in curriculum.lexicon) {
        if (e.unitOrder <= unit.order &&
            forms.any((f) => f.supportedBy(e.wordClass)) &&
            seen.add(e.id)) {
          entries.add(e);
          if (entries.length >= 6) break;
        }
      }
    }
    if (entries.isEmpty) return null;
    return (List<LexiconEntry>.unmodifiable(entries), forms);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final curriculum = context.read<CurriculumRepository>();
    final speed = context.watch<SettingsRepository>().settings.speechSpeed;
    final progressRepo = context.watch<StudyProgressRepository>();
    final unit = widget.unit;
    final labData = _buildLabData(curriculum);

    final pageTitles = <String>[
      '本課總覽',
      for (final gp in unit.grammarPoints) gp.pattern,
      if (labData != null) '互動活用實驗台',
      '例句跟讀',
      '常踩的坑對照',
      '預習完成',
    ];

    final pages = <Widget>[
      _OverviewPage(unit: unit),
      for (final gp in unit.grammarPoints)
        _GrammarPointPage(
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
      _ExamplesPage(
        examples: unit.skeleton.examples,
        speed: speed,
        isSpeaking: _isSpeaking,
        onSpeak: (jp) => unawaited(_speak(jp)),
        onToggleSpeed: () => unawaited(_toggleSpeed()),
      ),
      _PitfallsPage(pitfalls: unit.skeleton.pitfalls),
      _FinishLearnPage(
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
                  // Razor-thin top progress ink rule
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      begin: 0,
                      end: (safeIndex + 1) / pages.length,
                    ),
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 240),
                    builder: (context, v, _) => LinearProgressIndicator(
                      value: v,
                      minHeight: 2.5,
                      backgroundColor: palette.hairline.withValues(alpha: 0.6),
                    ),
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
                        InkWell(
                          onTap: () =>
                              _showCardDirectory(pageTitles, safeIndex),
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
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
                  if (!isLast)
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
                                const SizedBox(width: 12),
                              ],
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
                                color: scheme.onSurfaceVariant.withValues(
                                  alpha: 0.72,
                                ),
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

class _OverviewPage extends StatelessWidget {
  const _OverviewPage({required this.unit});

  final LessonUnit unit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '這一課要學什麼？',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
            color: scheme.primary,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          unit.titleJp,
          style: KotonohaTheme.jpTextStyle(
            context,
            fontSize: 34,
            fontWeight: FontWeight.w600,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          unit.coreQuestionZh,
          style: TextStyle(fontSize: 16, height: 1.65, color: scheme.onSurface),
        ),
        const SizedBox(height: 24),
        Divider(color: palette.hairline),
        const SizedBox(height: 20),
        Text(
          unit.skeleton.summaryZh,
          style: TextStyle(
            fontSize: 14.5,
            height: 1.7,
            color: scheme.onSurfaceVariant,
          ),
        ),
        if (unit.skeleton.formulas.isNotEmpty) ...[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.only(left: 14),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: palette.komorebi, width: 2.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final f in unit.skeleton.formulas)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      f,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                        height: 1.45,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _GrammarPointPage extends StatefulWidget {
  const _GrammarPointPage({
    required this.point,
    required this.speed,
    required this.isSpeaking,
    required this.onSpeak,
    required this.onToggleSpeed,
  });

  final GrammarPoint point;
  final SpeechSpeed speed;
  final bool isSpeaking;
  final ValueChanged<String> onSpeak;
  final VoidCallback onToggleSpeed;

  @override
  State<_GrammarPointPage> createState() => _GrammarPointPageState();
}

class _GrammarPointPageState extends State<_GrammarPointPage> {
  bool _notesExpanded = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final point = widget.point;
    final hasExtra = point.nuanceZh.isNotEmpty || point.examples.length > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: palette.particleTone,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 7),
            Text(
              point.category.labelZh,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: palette.particleTone,
              ),
            ),
            const Spacer(),
            if (point.examples.isNotEmpty)
              SpeakPillButton(
                onPlay: () => widget.onSpeak(point.examples.first.jp),
                speed: widget.speed,
                onToggleSpeed: widget.onToggleSpeed,
                isPlaying: widget.isSpeaking,
                label: '聽例句',
              ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          point.pattern,
          style: KotonohaTheme.jpTextStyle(
            context,
            fontSize: 28,
            fontWeight: FontWeight.w600,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          point.meaningZh,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: scheme.onSurfaceVariant,
            height: 1.4,
          ),
        ),
        // Example-first editorial callout: left ink bar, no heavy border box.
        if (point.examples.isNotEmpty) ...[
          const SizedBox(height: 22),
          _EditorialExampleCallout(
            example: point.examples.first,
            accentColor: scheme.primary,
            emphasized: true,
            onSpeak: widget.onSpeak,
          ),
        ],
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            point.formula,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
        ),
        if (point.tipZh.isNotEmpty) ...[
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 2, 4, 2),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: palette.warningTone, width: 2.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '中文母語者容易搞混',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: palette.warningTone,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  point.tipZh,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.6,
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
        if (hasExtra) ...[
          const SizedBox(height: 22),
          Divider(color: palette.hairline),
          InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _notesExpanded = !_notesExpanded);
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Text(
                    '展開語感解說與更多例句',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    _notesExpanded ? Icons.remove_rounded : Icons.add_rounded,
                    size: 18,
                    color: scheme.primary,
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (point.nuanceZh.isNotEmpty) ...[
                    Text(
                      point.nuanceZh,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.7,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  for (final ex in point.examples.skip(1))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _EditorialExampleCallout(
                        example: ex,
                        accentColor: palette.hairline,
                        emphasized: false,
                        onSpeak: widget.onSpeak,
                      ),
                    ),
                ],
              ),
            ),
            crossFadeState: _notesExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 220),
          ),
        ],
      ],
    );
  }
}

class _EditorialExampleCallout extends StatelessWidget {
  const _EditorialExampleCallout({
    required this.example,
    required this.accentColor,
    required this.emphasized,
    required this.onSpeak,
  });

  final SkeletonExample example;
  final Color accentColor;
  final bool emphasized;
  final ValueChanged<String> onSpeak;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Material(
        color: emphasized ? scheme.surfaceContainer : Colors.transparent,
        child: InkWell(
          onTap: () => onSpeak(example.jp),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              14,
              emphasized ? 16 : 6,
              12,
              emphasized ? 16 : 6,
            ),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: accentColor, width: emphasized ? 3 : 2),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FuriganaText(example.jp, fontSize: emphasized ? 22 : 19),
                      const SizedBox(height: 6),
                      Text(
                        example.zh,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: emphasized
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: scheme.onSurface,
                        ),
                      ),
                      if (example.noteZh.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          example.noteZh,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: scheme.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Icon(
                    Icons.volume_up_rounded,
                    size: 18,
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExamplesPage extends StatelessWidget {
  const _ExamplesPage({
    required this.examples,
    required this.speed,
    required this.isSpeaking,
    required this.onSpeak,
    required this.onToggleSpeed,
  });

  final List<SkeletonExample> examples;
  final SpeechSpeed speed;
  final bool isSpeaking;
  final ValueChanged<String> onSpeak;
  final VoidCallback onToggleSpeed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '例句跟讀',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
            SpeakPillButton(
              onPlay: examples.isEmpty
                  ? () {}
                  : () => onSpeak(examples.first.jp),
              speed: speed,
              onToggleSpeed: onToggleSpeed,
              isPlaying: isSpeaking,
              label: '示範',
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '點任一句朗讀，聽完試著跟著覆誦一次',
          style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 18),
        for (var i = 0; i < examples.length; i++) ...[
          if (i > 0) Divider(color: palette.hairline),
          InkWell(
            onTap: () => onSpeak(examples[i].jp),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FuriganaText(examples[i].jp, fontSize: 22),
                        const SizedBox(height: 8),
                        Text(
                          examples[i].zh,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: scheme.onSurface,
                          ),
                        ),
                        if (examples[i].noteZh.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            examples[i].noteZh,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: scheme.onSurfaceVariant,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.volume_up_rounded,
                    size: 18,
                    color: scheme.primary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _PitfallsPage extends StatelessWidget {
  const _PitfallsPage({required this.pitfalls});

  final List<PitfallNote> pitfalls;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '中文母語者最常踩的坑',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '常見誤用與自然日語對照',
          style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 18),
        for (var i = 0; i < pitfalls.length; i++) ...[
          if (i > 0) Divider(color: palette.hairline),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '✗ ',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: palette.errorTone,
                      ),
                    ),
                    Expanded(
                      child: FuriganaText(
                        pitfalls[i].wrong,
                        fontSize: 18,
                        color: palette.errorTone,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '✓ ',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: palette.successTone,
                      ),
                    ),
                    Expanded(
                      child: FuriganaText(
                        pitfalls[i].right,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: palette.successTone,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  pitfalls[i].reasonZh,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.6,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _FinishLearnPage extends StatelessWidget {
  const _FinishLearnPage({
    required this.unit,
    required this.status,
    required this.onMarkStudying,
    required this.onStartWarmup,
    required this.onOpenNotebook,
    required this.onDone,
  });

  final LessonUnit unit;
  final UnitStatus status;
  final VoidCallback onMarkStudying;
  final VoidCallback onStartWarmup;
  final VoidCallback onOpenNotebook;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: palette.komorebiSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.auto_stories_rounded,
                color: palette.komorebi,
                size: 26,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            '${unit.code} 預習完成',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '趁記憶還溫熱，順手做 5 題暖身，或先回首頁休息。',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.55,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 30),
          FilledButton.icon(
            onPressed: () {
              if (status == UnitStatus.unstudied) onMarkStudying();
              onStartWarmup();
            },
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('5 題暖身練習'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: onOpenNotebook,
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
            label: const Text('開啟 NotebookLM 講義'),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () {
              if (status == UnitStatus.unstudied) onMarkStudying();
              onDone();
            },
            child: const Text('標記學習中並返回'),
          ),
        ],
      ),
    );
  }
}
