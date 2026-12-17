// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/data/services/snapshot_file_port.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/ui/drill/drill_screen.dart';
import 'package:kotonoha/ui/mastery/mastery_viewmodel.dart';
import 'package:kotonoha/ui/mastery/settings_sheet.dart';
import 'package:kotonoha/ui/sprint/sprint_setup_sheet.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/widgets/washi_scaffold.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Mastery (弱點診斷) tab: J1–J4 coverage, category radar, conjugation matrix,
/// mistake notebook, and settings/backup entry.
class MasteryScreen extends StatefulWidget {
  const MasteryScreen({super.key, this.clock});

  final DateTime Function()? clock;

  @override
  State<MasteryScreen> createState() => _MasteryScreenState();
}

class _MasteryScreenState extends State<MasteryScreen> {
  late final MasteryViewModel _vm;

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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);

    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final diag = _vm.diagnostics;
        final mistakes = _vm.unresolvedMistakeItems;

        return EditorialColumn(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
            children: [
              Row(
                children: [
                  Text(
                    '學習進度',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: '設定與備份',
                    onPressed: () =>
                        unawaited(SettingsSheet.show(context, masteryVm: _vm)),
                    icon: const Icon(Icons.tune_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'J1–J4 課程覆蓋進度',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (final cov in diag.bookCoverages)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    '${cov.book.order} · ${cov.book.levelTag}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: scheme.primary,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '已納入 ${cov.studyingUnits + cov.completedUnits}/${cov.totalUnits} 課 · 熟練文法 ${cov.masteredGrammarPoints}/${cov.totalGrammarPoints}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: cov.activeRatio,
                                  minHeight: 6,
                                  backgroundColor: palette.hairline,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '五大文法面向正確率',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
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
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '活用形態弱點矩陣',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () =>
                                unawaited(SprintSetupSheet.show(context)),
                            child: const Text('去衝刺'),
                          ),
                        ],
                      ),
                      if (diag.conjugationCells.isEmpty)
                        Text(
                          '完成幾輪「活用衝刺」後，這裡會自動列出各詞類 × 形態的正確率。',
                          style: TextStyle(
                            fontSize: 13,
                            color: scheme.onSurfaceVariant,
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
                    ],
                  ),
                ),
              ),
              if (diag.pitfallStats.isNotEmpty) ...[
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '台灣學習者常錯原因診斷',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '系統追蹤你答錯的陷阱標籤，答對後會自動消退。',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 10),
                        for (final p in diag.pitfallStats.take(5))
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            leading: Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: palette.errorSoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '${p.missCount}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: palette.errorTone,
                                ),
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
                                    Navigator.of(context)
                                        .push(DrillScreen.route(plan)),
                                  );
                                }
                              },
                              child: const Text('練 3 題'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              if (diag.weakPoints.isNotEmpty) ...[
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '最常失分文法點',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 10),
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
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.play_circle_outline_rounded,
                              ),
                              onPressed: () {
                                final plan = _vm.buildWeakGrammarSession(
                                  wp.point,
                                );
                                if (plan.items.isNotEmpty) {
                                  unawaited(
                                    Navigator.of(context)
                                        .push(DrillScreen.route(plan)),
                                  );
                                }
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Text(
                            '錯題本（${mistakes.length}）',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                          const Spacer(),
                          if (mistakes.isNotEmpty)
                            FilledButton.tonal(
                              onPressed: () {
                                final plan = _vm.buildMistakeSession();
                                if (plan.items.isNotEmpty) {
                                  unawaited(
                                    Navigator.of(context)
                                        .push(DrillScreen.route(plan)),
                                  );
                                }
                              },
                              child: const Text('一鍵重練'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (mistakes.isEmpty)
                        Text(
                          '目前沒有待清空的錯題。刷題時答錯的句子會自動收錄於此，直到你重新答對為止。',
                          style: TextStyle(
                            fontSize: 13,
                            color: scheme.onSurfaceVariant,
                            height: 1.45,
                          ),
                        )
                      else
                        for (final item in mistakes.take(8))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: palette.hairline),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.ttsText,
                                    style: KotonohaTheme.jpTextStyle(
                                      context,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      height: 1.3,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.explanationZh,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        acc == null ? '$label · 尚無資料' : '$label · ${(acc * 100).round()}%',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}
