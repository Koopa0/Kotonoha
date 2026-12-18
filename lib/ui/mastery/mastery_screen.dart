// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/data/services/snapshot_file_port.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/domain/use_cases/daily_session_composer.dart';
import 'package:kotonoha/ui/drill/drill_screen.dart';
import 'package:kotonoha/ui/mastery/mastery_viewmodel.dart';
import 'package:kotonoha/ui/mastery/settings_sheet.dart';
import 'package:kotonoha/ui/sprint/sprint_setup_sheet.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/widgets/adaptive_modal.dart';
import 'package:kotonoha/ui/widgets/washi_scaffold.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Adaptive 3-stage Progress ledger: warm welcoming empty state for new
/// learners, actionable "strong vs review next" focus once practicing, and
/// complete J1–J4 coverage + conjugation + hesitation breakdown.
class MasteryScreen extends StatefulWidget {
  const MasteryScreen({
    super.key,
    this.onJumpToPractice,
    this.onOpenSearch,
    this.clock,
  });

  final VoidCallback? onJumpToPractice;
  final VoidCallback? onOpenSearch;
  final DateTime Function()? clock;

  @override
  State<MasteryScreen> createState() => _MasteryScreenState();
}

class _MasteryScreenState extends State<MasteryScreen> {
  late final MasteryViewModel _vm;
  bool _expandEmptyLedger = false;

  @override
  void initState() {
    super.initState();
    _vm = MasteryViewModel(
      curriculum: context.read<CurriculumRepository>(),
      progress: context.read<StudyProgressRepository>(),
      settings: context.read<SettingsRepository>(),
      files: context.read<SnapshotFilePort>(),
      clock: widget.clock,
    );
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  void _startFirstMicroPractice() {
    final curriculum = context.read<CurriculumRepository>();
    final progress = context.read<StudyProgressRepository>().progress;
    final quiet = context.read<SettingsRepository>().settings.quietMode;
    final unit = curriculum.units.firstOrNull;
    if (unit == null) return;
    final plan = DailySessionComposer.composeUnitWarmup(
      unit: unit,
      progress: progress,
      now: (widget.clock ?? DateTime.now)(),
      count: 3,
      excludeListening: quiet,
      allowRequeue: false,
    );
    if (plan.items.isEmpty) return;
    unawaited(Navigator.of(context).push(DrillScreen.route(plan)));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final isStudio = MediaQuery.sizeOf(context).width >= 920;
    final isDesktop = isDesktopLayout(context);
    final progress = context.watch<StudyProgressRepository>().progress;

    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final diag = _vm.diagnostics;
        final mistakes = _vm.unresolvedMistakeItems;
        final hasAnyHistory =
            progress.mastery.isNotEmpty ||
            diag.conjugationCells.isNotEmpty ||
            progress.dailyActivity.isNotEmpty;

        final header = Row(
          children: [
            Text(
              '學習進度',
              style: TextStyle(
                fontSize: isStudio ? 24 : 21,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: scheme.onSurface,
              ),
            ),
            const Spacer(),
            if (!isDesktop && widget.onOpenSearch != null)
              IconButton(
                tooltip: '搜尋課程・文法・變形',
                onPressed: widget.onOpenSearch,
                icon: const Icon(Icons.search_rounded, size: 21),
              ),
            Tooltip(
              message: '偏好設定與備份',
              child: TextButton.icon(
                onPressed: () =>
                    unawaited(SettingsSheet.show(context, masteryVm: _vm)),
                icon: const Icon(Icons.settings_outlined, size: 18),
                label: const Text('設定'),
              ),
            ),
          ],
        );

        final coverageAndAxes = <Widget>[
          const _SectionHeader('J1–J4 課程覆蓋'),
          const SizedBox(height: 12),
          for (final cov in diag.bookCoverages)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '${cov.book.order} · ${cov.book.levelTag}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '已納入 ${cov.studyingUnits + cov.completedUnits}/${cov.totalUnits} 課 · 熟練 ${cov.masteredGrammarPoints}/${cov.totalGrammarPoints}',
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: cov.activeRatio,
                      minHeight: 3.5,
                      backgroundColor: palette.hairline,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Divider(color: palette.hairline),
          const SizedBox(height: 18),
          const _SectionHeader('五大文法面向'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final cat in GrammarCategory.values)
                _CategoryPill(
                  label: cat.labelZh,
                  accuracy: diag.categoryAccuracy[cat],
                  palette: palette,
                ),
            ],
          ),
          const SizedBox(height: 22),
          Divider(color: palette.hairline),
          const SizedBox(height: 14),
          Row(
            children: [
              const _SectionHeader('活用形態分布'),
              const Spacer(),
              TextButton(
                onPressed: () => unawaited(SprintSetupSheet.show(context)),
                child: const Text('去衝刺 →'),
              ),
            ],
          ),
          if (diag.conjugationCells.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: Text(
                '完成幾輪「動詞活用」後，這裡會列出各詞類 × 形態的熟悉度。',
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final cell in diag.conjugationCells.take(12))
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: cell.accuracy < 0.75
                          ? palette.errorSoft
                          : palette.successSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${cell.wordClass.shortLabelZh}·${cell.form.shortLabelZh} ${(cell.accuracy * 100).round()}%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: cell.accuracy < 0.75
                            ? palette.errorTone
                            : palette.successTone,
                      ),
                    ),
                  ),
              ],
            ),
        ];

        final diagnosticsAndMistakes = <Widget>[
          if (diag.pitfallStats.isNotEmpty) ...[
            const _SectionHeader('常錯原因筆記'),
            const SizedBox(height: 8),
            for (final p in diag.pitfallStats.take(5))
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: Text(
                  '×${p.missCount}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: palette.warningTone,
                  ),
                ),
                title: Text(
                  p.labelZh,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                trailing: TextButton(
                  onPressed: () {
                    final plan = _vm.buildPitfallSession(p);
                    if (plan.items.isNotEmpty) {
                      unawaited(
                        Navigator.of(context).push(DrillScreen.route(plan)),
                      );
                    } else {
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text('目前為安靜模式，這組練習只含聽力題。關閉安靜模式即可開始。'),
                          ),
                        );
                    }
                  },
                  child: const Text('練 3 題'),
                ),
              ),
            const SizedBox(height: 16),
            Divider(color: palette.hairline),
            const SizedBox(height: 16),
          ],
          if (diag.weakPoints.isNotEmpty) ...[
            const _SectionHeader('值得再看一次的文法'),
            const SizedBox(height: 8),
            for (final wp in diag.weakPoints)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(
                  '${wp.unit.code} · ${wp.point.pattern}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  '${wp.point.meaningZh}（正確率 ${(wp.accuracy * 100).round()}%）',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                trailing: TextButton(
                  onPressed: () {
                    final plan = _vm.buildWeakGrammarSession(wp.point);
                    if (plan.items.isNotEmpty) {
                      unawaited(
                        Navigator.of(context).push(DrillScreen.route(plan)),
                      );
                    }
                  },
                  child: const Text('練習'),
                ),
              ),
            const SizedBox(height: 16),
            Divider(color: palette.hairline),
            const SizedBox(height: 14),
          ],
          Row(
            children: [
              _SectionHeader('猶豫筆記（${mistakes.length}）'),
              const Spacer(),
              if (mistakes.isNotEmpty)
                TextButton(
                  onPressed: () {
                    final plan = _vm.buildMistakeSession();
                    if (plan.items.isNotEmpty) {
                      unawaited(
                        Navigator.of(context).push(DrillScreen.route(plan)),
                      );
                    } else {
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text('目前為安靜模式，待溫習清單只含聽力題。關閉安靜模式即可開始。'),
                          ),
                        );
                    }
                  },
                  child: const Text('一鍵溫習 →'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (mistakes.isEmpty)
            Text(
              '目前沒有待溫習的句子。練習中猶豫或答錯的句子會收在這裡，重新答對後自動移出。',
              style: TextStyle(
                fontSize: 13,
                color: scheme.onSurfaceVariant,
                height: 1.5,
              ),
            )
          else
            for (var i = 0; i < mistakes.take(8).length; i++) ...[
              if (i > 0) Divider(color: palette.hairline),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: SelectionArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mistakes[i].ttsText,
                        style: KotonohaTheme.jpTextStyle(
                          context,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        mistakes[i].explanationZh,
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
            ],
        ];

        // Warm welcoming Stage-1 state when no attempts have been logged yet.
        if (!hasAnyHistory) {
          return EditorialColumn(
            maxWidth: isStudio ? 920 : 600,
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                isStudio ? 36 : 20,
                isStudio ? 26 : 16,
                isStudio ? 36 : 20,
                40,
              ),
              children: [
                header,
                const SizedBox(height: 20),
                Container(
                  padding: EdgeInsets.all(isStudio ? 28 : 22),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: palette.hairline, width: 0.9),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '從第一輪練習開始累積',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '完成 3 題小練習後，這裡會自動整理你最近比較順手的文法、容易猶豫的句子，以及動詞音便的弱點診斷，幫你決定下一步該練什麼。',
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.6,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          FilledButton.icon(
                            onPressed: _startFirstMicroPractice,
                            icon: const Icon(
                              Icons.play_arrow_rounded,
                              size: 19,
                            ),
                            label: const Text('開始 3 題微練習'),
                          ),
                          if (widget.onJumpToPractice != null)
                            OutlinedButton(
                              onPressed: widget.onJumpToPractice,
                              child: const Text('探索練習項目'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                InkWell(
                  onTap: () =>
                      setState(() => _expandEmptyLedger = !_expandEmptyLedger),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 4,
                    ),
                    child: Row(
                      children: [
                        Text(
                          _expandEmptyLedger
                              ? '收合 J1–J4 完整統計'
                              : '查看 J1–J4 完整學習統計',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: scheme.primary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          _expandEmptyLedger
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                          size: 18,
                          color: scheme.primary,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_expandEmptyLedger) ...[
                  const SizedBox(height: 12),
                  _LedgerSurface(children: coverageAndAxes),
                ],
              ],
            ),
          );
        }

        if (isStudio) {
          return EditorialColumn(
            maxWidth: 1160,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(36, 26, 36, 40),
              children: [
                header,
                const SizedBox(height: 18),
                Divider(color: palette.hairline, height: 1),
                const SizedBox(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: _LedgerSurface(children: coverageAndAxes),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      flex: 5,
                      child: _LedgerSurface(children: diagnosticsAndMistakes),
                    ),
                  ],
                ),
              ],
            ),
          );
        }

        return EditorialColumn(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
            children: [
              header,
              const SizedBox(height: 16),
              ...diagnosticsAndMistakes,
              const SizedBox(height: 22),
              Divider(color: palette.hairline),
              const SizedBox(height: 18),
              ...coverageAndAxes,
            ],
          ),
        );
      },
    );
  }
}

class _LedgerSurface extends StatelessWidget {
  const _LedgerSurface({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.hairline, width: 0.9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({
    required this.label,
    required this.accuracy,
    required this.palette,
  });

  final String label;
  final double? accuracy;
  final KotonohaPalette palette;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final acc = accuracy;
    final bg = acc == null
        ? scheme.surfaceContainerHigh
        : (acc >= 0.8 ? palette.successSoft : palette.warningSoft);
    final fg = acc == null
        ? scheme.onSurfaceVariant
        : (acc >= 0.8 ? palette.successTone : palette.warningTone);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        acc == null ? '$label · —' : '$label · ${(acc * 100).round()}%',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}
