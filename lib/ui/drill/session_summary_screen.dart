// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/domain/models/drill_session.dart';
import 'package:kotonoha/ui/drill/drill_screen.dart';
import 'package:kotonoha/ui/learn/lesson_learn_screen.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/widgets/washi_scaffold.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Calm komorebi-accented closing screen shown at the end of any drill session.
class SessionSummaryScreen extends StatelessWidget {
  const SessionSummaryScreen({
    required this.summary,
    required this.plan,
    super.key,
  });

  final SessionSummary summary;
  final DrillSessionPlan plan;

  static Route<void> route({
    required SessionSummary summary,
    required DrillSessionPlan plan,
  }) {
    return MaterialPageRoute<void>(
      builder: (_) => SessionSummaryScreen(summary: summary, plan: plan),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final pct = (summary.accuracy * 100).round();
    final missedItems = plan.items
        .where((item) => summary.missedItemIds.contains(item.id))
        .toList(growable: false);
    final curriculum = context.read<CurriculumRepository>();
    final progressRepo = context.read<StudyProgressRepository>();
    LessonUnit? currentUnit;
    LessonUnit? nextUnit;
    if (plan.kind == SessionKind.unitPractice &&
        plan.items.isNotEmpty &&
        summary.accuracy >= 0.8) {
      currentUnit = curriculum.unitById(plan.items.first.unitId);
      if (currentUnit != null) {
        final idx = curriculum.units.indexWhere((u) => u.id == currentUnit!.id);
        if (idx >= 0 && idx + 1 < curriculum.units.length) {
          final candidate = curriculum.units[idx + 1];
          if (progressRepo.progress.statusOf(candidate.id) ==
              UnitStatus.unstudied) {
            nextUnit = candidate;
          }
        }
      }
    }

    return WashiBackdrop(
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 48).clamp(
                    0.0,
                    double.infinity,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 12),
                        Center(
                          child: Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              color: palette.komorebiSoft,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: palette.komorebi.withValues(alpha: 0.6),
                                width: 1.5,
                              ),
                            ),
                            child: Icon(
                              Icons.eco_rounded,
                              color: palette.komorebi,
                              size: 32,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          '本輪完成',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          summary.totalCount == 0 && summary.unscoredCount > 0
                              ? '${summary.title} · 已完成 ${summary.unscoredCount} 題（未播音不計分）'
                              : missedItems.isEmpty
                              ? '${summary.title} · 全部一次答對，語感越來越穩了'
                              : '${summary.title} · 猶豫的句子已收進複習清單',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 20,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _Metric(
                                  value: summary.totalCount == 0
                                      ? '—'
                                      : '$pct%',
                                  label: '首次答對率',
                                  valueColor: summary.totalCount == 0
                                      ? scheme.onSurfaceVariant
                                      : (pct >= 80
                                            ? palette.successTone
                                            : palette.warningTone),
                                ),
                                _Metric(
                                  value:
                                      '${summary.firstTryCorrectCount}/${summary.totalCount}',
                                  label: '答對題數',
                                  valueColor: scheme.onSurface,
                                ),
                                _Metric(
                                  value: '${summary.requeuedCount}',
                                  label: '再次溫習',
                                  valueColor: scheme.primary,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (missedItems.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          Text(
                            '收錄至複習清單（${missedItems.length} 題）',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 10),
                          for (var i = 0; i < missedItems.length; i++) ...[
                            if (i > 0) const SizedBox(height: 8),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      missedItems[i].ttsText,
                                      style: KotonohaTheme.jpTextStyle(
                                        context,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w600,
                                        height: 1.3,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      missedItems[i].explanationZh,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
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
                        ],
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (missedItems.isNotEmpty) ...[
                            OutlinedButton(
                              onPressed: () {
                                final retryPlan = DrillSessionPlan(
                                  kind: SessionKind.mistakeReview,
                                  title: '本輪錯題再練',
                                  subtitle: '${missedItems.length} 題強化',
                                  items: missedItems,
                                );
                                unawaited(
                                  Navigator.of(context).pushReplacement(
                                    DrillScreen.route(retryPlan),
                                  ),
                                );
                              },
                              child: const Text('馬上重練本輪錯題'),
                            ),
                            const SizedBox(height: 10),
                          ],
                          if (nextUnit != null && currentUnit != null) ...[
                            FilledButton.icon(
                              onPressed: () {
                                final now = DateTime.now();
                                unawaited(
                                  progressRepo.setUnitStatus(
                                    currentUnit!.id,
                                    UnitStatus.completed,
                                    now,
                                  ),
                                );
                                unawaited(
                                  progressRepo.setUnitStatus(
                                    nextUnit!.id,
                                    UnitStatus.studying,
                                    now,
                                  ),
                                );
                                unawaited(
                                  Navigator.of(context).pushReplacement(
                                    LessonLearnScreen.route(nextUnit),
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.arrow_forward_rounded,
                                size: 20,
                              ),
                              label: Text(
                                '進到下一課：${nextUnit.code} ${nextUnit.titleJp}',
                              ),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text('返回'),
                            ),
                          ] else
                            FilledButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text('返回'),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.value,
    required this.label,
    required this.valueColor,
  });

  final String value;
  final String label;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
