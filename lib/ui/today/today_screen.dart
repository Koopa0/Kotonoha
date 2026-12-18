// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/domain/use_cases/weakness_analyzer.dart';
import 'package:kotonoha/ui/course/unit_detail_sheet.dart';
import 'package:kotonoha/ui/drill/drill_screen.dart';
import 'package:kotonoha/ui/learn/lesson_learn_screen.dart';
import 'package:kotonoha/ui/sprint/sprint_setup_sheet.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/today/today_viewmodel.dart';
import 'package:kotonoha/ui/widgets/motion_widgets.dart';
import 'package:kotonoha/ui/widgets/washi_scaffold.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Calm, editorial Japanese notebook Today tab: single focus lesson, two crisp
/// actions, quiet split review bar, and at most one gentle recall prompt.
class TodayScreen extends StatefulWidget {
  const TodayScreen({required this.onJumpToCourse, super.key, this.clock});

  final VoidCallback onJumpToCourse;
  final DateTime Function()? clock;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  late final TodayViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = TodayViewModel(
      curriculum: context.read<CurriculumRepository>(),
      progress: context.read<StudyProgressRepository>(),
      settings: context.read<SettingsRepository>(),
      clock: widget.clock,
    );
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  void _openLearn(LessonUnit unit) {
    HapticFeedback.selectionClick();
    unawaited(Navigator.of(context).push(LessonLearnScreen.route(unit)));
  }

  void _startMicroPractice(LessonUnit unit) {
    HapticFeedback.selectionClick();
    final plan = _vm.composeMicroPractice(unit);
    if (plan.items.isEmpty) return;
    unawaited(Navigator.of(context).push(DrillScreen.route(plan)));
  }

  void _startWarmup(LessonUnit unit) {
    HapticFeedback.selectionClick();
    final plan = _vm.composeUnitWarmup(unit);
    if (plan.items.isEmpty) return;
    unawaited(Navigator.of(context).push(DrillScreen.route(plan)));
  }

  void _startPitfall(PitfallStat pitfall) {
    HapticFeedback.selectionClick();
    final plan = _vm.composePitfallSession(pitfall);
    if (plan.items.isEmpty) return;
    unawaited(Navigator.of(context).push(DrillScreen.route(plan)));
  }

  void _startLightReview() {
    HapticFeedback.selectionClick();
    final plan = _vm.composeLightReview();
    if (plan.items.isEmpty) return;
    unawaited(Navigator.of(context).push(DrillScreen.route(plan)));
  }

  void _startMistakes() {
    HapticFeedback.selectionClick();
    final plan = _vm.composeMistakeReview();
    if (plan.items.isEmpty) return;
    unawaited(Navigator.of(context).push(DrillScreen.route(plan)));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);

    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final s = _vm.state;
        final focus = s.focusUnit;
        final useMicroDefault = s.dailyGoal <= 3;

        return EditorialColumn(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 36),
            children: [
              _EditorialGreeting(
                greetingJp: s.greetingJp,
                greetingZh: s.greetingZh,
                weeklyActivity: s.weeklyActivity,
                answeredToday: s.answeredToday,
                dailyGoal: s.dailyGoal,
                quietMode: s.quietMode,
              ),
              if (s.hasSaveError) ...[
                const SizedBox(height: 14),
                _SaveErrorBanner(onRetry: () => unawaited(_vm.retrySave())),
              ],
              const SizedBox(height: 24),
              if (focus != null)
                _FocusLessonSheet(
                  unit: focus,
                  savedCardIndex: s.focusSavedCardIndex,
                  useMicroDefault: useMicroDefault,
                  onChangeUnit: widget.onJumpToCourse,
                  onOpenLearn: () => _openLearn(focus),
                  onPrimaryDrill: () => useMicroDefault
                      ? _startMicroPractice(focus)
                      : _startWarmup(focus),
                  onMicroDrill: () => _startMicroPractice(focus),
                ),
              const SizedBox(height: 16),
              _SplitPracticeBar(
                activeUnitCount: s.activeUnitCount,
                onLightReview: _startLightReview,
                onConjugationSprint: () {
                  HapticFeedback.selectionClick();
                  unawaited(SprintSetupSheet.show(context));
                },
              ),
              // Surface at most ONE gentle recall cue to keep the home serene.
              if (s.topPitfall case final pitfall?) ...[
                const SizedBox(height: 16),
                _QuietCueStrip(
                  eyebrow: '常混淆回顧',
                  title: pitfall.labelZh,
                  trailing: '練 3 題',
                  accentColor: palette.warningTone,
                  onTap: () => _startPitfall(pitfall),
                ),
              ] else if (s.unresolvedMistakeCount > 0) ...[
                const SizedBox(height: 16),
                _QuietCueStrip(
                  eyebrow: '上次猶豫的句子',
                  title: '有 ${s.unresolvedMistakeCount} 句可以回來再看一次',
                  trailing: '溫習',
                  accentColor: scheme.primary,
                  onTap: _startMistakes,
                ),
              ],
              if (s.carouselUnits.isNotEmpty) ...[
                const SizedBox(height: 28),
                Row(
                  children: [
                    Text(
                      s.studyingUnits.length > 1 ? '其他學習中與後續課別' : '接下來',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: widget.onJumpToCourse,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        child: Text(
                          '全部 29 課 →',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 136,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: s.carouselUnits.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (_, index) {
                      final unit = s.carouselUnits[index];
                      return _UpcomingLessonCard(
                        unit: unit,
                        isStudying: s.studyingUnits.any((u) => u.id == unit.id),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          unawaited(UnitDetailSheet.show(context, unit: unit));
                        },
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _EditorialGreeting extends StatelessWidget {
  const _EditorialGreeting({
    required this.greetingJp,
    required this.greetingZh,
    required this.weeklyActivity,
    required this.answeredToday,
    required this.dailyGoal,
    required this.quietMode,
  });

  final String greetingJp;
  final String greetingZh;
  final List<bool> weeklyActivity;
  final int answeredToday;
  final int dailyGoal;
  final bool quietMode;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final goalReached = answeredToday >= dailyGoal && dailyGoal > 0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    greetingJp,
                    style: KotonohaTheme.jpTextStyle(
                      context,
                      fontSize: 25,
                      fontWeight: FontWeight.w600,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(width: 20, height: 1.5, color: palette.komorebi),
                  if (quietMode) ...[
                    const SizedBox(width: 8),
                    Tooltip(
                      message: '安靜模式開啟中（不播音、略過聽力題）',
                      child: Icon(
                        Icons.volume_off_rounded,
                        size: 15,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 5),
              Text(
                greetingZh,
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            WeeklyRhythmStrip(activeDays: weeklyActivity),
            const SizedBox(height: 6),
            Text(
              goalReached
                  ? '今日已完成 $answeredToday 題'
                  : '今日 $answeredToday / $dailyGoal 題',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: goalReached ? FontWeight.w700 : FontWeight.w500,
                color: goalReached ? palette.komorebi : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FocusLessonSheet extends StatelessWidget {
  const _FocusLessonSheet({
    required this.unit,
    required this.savedCardIndex,
    required this.useMicroDefault,
    required this.onChangeUnit,
    required this.onOpenLearn,
    required this.onPrimaryDrill,
    required this.onMicroDrill,
  });

  final LessonUnit unit;
  final int savedCardIndex;
  final bool useMicroDefault;
  final VoidCallback onChangeUnit;
  final VoidCallback onOpenLearn;
  final VoidCallback onPrimaryDrill;
  final VoidCallback onMicroDrill;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final hasResume = savedCardIndex > 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  unit.code,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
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
                Text(
                  hasResume
                      ? '接著上次 · 第 ${savedCardIndex + 1} 張'
                      : '正在學習 · ${unit.code}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                InkWell(
                  onTap: onChangeUnit,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    child: Text(
                      '換一課',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              unit.titleJp,
              style: KotonohaTheme.jpTextStyle(
                context,
                fontSize: 31,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              unit.titleZh,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              unit.coreQuestionZh,
              style: TextStyle(
                fontSize: 13.5,
                color: scheme.onSurfaceVariant,
                height: 1.55,
              ),
            ),
            const SizedBox(height: 20),
            Divider(color: palette.hairline),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onOpenLearn,
              icon: Icon(
                hasResume
                    ? Icons.play_arrow_rounded
                    : Icons.auto_stories_outlined,
                size: 19,
              ),
              label: Text(hasResume ? '繼續學習卡' : '預習學習卡'),
            ),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              onPressed: onPrimaryDrill,
              icon: Icon(
                useMicroDefault
                    ? Icons.timer_outlined
                    : Icons.edit_note_rounded,
                size: 19,
              ),
              label: Text(useMicroDefault ? '只練 3 題（1 分鐘）' : '5 題暖身'),
            ),
            if (!useMicroDefault) ...[
              const SizedBox(height: 10),
              Center(
                child: InkWell(
                  onTap: onMicroDrill,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Text(
                      '時間不多？只練 3 題（1 分鐘） →',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SplitPracticeBar extends StatelessWidget {
  const _SplitPracticeBar({
    required this.activeUnitCount,
    required this.onLightReview,
    required this.onConjugationSprint,
  });

  final int activeUnitCount;
  final VoidCallback onLightReview;
  final VoidCallback onConjugationSprint;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);

    return Card(
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: onLightReview,
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(18),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.refresh_rounded,
                        size: 19,
                        color: scheme.primary,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '輕鬆複習',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '已學 $activeUnitCount 課 · 6 題',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            VerticalDivider(width: 1, thickness: 0.9, color: palette.hairline),
            Expanded(
              child: InkWell(
                onTap: onConjugationSprint,
                borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(18),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.bolt_rounded,
                        size: 19,
                        color: palette.inflectionAccent,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '動詞活用',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '自選形態與詞類',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuietCueStrip extends StatelessWidget {
  const _QuietCueStrip({
    required this.eyebrow,
    required this.title,
    required this.trailing,
    required this.accentColor,
    required this.onTap,
  });

  final String eyebrow;
  final String title;
  final String trailing;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 30,
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      eyebrow,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: accentColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$trailing →',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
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

class _UpcomingLessonCard extends StatelessWidget {
  const _UpcomingLessonCard({
    required this.unit,
    required this.isStudying,
    required this.onTap,
  });

  final LessonUnit unit;
  final bool isStudying;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    return SizedBox(
      width: 212,
      child: Material(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: palette.hairline, width: 0.9),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      unit.code,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: scheme.primary,
                      ),
                    ),
                    if (isStudying) ...[
                      const SizedBox(width: 6),
                      Text(
                        '· 學習中',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: palette.komorebi,
                        ),
                      ),
                    ],
                    const Spacer(),
                    Text(
                      '${unit.grammarPoints.length} 重點',
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  unit.titleJp,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: KotonohaTheme.jpTextStyle(
                    context,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  unit.titleZh,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: scheme.onSurfaceVariant,
                    height: 1.35,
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

class _SaveErrorBanner extends StatelessWidget {
  const _SaveErrorBanner({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = KotonohaPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: palette.errorSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.errorTone),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: palette.errorTone, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '進度尚未成功寫入本機儲存空間',
              style: TextStyle(fontSize: 13, color: palette.errorTone),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('重試')),
        ],
      ),
    );
  }
}
