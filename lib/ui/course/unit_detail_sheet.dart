// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/data/services/external_link_service.dart';
import 'package:kotonoha/data/services/speech_service.dart';
import 'package:kotonoha/domain/conjugation/furigana_parser.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/domain/models/drill_item.dart';
import 'package:kotonoha/domain/models/drill_session.dart';
import 'package:kotonoha/domain/use_cases/daily_session_composer.dart';
import 'package:kotonoha/ui/drill/drill_screen.dart';
import 'package:kotonoha/ui/learn/lesson_learn_screen.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/widgets/adaptive_modal.dart';
import 'package:kotonoha/ui/widgets/furigana_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// 1-page Grammar Skeleton Card, common pitfalls, NotebookLM link, and drill CTA.
class UnitDetailSheet extends StatelessWidget {
  const UnitDetailSheet({required this.unit, super.key});

  final LessonUnit unit;

  static Future<void> show(BuildContext context, {required LessonUnit unit}) {
    return showAdaptiveModal<void>(
      context: context,
      maxWidth: 620,
      maxHeight: 760,
      builder: (_) => UnitDetailSheet(unit: unit),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdaptiveSheetContainer(
      initialChildSize: 0.85,
      maxChildSize: 0.94,
      minChildSize: 0.55,
      snapSizes: const [0.62, 0.85, 0.94],
      builder: (context, scrollController) => ScaffoldMessenger(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: UnitDetailContent(
            unit: unit,
            scrollController: scrollController,
            popBeforeNavigate: true,
          ),
        ),
      ),
    );
  }
}

/// Reusable unit detail inspector used inside both [UnitDetailSheet] modals and
/// the desktop/web Master-Detail split pane on [CourseScreen].
class UnitDetailContent extends StatelessWidget {
  const UnitDetailContent({
    required this.unit,
    super.key,
    this.scrollController,
    this.popBeforeNavigate = false,
  });

  final LessonUnit unit;
  final ScrollController? scrollController;
  final bool popBeforeNavigate;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final progressRepo = context.watch<StudyProgressRepository>();
    final quietMode = context.watch<SettingsRepository>().settings.quietMode;
    final speech = context.read<SpeechService>();
    final links = context.read<ExternalLinkService>();
    final status = progressRepo.progress.statusOf(unit.id);

    return Column(
      children: [
        Expanded(
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      unit.code,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      unit.titleJp,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                unit.coreQuestionZh,
                style: TextStyle(
                  fontSize: 13,
                  color: scheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 14),
              SegmentedButton<UnitStatus>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: UnitStatus.unstudied,
                    label: Text('還沒學'),
                  ),
                  ButtonSegment(value: UnitStatus.studying, label: Text('學習中')),
                  ButtonSegment(
                    value: UnitStatus.completed,
                    label: Text('學過了'),
                  ),
                ],
                selected: {status},
                onSelectionChanged: (sel) {
                  final previous = status;
                  final next = sel.first;
                  unawaited(
                    progressRepo.setUnitStatus(unit.id, next, DateTime.now()),
                  );
                  final label = switch (next) {
                    UnitStatus.unstudied => '還沒學',
                    UnitStatus.studying => '學習中（已設為首頁焦點）',
                    UnitStatus.completed => '學過了',
                  };
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        content: Text('${unit.code} 已更新為「$label」'),
                        action: SnackBarAction(
                          label: '復原',
                          onPressed: () => unawaited(
                            progressRepo.setUnitStatus(
                              unit.id,
                              previous,
                              DateTime.now(),
                            ),
                          ),
                        ),
                      ),
                    );
                },
              ),
              const SizedBox(height: 18),
              const _SectionLabel(label: '核心句型骨架'),
              const SizedBox(height: 8),
              SelectionArea(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.hairline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        unit.skeleton.summaryZh,
                        style: TextStyle(
                          fontSize: 13,
                          color: scheme.onSurface,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final f in unit.skeleton.formulas)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '• ',
                                style: TextStyle(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  f,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: scheme.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const _SectionLabel(label: '代表例句（點喇叭朗讀）'),
              const SizedBox(height: 8),
              for (final ex in unit.skeleton.examples)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: palette.hairline),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FuriganaText(ex.jp, fontSize: 17),
                              const SizedBox(height: 4),
                              Text(
                                ex.zh,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => unawaited(
                            speech.play(FuriganaParser.stripToWritten(ex.jp)),
                          ),
                          icon: const Icon(Icons.volume_up_rounded, size: 20),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              const _SectionLabel(label: '常見避坑提醒'),
              const SizedBox(height: 8),
              for (final pit in unit.skeleton.pitfalls)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: palette.errorSoft.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: palette.errorTone.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '✗ ',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: palette.errorTone,
                              ),
                            ),
                            Expanded(
                              child: FuriganaText(
                                pit.wrong,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: palette.errorTone,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '✓ ',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: palette.successTone,
                              ),
                            ),
                            Expanded(
                              child: FuriganaText(
                                pit.right,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: palette.successTone,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          pit.reasonZh,
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurface,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
          decoration: BoxDecoration(
            color: scheme.surfaceContainer,
            border: Border(top: BorderSide(color: palette.hairline)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton.icon(
                  onPressed: () {
                    final nav = Navigator.of(context);
                    if (popBeforeNavigate) nav.pop();
                    unawaited(nav.push(LessonLearnScreen.route(unit)));
                  },
                  icon: const Icon(Icons.auto_stories_rounded, size: 20),
                  label: const Text('預習學習卡'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: () {
                          final plan = DailySessionComposer.composeUnitWarmup(
                            unit: unit,
                            progress: progressRepo.progress,
                            now: DateTime.now(),
                            excludeListening: quietMode,
                          );
                          final nav = Navigator.of(context);
                          if (popBeforeNavigate) nav.pop();
                          unawaited(nav.push(DrillScreen.route(plan)));
                        },
                        child: const Text('5 題練習'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          final filtered = quietMode
                              ? unit.drills
                                    .where((d) => d is! ListenDrill)
                                    .toList(growable: false)
                              : unit.drills;
                          if (filtered.isEmpty) {
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                const SnackBar(
                                  content: Text('目前為安靜模式，這課只含聽力題。關閉安靜模式即可開始。'),
                                ),
                              );
                            return;
                          }
                          final plan = DrillSessionPlan(
                            kind: SessionKind.unitPractice,
                            title: '${unit.code} 全課測驗',
                            subtitle: '${filtered.length} 題完整檢核',
                            items: filtered,
                          );
                          final nav = Navigator.of(context);
                          if (popBeforeNavigate) nav.pop();
                          unawaited(nav.push(DrillScreen.route(plan)));
                        },
                        child: Text(
                          quietMode
                              ? '全課測驗 (${unit.drills.where((d) => d is! ListenDrill).length})'
                              : '全課測驗 (${unit.drills.length})',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.outlined(
                      tooltip: '開啟 NotebookLM 講義',
                      onPressed: () =>
                          unawaited(links.openExternal(unit.notebookUrl)),
                      icon: const Icon(Icons.open_in_new_rounded, size: 20),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}
