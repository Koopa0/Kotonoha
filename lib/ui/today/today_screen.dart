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

/// Calm, study-first Today tab: Learn/Preview first, bite-sized practice & review.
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

        return EditorialColumn(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              _GreetingHeader(
                greetingJp: s.greetingJp,
                greetingZh: s.greetingZh,
                weeklyActivity: s.weeklyActivity,
                answeredToday: s.answeredToday,
                dailyGoal: s.dailyGoal,
                quietMode: s.quietMode,
              ),
              if (s.hasSaveError) ...[
                const SizedBox(height: 12),
                _SaveErrorBanner(onRetry: () => unawaited(_vm.retrySave())),
              ],
              const SizedBox(height: 22),
              if (focus != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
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
                                s.focusSavedCardIndex > 0
                                    ? '接著上次 · ${focus.code} 第 ${s.focusSavedCardIndex + 1} 張'
                                    : '正在學習 · ${focus.code}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: widget.onJumpToCourse,
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                              ),
                              child: const Text('換一課'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          focus.titleJp,
                          style: KotonohaTheme.jpTextStyle(
                            context,
                            fontSize: 28,
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          focus.titleZh,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          focus.coreQuestionZh,
                          style: TextStyle(
                            fontSize: 14,
                            color: scheme.onSurfaceVariant,
                            height: 1.55,
                          ),
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: () => _openLearn(focus),
                          icon: Icon(
                            s.focusSavedCardIndex > 0
                                ? Icons.play_arrow_rounded
                                : Icons.auto_stories_rounded,
                            size: 20,
                          ),
                          label: Text(
                            s.focusSavedCardIndex > 0 ? '繼續學習卡' : '預習學習卡',
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              flex: 6,
                              child: FilledButton.tonalIcon(
                                onPressed: () => _startMicroPractice(focus),
                                icon: const Icon(
                                  Icons.timer_outlined,
                                  size: 18,
                                ),
                                label: const Text('只練 3 題（1 分鐘）'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 4,
                              child: OutlinedButton(
                                onPressed: () => _startWarmup(focus),
                                child: const Text('5 題暖身'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              Text(
                '日常複習與練習',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _RhythmCard(
                      icon: Icons.refresh_rounded,
                      iconBg: scheme.primaryContainer,
                      iconColor: scheme.onPrimaryContainer,
                      title: '輕鬆複習',
                      subtitle: '已學 ${s.activeUnitCount} 課 · 6 題約 3 分鐘',
                      onTap: _startLightReview,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _RhythmCard(
                      icon: Icons.bolt_rounded,
                      iconBg: palette.inflectionSoft,
                      iconColor: palette.inflectionAccent,
                      title: '動詞活用',
                      subtitle: '自選形態 · 3 分鐘節奏',
                      onTap: () {
                        HapticFeedback.selectionClick();
                        unawaited(SprintSetupSheet.show(context));
                      },
                    ),
                  ),
                ],
              ),
              if (s.topPitfall case final pitfall?) ...[
                const SizedBox(height: 12),
                Card(
                  child: InkWell(
                    onTap: () => _startPitfall(pitfall),
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: palette.errorSoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.troubleshoot_rounded,
                              color: palette.errorTone,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '上次容易混淆 · ${pitfall.labelZh}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '最近出錯 ${pitfall.missCount} 次 · 練 3 題快速釐清',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: scheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              if (s.unresolvedMistakeCount > 0) ...[
                const SizedBox(height: 12),
                Card(
                  child: InkWell(
                    onTap: _startMistakes,
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 15,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: palette.warningSoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.bookmark_border_rounded,
                              color: palette.warningTone,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '上次猶豫的句子',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '共 ${s.unresolvedMistakeCount} 題，隨時回來再看一次',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: scheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              if (s.carouselUnits.isNotEmpty) ...[
                const SizedBox(height: 24),
                Row(
                  children: [
                    Text(
                      s.studyingUnits.length > 1 ? '其他學習中與後續課別' : '接下來會學到',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: widget.onJumpToCourse,
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      child: const Text('全部 29 課'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 152,
                  child: CarouselView(
                    itemExtent: 256,
                    shrinkExtent: 172,
                    itemSnapping: true,
                    padding: const EdgeInsets.only(right: 10),
                    elevation: 0,
                    backgroundColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(color: palette.hairline),
                    ),
                    onTap: (index) {
                      if (index < 0 || index >= s.carouselUnits.length) return;
                      HapticFeedback.selectionClick();
                      unawaited(
                        UnitDetailSheet.show(
                          context,
                          unit: s.carouselUnits[index],
                        ),
                      );
                    },
                    children: [
                      for (final unit in s.carouselUnits)
                        _UpcomingLessonTile(
                          unit: unit,
                          isStudying: s.studyingUnits.any(
                            (u) => u.id == unit.id,
                          ),
                          palette: palette,
                        ),
                    ],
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

class _GreetingHeader extends StatelessWidget {
  const _GreetingHeader({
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
    return Row(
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
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 24,
                    height: 2,
                    decoration: BoxDecoration(
                      color: palette.komorebi,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                  if (quietMode) ...[
                    const SizedBox(width: 8),
                    Tooltip(
                      message: '安靜模式開啟中（不播音、略過聽力題）',
                      child: Icon(
                        Icons.volume_off_rounded,
                        size: 16,
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(
                greetingZh,
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                WeeklyRhythmStrip(activeDays: weeklyActivity),
                const SizedBox(width: 8),
                DailyGoalRing(done: answeredToday, goal: dailyGoal, size: 42),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '7 日節奏 · 今日 $answeredToday/$dailyGoal 題',
              style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ],
    );
  }
}

class _RhythmCard extends StatelessWidget {
  const _RhythmCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: scheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpcomingLessonTile extends StatelessWidget {
  const _UpcomingLessonTile({
    required this.unit,
    required this.isStudying,
    required this.palette,
  });

  final LessonUnit unit;
  final bool isStudying;
  final KotonohaPalette palette;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: scheme.surfaceContainerLow,
      child: OverflowBox(
        minWidth: 244,
        maxWidth: 244,
        alignment: AlignmentDirectional.centerStart,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isStudying
                          ? scheme.primaryContainer
                          : scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      isStudying ? '${unit.code} · 學習中' : unit.code,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isStudying
                            ? scheme.onPrimaryContainer
                            : scheme.primary,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${unit.grammarPoints.length} 個重點',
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
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
              const Spacer(),
              Text(
                unit.coreQuestionZh,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: scheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
            ],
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
