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

/// Swipeable lesson walkthrough with rich grammar explanations, per-point
/// furigana examples, Taiwan-learner tips, and live conjugation lab.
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
    // Showcase all 4 sound changes + the super-exception 行く -> 行って + Ichidan/Kuru.
    'j3-l14': [
      'v-iku',
      'v-kaku',
      'v-isogu',
      'v-nomu',
      'v-matsu',
      'v-taberu',
      'v-kuru',
    ],
    // Showcase every high-frequency ない exception: 買う->買わない, ある->ない, 来る->こない, する->しない.
    'j3-l17': ['v-kau', 'v-aru', 'v-kuru', 'v-suru', 'v-kaku', 'v-taberu'],
    'j3-l19': ['v-iku', 'v-nomu', 'v-oyogu', 'v-kaku', 'v-taberu', 'v-kuru'],
    'j3-l20': ['v-taberu', 'v-kau', 'v-iku', 'v-aru', 'v-kuru', 'v-suru'],
    'j4-n4-01': ['v-iku', 'v-kaku', 'v-taberu', 'v-miru', 'v-kuru', 'v-suru'],
    'j4-n4-02': ['v-matsu', 'v-kaku', 'v-nomu', 'v-taberu', 'v-kuru', 'v-suru'],
  };

  late final PageController _pageController;
  late final SpeechService _speech;
  late final StudyProgressRepository _progressRepo;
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
        // Reset saved bookmark to 0 once the learner completes the final card.
        pageIndex: isLast ? 0 : pageIndex,
        now: DateTime.now(),
        markActivity: pageIndex >= 1,
      ),
    );
  }

  @override
  void dispose() {
    unawaited(_speech.stop());
    _pageController.dispose();
    super.dispose();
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
                    '${i + 1}',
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

    // Prioritize curated showcase & exception verbs for key conjugation units.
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
      _OverviewCard(unit: unit),
      for (final gp in unit.grammarPoints)
        _GrammarPointCard(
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
      _ExamplesCard(
        examples: unit.skeleton.examples,
        speed: speed,
        isSpeaking: _isSpeaking,
        onSpeak: (jp) => unawaited(_speak(jp)),
        onToggleSpeed: () => unawaited(_toggleSpeed()),
      ),
      _PitfallsCard(pitfalls: unit.skeleton.pitfalls),
      _FinishLearnCard(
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

    return WashiBackdrop(
      child: Scaffold(
        body: SafeArea(
          child: EditorialColumn(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 16, 4),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                        tooltip: '離開學習',
                      ),
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${unit.code} 學習卡',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          unit.titleZh,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => _showCardDirectory(pageTitles, safeIndex),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${safeIndex + 1} / ${pages.length}',
                                style: TextStyle(
                                  fontSize: 12,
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
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        begin: 0,
                        end: (safeIndex + 1) / pages.length,
                      ),
                      duration: const Duration(milliseconds: 240),
                      builder: (context, v, _) => LinearProgressIndicator(
                        value: v,
                        minHeight: 4,
                        backgroundColor: palette.hairline,
                      ),
                    ),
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
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                      child: pages[i],
                    ),
                  ),
                ),
                if (!isLast)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
                    child: Row(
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
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({required this.unit});

  final LessonUnit unit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '這一課要學什麼？',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              unit.titleJp,
              style: KotonohaTheme.jpTextStyle(
                context,
                fontSize: 28,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              unit.coreQuestionZh,
              style: TextStyle(
                fontSize: 16,
                height: 1.6,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: palette.hairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    unit.skeleton.summaryZh,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.6,
                      color: scheme.onSurface,
                    ),
                  ),
                  if (unit.skeleton.formulas.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    for (final f in unit.skeleton.formulas)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Text(
                          '• $f',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant,
                            height: 1.45,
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
    );
  }
}

class _GrammarPointCard extends StatelessWidget {
  const _GrammarPointCard({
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
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: palette.particleSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    point.category.labelZh,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: palette.particleTone,
                    ),
                  ),
                ),
                const Spacer(),
                if (point.examples.isNotEmpty)
                  SpeakPillButton(
                    onPlay: () => onSpeak(point.examples.first.jp),
                    speed: speed,
                    onToggleSpeed: onToggleSpeed,
                    isPlaying: isSpeaking,
                    label: '聽例句',
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              point.pattern,
              style: KotonohaTheme.jpTextStyle(
                context,
                fontSize: 25,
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
                color: scheme.onSurface,
                height: 1.4,
              ),
            ),
            // Example-first layout: hear & see one live Japanese sentence before formulas.
            if (point.examples.isNotEmpty) ...[
              const SizedBox(height: 14),
              _ExampleTile(
                example: point.examples.first,
                isPrimary: true,
                onSpeak: onSpeak,
              ),
            ],
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: palette.hairline),
              ),
              child: Text(
                point.formula,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
            ),
            if (point.tipZh.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: palette.warningSoft.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: palette.warningTone.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.tips_and_updates_outlined,
                      size: 18,
                      color: palette.warningTone,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        point.tipZh,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (point.nuanceZh.isNotEmpty || point.examples.length > 1) ...[
              const SizedBox(height: 10),
              Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(top: 4),
                  title: Text(
                    '展開語感解說與更多例句',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                  children: [
                    if (point.nuanceZh.isNotEmpty) ...[
                      Text(
                        point.nuanceZh,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.65,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    for (final ex in point.examples.skip(1))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _ExampleTile(
                          example: ex,
                          isPrimary: false,
                          onSpeak: onSpeak,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ExampleTile extends StatelessWidget {
  const _ExampleTile({
    required this.example,
    required this.isPrimary,
    required this.onSpeak,
  });

  final SkeletonExample example;
  final bool isPrimary;
  final ValueChanged<String> onSpeak;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    return Material(
      color: isPrimary
          ? scheme.primaryContainer.withValues(alpha: 0.25)
          : scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => onSpeak(example.jp),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isPrimary
                  ? scheme.primary.withValues(alpha: 0.35)
                  : palette.hairline,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FuriganaText(example.jp, fontSize: isPrimary ? 21 : 18),
                    const SizedBox(height: 6),
                    Text(
                      example.zh,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: isPrimary
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: scheme.onSurface,
                      ),
                    ),
                    if (example.noteZh.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        example.noteZh,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                          height: 1.4,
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
    );
  }
}

class _ExamplesCard extends StatelessWidget {
  const _ExamplesCard({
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
                  fontSize: 16,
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
        const SizedBox(height: 6),
        Text(
          '點擊任一句子即可反覆聽發音',
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        for (final ex in examples)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: InkWell(
                onTap: () => onSpeak(ex.jp),
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FuriganaText(ex.jp, fontSize: 21),
                      const SizedBox(height: 8),
                      Text(
                        ex.zh,
                        style: TextStyle(
                          fontSize: 15,
                          color: scheme.onSurface,
                          height: 1.4,
                        ),
                      ),
                      if (ex.noteZh.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: palette.hairline),
                          ),
                          child: Text(
                            ex.noteZh,
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _PitfallsCard extends StatelessWidget {
  const _PitfallsCard({required this.pitfalls});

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
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '常見誤用與自然說法對照。',
          style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 14),
        for (final pit in pitfalls)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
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
                            pit.wrong,
                            fontSize: 17,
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
                            pit.right,
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: palette.successTone,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      pit.reasonZh,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.55,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _FinishLearnCard extends StatelessWidget {
  const _FinishLearnCard({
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: palette.komorebiSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.auto_stories_rounded,
                  color: palette.komorebi,
                  size: 28,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '${unit.code} 預習完成',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '要順手做 5 題暖身，或先回首頁？',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.55,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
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
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                if (status == UnitStatus.unstudied) onMarkStudying();
                onDone();
              },
              child: const Text('標記學習中並返回'),
            ),
          ],
        ),
      ),
    );
  }
}
