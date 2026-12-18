// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/data/services/external_link_service.dart';
import 'package:kotonoha/data/services/speech_service.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/domain/models/conjugation.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/domain/use_cases/daily_session_composer.dart';
import 'package:kotonoha/ui/course/course_viewmodel.dart';
import 'package:kotonoha/ui/course/unit_detail_sheet.dart';
import 'package:kotonoha/ui/drill/drill_screen.dart';
import 'package:kotonoha/ui/learn/interactive_conjugation_lab.dart';
import 'package:kotonoha/ui/learn/lesson_learn_screen.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/widgets/washi_scaffold.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Course tab displaying the clean J1–J4 roadmap alongside a dedicated
/// cross-unit contrast segment (`專練`) and live offline reverse search.
class CourseScreen extends StatefulWidget {
  const CourseScreen({super.key});

  @override
  State<CourseScreen> createState() => _CourseScreenState();
}

class _CourseScreenState extends State<CourseScreen> {
  static const String _packsSegmentId = '_packs';

  static const List<String> _quickQueries = [
    'て形',
    '食べなかった',
    '待たされました',
    'ない形',
    'は',
    'あげます',
    '食べる',
    '敬語',
  ];

  late final CourseViewModel _vm;
  late final SearchController _searchController;
  bool _showingPacks = false;

  @override
  void initState() {
    super.initState();
    _vm = CourseViewModel(
      curriculum: context.read<CurriculumRepository>(),
      progress: context.read<StudyProgressRepository>(),
      settings: context.read<SettingsRepository>(),
    );
    _searchController = SearchController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _vm.dispose();
    super.dispose();
  }

  void _openLexiconPreview(LexiconEntry entry, {ConjugationForm? initialForm}) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) =>
            _QuickConjugationSheet(entry: entry, initialForm: initialForm),
      ),
    );
  }

  void _launchConfusionPack(ConfusionPackSpec pack) {
    HapticFeedback.selectionClick();
    final plan = _vm.buildConfusionPackPlan(pack);
    if (plan.items.isEmpty) return;
    unawaited(Navigator.of(context).push(DrillScreen.route(plan)));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final links = context.read<ExternalLinkService>();

    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final book = _vm.selectedBook;
        final units = _vm.unitsInSelectedBook;
        final selectedSegment = _showingPacks
            ? _packsSegmentId
            : _vm.selectedBookId;

        return EditorialColumn(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 16, 22, 12),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Text(
                            '課程路線',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                              color: scheme.onSurface,
                            ),
                          ),
                          const Spacer(),
                          if (!_showingPacks && book != null)
                            IconButton(
                              tooltip: '開啟此冊 NotebookLM',
                              onPressed: () => unawaited(
                                links.openExternal(book.notebookUrl),
                              ),
                              icon: Icon(
                                Icons.open_in_new_rounded,
                                size: 19,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SearchAnchor.bar(
                        searchController: _searchController,
                        barHintText: '搜尋課別、文法或動詞變形',
                        barElevation: const WidgetStatePropertyAll<double>(0),
                        barBackgroundColor: WidgetStatePropertyAll<Color>(
                          scheme.surfaceContainer,
                        ),
                        barSide: WidgetStatePropertyAll<BorderSide>(
                          BorderSide(color: palette.hairline, width: 0.9),
                        ),
                        barShape: WidgetStatePropertyAll<OutlinedBorder>(
                          RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        viewHintText: '輸入文法、原形、變形（如 待たされました）或羅馬拼音',
                        viewElevation: 0,
                        viewBackgroundColor: palette.paper,
                        suggestionsBuilder: (viewContext, controller) {
                          final query = controller.text.trim();
                          if (query.isEmpty) {
                            return [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  16,
                                  20,
                                  8,
                                ),
                                child: Text(
                                  '常用查詢與變形反查',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final q in _quickQueries)
                                      ActionChip(
                                        label: Text(q),
                                        onPressed: () {
                                          HapticFeedback.selectionClick();
                                          controller.text = q;
                                        },
                                      ),
                                  ],
                                ),
                              ),
                            ];
                          }

                          final hits = _vm.search(query);
                          if (hits.isEmpty) {
                            return [
                              Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  '找不到與「$query」相符的課別、文法或動詞。',
                                  style: TextStyle(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ];
                          }

                          return [
                            for (final hit in hits)
                              _buildSearchTile(
                                hit: hit,
                                controller: controller,
                                scheme: scheme,
                                palette: palette,
                              ),
                          ];
                        },
                      ),
                      const SizedBox(height: 14),
                      SegmentedButton<String>(
                        showSelectedIcon: false,
                        segments: [
                          for (final b in _vm.books)
                            ButtonSegment<String>(
                              value: b.id,
                              label: Text(b.order),
                            ),
                          const ButtonSegment<String>(
                            value: _packsSegmentId,
                            label: Text('專練'),
                          ),
                        ],
                        selected: {selectedSegment},
                        onSelectionChanged: (sel) {
                          HapticFeedback.selectionClick();
                          final pick = sel.first;
                          if (pick == _packsSegmentId) {
                            setState(() => _showingPacks = true);
                          } else {
                            setState(() => _showingPacks = false);
                            _vm.selectBook(pick);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      if (_showingPacks)
                        Text(
                          '跨課對照專練 · 將容易混淆的助詞、條件與語態放在同一輪辨析',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: scheme.onSurfaceVariant,
                            height: 1.45,
                          ),
                        )
                      else if (book != null)
                        Text(
                          '${book.title} · ${book.subtitle}',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: scheme.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (_showingPacks)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(22, 4, 22, 32),
                  sliver: SliverList.separated(
                    itemCount: DailySessionComposer.confusionPacks.length,
                    separatorBuilder: (_, _) =>
                        Divider(color: palette.hairline),
                    itemBuilder: (_, i) {
                      final pack = DailySessionComposer.confusionPacks[i];
                      return _ConfusionPackRow(
                        index: i + 1,
                        pack: pack,
                        onTap: () => _launchConfusionPack(pack),
                      );
                    },
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(22, 4, 22, 32),
                  sliver: SliverList.separated(
                    itemCount: units.length,
                    separatorBuilder: (_, _) =>
                        Divider(color: palette.hairline),
                    itemBuilder: (context, i) {
                      final unit = units[i];
                      final status = _vm.statusOf(unit.id);
                      final mastery = _vm.masteryRatioOf(unit);
                      return _EditorialUnitRow(
                        unit: unit,
                        status: status,
                        mastery: mastery,
                        palette: palette,
                        onTap: () => unawaited(
                          UnitDetailSheet.show(context, unit: unit),
                        ),
                        onCycleStatus: () =>
                            unawaited(_vm.cycleUnitStatus(unit.id)),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSearchTile({
    required CourseSearchHit hit,
    required SearchController controller,
    required ColorScheme scheme,
    required KotonohaPalette palette,
  }) {
    switch (hit) {
      case UnitSearchHit(:final unit):
        return ListTile(
          leading: Text(
            unit.code,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: scheme.primary,
            ),
          ),
          title: Text(
            unit.titleJp,
            style: KotonohaTheme.jpTextStyle(
              context,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(unit.titleZh),
          trailing: const Icon(Icons.chevron_right_rounded, size: 18),
          onTap: () {
            controller.closeView('');
            FocusManager.instance.primaryFocus?.unfocus();
            unawaited(UnitDetailSheet.show(context, unit: unit));
          },
        );
      case GrammarSearchHit(:final unit, :final point):
        return ListTile(
          leading: Icon(
            Icons.auto_stories_outlined,
            size: 19,
            color: palette.particleTone,
          ),
          title: Text(
            point.pattern,
            style: KotonohaTheme.jpTextStyle(
              context,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text('${unit.code} · ${point.meaningZh}'),
          trailing: const Text('學習卡', style: TextStyle(fontSize: 12)),
          onTap: () {
            controller.closeView('');
            FocusManager.instance.primaryFocus?.unfocus();
            unawaited(
              Navigator.of(context).push(
                LessonLearnScreen.route(unit, initialGrammarPointId: point.id),
              ),
            );
          },
        );
      case ReverseLexiconSearchHit(:final match):
        return ListTile(
          leading: Icon(
            Icons.history_edu_rounded,
            size: 19,
            color: palette.inflectionAccent,
          ),
          title: Text(
            '${match.matchedSurface}  ←  ${match.entry.written}（${match.entry.reading}）',
            style: KotonohaTheme.jpTextStyle(
              context,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            '反查命中 · ${match.formLabelZh} · ${match.entry.meaningZh}',
          ),
          trailing: const Text('活用表', style: TextStyle(fontSize: 12)),
          onTap: () {
            controller.closeView('');
            FocusManager.instance.primaryFocus?.unfocus();
            _openLexiconPreview(match.entry, initialForm: match.form);
          },
        );
      case LexiconSearchHit(:final entry):
        return ListTile(
          leading: Icon(
            Icons.bolt_rounded,
            size: 19,
            color: palette.inflectionAccent,
          ),
          title: Text(
            '${entry.written}（${entry.reading}）',
            style: KotonohaTheme.jpTextStyle(
              context,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text('${entry.wordClass.labelZh} · ${entry.meaningZh}'),
          trailing: const Text('活用表', style: TextStyle(fontSize: 12)),
          onTap: () {
            controller.closeView('');
            FocusManager.instance.primaryFocus?.unfocus();
            _openLexiconPreview(entry);
          },
        );
    }
  }
}

class _ConfusionPackRow extends StatelessWidget {
  const _ConfusionPackRow({
    required this.index,
    required this.pack,
    required this.onTap,
  });

  final int index;
  final ConfusionPackSpec pack;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final numLabel = index.toString().padLeft(2, '0');

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
        child: Row(
          children: [
            SizedBox(
              width: 34,
              child: Text(
                numLabel,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pack.titleZh,
                    style: KotonohaTheme.jpTextStyle(
                      context,
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    pack.subtitleZh,
                    style: TextStyle(
                      fontSize: 13,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '開始 →',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: scheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditorialUnitRow extends StatelessWidget {
  const _EditorialUnitRow({
    required this.unit,
    required this.status,
    required this.mastery,
    required this.palette,
    required this.onTap,
    required this.onCycleStatus,
  });

  final LessonUnit unit;
  final UnitStatus status;
  final double mastery;
  final KotonohaPalette palette;
  final VoidCallback onTap;
  final VoidCallback onCycleStatus;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (statusLabel, statusColor) = switch (status) {
      UnitStatus.unstudied => ('還沒學', scheme.onSurfaceVariant),
      UnitStatus.studying => ('學習中', scheme.primary),
      UnitStatus.completed => ('學過了', palette.successTone),
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 52,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      unit.code,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: status == UnitStatus.studying
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        unit.titleJp,
                        style: KotonohaTheme.jpTextStyle(
                          context,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        unit.titleZh,
                        style: TextStyle(
                          fontSize: 13,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: onCycleStatus,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(left: 52),
              child: Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: mastery,
                        minHeight: 2.5,
                        backgroundColor: palette.hairline,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${unit.drills.length} 題 · ${(mastery * 100).round()}%',
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickConjugationSheet extends StatefulWidget {
  const _QuickConjugationSheet({required this.entry, this.initialForm});

  final LexiconEntry entry;
  final ConjugationForm? initialForm;

  @override
  State<_QuickConjugationSheet> createState() => _QuickConjugationSheetState();
}

class _QuickConjugationSheetState extends State<_QuickConjugationSheet> {
  late final SpeechService _speech;
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    _speech = context.read<SpeechService>();
  }

  @override
  void dispose() {
    unawaited(_speech.stop());
    super.dispose();
  }

  Future<void> _speak(String reading) async {
    final speed = context.read<SettingsRepository>().settings.speechSpeed;
    setState(() => _isSpeaking = true);
    await _speech.setRate(speed.ttsRate);
    await _speech.play(reading);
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

  @override
  Widget build(BuildContext context) {
    final speed = context.watch<SettingsRepository>().settings.speechSpeed;
    final supportedForms = ConjugationForm.values
        .where((f) => f.supportedBy(widget.entry.wordClass))
        .toList(growable: false);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.5,
      maxChildSize: 0.9,
      snap: true,
      snapSizes: const [0.6, 0.72, 0.9],
      builder: (context, scrollController) {
        return SafeArea(
          top: false,
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            children: [
              InteractiveConjugationLab(
                entries: [widget.entry],
                forms: supportedForms,
                initialForm: widget.initialForm,
                speed: speed,
                isSpeaking: _isSpeaking,
                onSpeak: (text) => unawaited(_speak(text)),
                onToggleSpeed: () => unawaited(_toggleSpeed()),
              ),
            ],
          ),
        );
      },
    );
  }
}
