// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/domain/use_cases/weakness_analyzer.dart';
import 'package:kotonoha/ui/drill/drill_screen.dart';
import 'package:kotonoha/ui/learn/lesson_lab_builder.dart';
import 'package:kotonoha/ui/learn/lesson_learn_screen.dart';
import 'package:kotonoha/ui/mastery/settings_sheet.dart';
import 'package:kotonoha/ui/sprint/sprint_setup_sheet.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/today/today_viewmodel.dart';
import 'package:kotonoha/ui/widgets/adaptive_modal.dart';
import 'package:kotonoha/ui/widgets/furigana_text.dart';
import 'package:kotonoha/ui/widgets/washi_scaffold.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Calm, single-focus Japanese notebook Today home: one unmistakable primary
/// action with a live Japanese sentence preview, gentle recall cue, and quiet
/// studio shortcuts without menu overload.
class TodayScreen extends StatefulWidget {
  const TodayScreen({
    required this.onJumpToCourse,
    super.key,
    this.onJumpToPractice,
    this.onOpenSearch,
    this.clock,
  });

  final VoidCallback onJumpToCourse;
  final VoidCallback? onJumpToPractice;
  final VoidCallback? onOpenSearch;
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

  void _notifyEmptyQuiet() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('目前為安靜模式，這組練習只含聽力題。關閉安靜模式即可開始。')),
      );
  }

  void _startMicroPractice(LessonUnit unit) {
    HapticFeedback.selectionClick();
    final plan = _vm.composeMicroPractice(unit);
    if (plan.items.isEmpty) {
      _notifyEmptyQuiet();
      return;
    }
    unawaited(Navigator.of(context).push(DrillScreen.route(plan)));
  }

  void _startWarmup(LessonUnit unit) {
    HapticFeedback.selectionClick();
    final plan = _vm.composeUnitWarmup(unit);
    if (plan.items.isEmpty) {
      _notifyEmptyQuiet();
      return;
    }
    unawaited(Navigator.of(context).push(DrillScreen.route(plan)));
  }

  void _startPitfall(PitfallStat pitfall) {
    HapticFeedback.selectionClick();
    final plan = _vm.composePitfallSession(pitfall);
    if (plan.items.isEmpty) {
      _notifyEmptyQuiet();
      return;
    }
    unawaited(Navigator.of(context).push(DrillScreen.route(plan)));
  }

  void _startLightReview() {
    HapticFeedback.selectionClick();
    final plan = _vm.composeLightReview();
    if (plan.items.isEmpty) {
      _notifyEmptyQuiet();
      return;
    }
    unawaited(Navigator.of(context).push(DrillScreen.route(plan)));
  }

  void _startMistakes() {
    HapticFeedback.selectionClick();
    final plan = _vm.composeMistakeReview();
    if (plan.items.isEmpty) {
      _notifyEmptyQuiet();
      return;
    }
    unawaited(Navigator.of(context).push(DrillScreen.route(plan)));
  }

  void _toggleQuiet() {
    final repo = context.read<SettingsRepository>();
    final next = !repo.settings.quietMode;
    unawaited(repo.update(repo.settings.copyWith(quietMode: next)));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final isStudio = MediaQuery.sizeOf(context).width >= 900;
    final isDesktop = isDesktopLayout(context);

    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final s = _vm.state;
        final focus = s.focusUnit;
        final useMicroDefault = s.dailyGoal <= 3;

        final header = _StudioGreetingBar(
          greetingJp: s.greetingJp,
          greetingZh: s.greetingZh,
          answeredToday: s.answeredToday,
          dailyGoal: s.dailyGoal,
          quietMode: s.quietMode,
          showCompactActions: !isDesktop,
          onToggleQuiet: _toggleQuiet,
          onOpenSearch: widget.onOpenSearch,
          onOpenSettings: () => unawaited(SettingsSheet.show(context)),
        );

        final focusCard = focus != null
            ? _FocusLessonCard(
                unit: focus,
                savedCardIndex: s.focusSavedCardIndex,
                useMicroDefault: useMicroDefault,
                compactButtons: isStudio,
                onChangeUnit: widget.onJumpToCourse,
                onOpenLearn: () => _openLearn(focus),
                onQuickDrill: () => useMicroDefault
                    ? _startMicroPractice(focus)
                    : _startWarmup(focus),
              )
            : null;

        final recallCue = switch ((s.topPitfall, s.unresolvedMistakeCount)) {
          (final pitfall?, _) => _QuietCueStrip(
            eyebrow: '上次容易混淆',
            title: pitfall.labelZh,
            trailing: '練 3 題',
            accentColor: palette.warningTone,
            onTap: () => _startPitfall(pitfall),
          ),
          (null, final count) when count > 0 => _QuietCueStrip(
            eyebrow: '上次猶豫的句子',
            title: '有 $count 句可以回來再看一次',
            trailing: '溫習',
            accentColor: scheme.primary,
            onTap: _startMistakes,
          ),
          _ => null,
        };

        final practiceStrip = _QuickPracticeSection(
          activeUnitCount: s.activeUnitCount,
          onLightReview: _startLightReview,
          onConjugationSprint: () {
            HapticFeedback.selectionClick();
            unawaited(SprintSetupSheet.show(context));
          },
          onMorePractice: widget.onJumpToPractice,
        );

        if (isStudio) {
          return EditorialColumn(
            maxWidth: 1100,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(36, 26, 36, 40),
              children: [
                header,
                if (s.recoveredFromCorruptData) ...[
                  const SizedBox(height: 16),
                  _CorruptRecoveryBanner(
                    onDismiss: _vm.dismissCorruptDataWarning,
                  ),
                ],
                if (s.hasSaveError) ...[
                  const SizedBox(height: 16),
                  _SaveErrorBanner(onRetry: () => unawaited(_vm.retrySave())),
                ],
                const SizedBox(height: 20),
                Divider(color: palette.hairline, height: 1),
                const SizedBox(height: 26),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 7,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [?focusCard],
                      ),
                    ),
                    const SizedBox(width: 28),
                    Expanded(
                      flex: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (recallCue != null) ...[
                            recallCue,
                            const SizedBox(height: 16),
                          ],
                          practiceStrip,
                        ],
                      ),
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
              if (s.recoveredFromCorruptData) ...[
                const SizedBox(height: 14),
                _CorruptRecoveryBanner(
                  onDismiss: _vm.dismissCorruptDataWarning,
                ),
              ],
              if (s.hasSaveError) ...[
                const SizedBox(height: 14),
                _SaveErrorBanner(onRetry: () => unawaited(_vm.retrySave())),
              ],
              const SizedBox(height: 22),
              ?focusCard,
              if (recallCue != null) ...[const SizedBox(height: 16), recallCue],
              const SizedBox(height: 18),
              practiceStrip,
            ],
          ),
        );
      },
    );
  }
}

class _StudioGreetingBar extends StatelessWidget {
  const _StudioGreetingBar({
    required this.greetingJp,
    required this.greetingZh,
    required this.answeredToday,
    required this.dailyGoal,
    required this.quietMode,
    required this.showCompactActions,
    required this.onToggleQuiet,
    required this.onOpenSettings,
    this.onOpenSearch,
  });

  final String greetingJp;
  final String greetingZh;
  final int answeredToday;
  final int dailyGoal;
  final bool quietMode;
  final bool showCompactActions;
  final VoidCallback onToggleQuiet;
  final VoidCallback onOpenSettings;
  final VoidCallback? onOpenSearch;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final goalReached = answeredToday >= dailyGoal && dailyGoal > 0;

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
                      fontSize: showCompactActions ? 24 : 26,
                      fontWeight: FontWeight.w600,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(width: 18, height: 1.5, color: palette.komorebi),
                ],
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 0,
                runSpacing: 2,
                children: [
                  Text(
                    '$greetingZh · ',
                    style: TextStyle(
                      fontSize: 13,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    goalReached
                        ? '今日已完成 $answeredToday 題'
                        : '今日 $answeredToday / $dailyGoal 題',
                    style: TextStyle(
                      fontSize: 13,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (showCompactActions) ...[
          IconButton(
            tooltip: quietMode ? '安靜模式開啟中（點此恢復有聲）' : '開啟安靜模式（捷運不播音）',
            onPressed: onToggleQuiet,
            icon: Icon(
              quietMode ? Icons.volume_off_rounded : Icons.volume_up_outlined,
              size: 20,
              color: quietMode ? scheme.primary : scheme.onSurfaceVariant,
            ),
          ),
          if (onOpenSearch != null)
            IconButton(
              tooltip: '搜尋課程・文法・變形',
              onPressed: onOpenSearch,
              icon: const Icon(Icons.search_rounded, size: 21),
            ),
          IconButton(
            tooltip: '偏好設定與備份',
            onPressed: onOpenSettings,
            icon: const Icon(Icons.settings_outlined, size: 21),
          ),
        ],
      ],
    );
  }
}

class _FocusLessonCard extends StatelessWidget {
  const _FocusLessonCard({
    required this.unit,
    required this.savedCardIndex,
    required this.useMicroDefault,
    required this.compactButtons,
    required this.onChangeUnit,
    required this.onOpenLearn,
    required this.onQuickDrill,
  });

  final LessonUnit unit;
  final int savedCardIndex;
  final bool useMicroDefault;
  final bool compactButtons;
  final VoidCallback onChangeUnit;
  final VoidCallback onOpenLearn;
  final VoidCallback onQuickDrill;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final resuming = savedCardIndex > 0;
    final hasLab =
        buildLessonLabData(unit, context.read<CurriculumRepository>()) != null;
    final totalCards = unit.grammarPoints.length + (hasLab ? 5 : 4);
    final leadExample = unit.skeleton.examples.isNotEmpty
        ? unit.skeleton.examples.first
        : null;
    final drillLabel = useMicroDefault ? '練 3 題 · 1 分鐘' : '5 題暖身練習';

    return Container(
      padding: EdgeInsets.all(compactButtons ? 28 : 22),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(compactButtons ? 16 : 18),
        border: Border.all(color: palette.hairline, width: 0.9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  resuming
                      ? '接著上次 · ${unit.code} · 第 ${savedCardIndex + 1}/$totalCards 張'
                      : '目前學習 · ${unit.code}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: scheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: onChangeUnit,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  child: Text(
                    '換課',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            unit.titleJp,
            style: KotonohaTheme.jpTextStyle(
              context,
              fontSize: compactButtons ? 28 : 25,
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            unit.titleZh,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (leadExample != null) ...[
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: palette.paper,
                borderRadius: BorderRadius.circular(12),
                border: Border(
                  left: BorderSide(color: palette.komorebi, width: 3),
                ),
              ),
              child: SelectionArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FuriganaText(
                      leadExample.jp,
                      fontSize: compactButtons ? 21 : 19,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      leadExample.zh,
                      style: TextStyle(
                        fontSize: 13,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 22),
          if (compactButtons)
            Wrap(
              spacing: 12,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: onOpenLearn,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(168, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                  icon: const Icon(Icons.auto_stories_rounded, size: 18),
                  label: Text(resuming ? '繼續學習' : '預習學習卡'),
                ),
                OutlinedButton.icon(
                  onPressed: onQuickDrill,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(148, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 19),
                  label: Text(drillLabel),
                ),
              ],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton.icon(
                  onPressed: onOpenLearn,
                  icon: const Icon(Icons.auto_stories_rounded, size: 19),
                  label: Text(resuming ? '繼續學習' : '預習學習卡'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: onQuickDrill,
                  child: Text(drillLabel),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _QuickPracticeSection extends StatelessWidget {
  const _QuickPracticeSection({
    required this.activeUnitCount,
    required this.onLightReview,
    required this.onConjugationSprint,
    this.onMorePractice,
  });

  final int activeUnitCount;
  final VoidCallback onLightReview;
  final VoidCallback onConjugationSprint;
  final VoidCallback? onMorePractice;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.hairline, width: 0.85),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                '快速練習',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              if (onMorePractice != null)
                InkWell(
                  onTap: onMorePractice,
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    child: Text(
                      '全部練習 →',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          _ActionRow(
            icon: Icons.autorenew_rounded,
            title: '輕鬆複習',
            subtitle: '從已學 $activeUnitCount 課抽 6 題回顧',
            accent: scheme.primary,
            onTap: onLightReview,
          ),
          Divider(color: palette.hairline, height: 14),
          _ActionRow(
            icon: Icons.bolt_rounded,
            title: '動詞活用',
            subtitle: 'て・ない・た 音便即時變形',
            accent: palette.inflectionAccent,
            onTap: onConjugationSprint,
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, size: 19, color: accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  Text(
                    subtitle,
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
              size: 18,
              color: scheme.onSurfaceVariant,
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
    final palette = KotonohaPalette.of(context);
    return Material(
      color: scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.hairline, width: 0.85),
          ),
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
                        fontSize: 14,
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
                  fontWeight: FontWeight.w700,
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

class _CorruptRecoveryBanner extends StatelessWidget {
  const _CorruptRecoveryBanner({required this.onDismiss});

  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final palette = KotonohaPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: palette.warningSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.warningTone),
      ),
      child: Row(
        children: [
          Icon(Icons.history_rounded, color: palette.warningTone, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '偵測到本機進度檔格式異常，已保留原始備份並先重置為乾淨狀態',
              style: TextStyle(fontSize: 13, color: palette.warningTone),
            ),
          ),
          TextButton(onPressed: onDismiss, child: const Text('知道了')),
        ],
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
        borderRadius: BorderRadius.circular(12),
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
