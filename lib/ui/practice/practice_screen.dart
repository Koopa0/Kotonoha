// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/domain/models/drill_item.dart';
import 'package:kotonoha/domain/models/drill_session.dart';
import 'package:kotonoha/domain/use_cases/daily_session_composer.dart';
import 'package:kotonoha/domain/use_cases/weakness_analyzer.dart';
import 'package:kotonoha/ui/drill/drill_screen.dart';
import 'package:kotonoha/ui/mastery/settings_sheet.dart';
import 'package:kotonoha/ui/practice/particle_space_lab_screen.dart';
import 'package:kotonoha/ui/practice/time_date_lab_screen.dart';
import 'package:kotonoha/ui/sprint/sprint_setup_sheet.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/widgets/adaptive_modal.dart';
import 'package:kotonoha/ui/widgets/washi_scaffold.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Dedicated Practice hub gathering conjugation sprints, drill-kind drills,
/// cross-unit contrast packs, personal weak-spot cues, and offline visual labs.
class PracticeScreen extends StatelessWidget {
  const PracticeScreen({required this.onOpenSearch, super.key, this.clock});

  final VoidCallback onOpenSearch;
  final DateTime Function()? clock;

  void _launchKindDrill(
    BuildContext context, {
    required DrillKind kind,
    required String title,
    required String subtitle,
  }) {
    final curriculum = context.read<CurriculumRepository>();
    final progress = context.read<StudyProgressRepository>().progress;
    final quiet = context.read<SettingsRepository>().settings.quietMode;
    if (kind == DrillKind.listen && quiet) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('目前處於安靜模式，請先關閉安靜模式再進行聽力回應練習')),
      );
      return;
    }

    final activeIds = progress.activeUnitIds;
    final activeMatches = <DrillItem>[];
    final fallbackMatches = <DrillItem>[];
    for (final unit in curriculum.units) {
      for (final drill in unit.drills) {
        if (drill.kind != kind) continue;
        if (activeIds.contains(unit.id)) {
          activeMatches.add(drill);
        } else {
          fallbackMatches.add(drill);
        }
      }
    }
    final pool = activeMatches.length >= 5
        ? activeMatches
        : [...activeMatches, ...fallbackMatches];
    final picked = pool.take(6).toList(growable: false);
    if (picked.isEmpty) return;

    HapticFeedback.selectionClick();
    unawaited(
      Navigator.of(context).push(
        DrillScreen.route(
          DrillSessionPlan(
            kind: SessionKind.unitPractice,
            title: title,
            subtitle: subtitle,
            items: picked,
          ),
        ),
      ),
    );
  }

  void _launchLightReview(BuildContext context) {
    final curriculum = context.read<CurriculumRepository>();
    final progress = context.read<StudyProgressRepository>().progress;
    final quiet = context.read<SettingsRepository>().settings.quietMode;
    final plan = DailySessionComposer.compose(
      allUnits: curriculum.units,
      lexicon: curriculum.lexicon,
      progress: progress,
      now: (clock ?? DateTime.now)(),
      targetCount: 6,
      excludeListening: quiet,
    );
    if (plan.items.isEmpty) return;
    HapticFeedback.selectionClick();
    unawaited(Navigator.of(context).push(DrillScreen.route(plan)));
  }

  void _launchConfusionPack(BuildContext context, ConfusionPackSpec pack) {
    final curriculum = context.read<CurriculumRepository>();
    final progress = context.read<StudyProgressRepository>().progress;
    final quiet = context.read<SettingsRepository>().settings.quietMode;
    final plan = DailySessionComposer.composeConfusionPack(
      pack: pack,
      allUnits: curriculum.units,
      progress: progress,
      now: (clock ?? DateTime.now)(),
      excludeListening: quiet,
    );
    if (plan.items.isEmpty) return;
    HapticFeedback.selectionClick();
    unawaited(Navigator.of(context).push(DrillScreen.route(plan)));
  }

  void _launchPitfall(BuildContext context, PitfallStat pitfall) {
    final curriculum = context.read<CurriculumRepository>();
    final quiet = context.read<SettingsRepository>().settings.quietMode;
    final plan = DailySessionComposer.composePitfallSession(
      allUnits: curriculum.units,
      pitfallTag: pitfall.tag,
      titleZh: pitfall.labelZh,
      excludeListening: quiet,
      subtitleLabel: '常錯診斷',
    );
    if (plan.items.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('目前為安靜模式，這組練習只含聽力題。關閉安靜模式即可開始。')),
        );
      return;
    }
    HapticFeedback.selectionClick();
    unawaited(Navigator.of(context).push(DrillScreen.route(plan)));
  }

  void _launchMistakes(BuildContext context) {
    final curriculum = context.read<CurriculumRepository>();
    final progress = context.read<StudyProgressRepository>().progress;
    final quiet = context.read<SettingsRepository>().settings.quietMode;
    final items = <DrillItem>[];
    for (final m in progress.unresolvedMistakes.take(10)) {
      final d = curriculum.drillById(m.itemId);
      if (d != null && (!quiet || d is! ListenDrill)) {
        items.add(d);
      }
    }
    if (items.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('目前為安靜模式，待溫習清單只含聽力題。關閉安靜模式即可開始。')),
        );
      return;
    }
    HapticFeedback.selectionClick();
    unawaited(
      Navigator.of(context).push(
        DrillScreen.route(
          DrillSessionPlan(
            kind: SessionKind.mistakeReview,
            title: '猶豫筆記溫習',
            subtitle: '${items.length} 題',
            items: items,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final curriculum = context.read<CurriculumRepository>();
    final progress = context.watch<StudyProgressRepository>().progress;
    final quietMode = context.watch<SettingsRepository>().settings.quietMode;
    final isStudio = MediaQuery.sizeOf(context).width >= 900;
    final isDesktop = isDesktopLayout(context);

    final diag = WeaknessAnalyzer.analyze(
      books: curriculum.books,
      units: curriculum.units,
      progress: progress,
      now: (clock ?? DateTime.now)(),
      pitfallLabels: curriculum.pitfallLabels,
      pitfallAliases: curriculum.pitfallAliases,
      drillExists: (id) => curriculum.drillById(id) != null,
    );

    final modeCards = <_PracticeModeSpec>[
      _PracticeModeSpec(
        icon: Icons.bolt_rounded,
        title: '動詞活用衝刺',
        subtitle: 'て・ない・た・受身・使役即時變形',
        accent: palette.inflectionAccent,
        onTap: () {
          HapticFeedback.selectionClick();
          unawaited(SprintSetupSheet.show(context));
        },
      ),
      _PracticeModeSpec(
        icon: Icons.autorenew_rounded,
        title: '綜合輕量複習',
        subtitle: '依已學的 ${progress.activeUnitIds.length} 課抽 6 題混合回顧',
        accent: scheme.primary,
        onTap: () => _launchLightReview(context),
      ),
      _PracticeModeSpec(
        icon: Icons.view_module_rounded,
        title: '語序重組專練',
        subtitle: '把詞塊排成自然流暢的日文句子',
        accent: scheme.primary,
        onTap: () => _launchKindDrill(
          context,
          kind: DrillKind.buildSentence,
          title: '語序重組專練',
          subtitle: '6 題日文句型組裝',
        ),
      ),
      _PracticeModeSpec(
        icon: Icons.build_circle_outlined,
        title: '常見誤用除錯',
        subtitle: '抓出中式直譯或不自然的助詞',
        accent: palette.warningTone,
        onTap: () => _launchKindDrill(
          context,
          kind: DrillKind.errorDebug,
          title: '常見誤用除錯',
          subtitle: '6 題常見語病排查',
        ),
      ),
      _PracticeModeSpec(
        icon: Icons.record_voice_over_rounded,
        title: '聽力與情境回應',
        subtitle: quietMode ? '安靜模式開啟中（先關閉即可練習）' : '先開口回答，再揭曉自然回應',
        accent: scheme.tertiary,
        onTap: () => _launchKindDrill(
          context,
          kind: DrillKind.listen,
          title: '聽力與情境回應',
          subtitle: '6 題聽句辨意與應答',
        ),
      ),
      _PracticeModeSpec(
        icon: Icons.compare_arrows_rounded,
        title: '語境雙洞辨析',
        subtitle: '同時決定助詞與動詞受身／使役形態',
        accent: palette.inflectionAccent,
        onTap: () => _launchKindDrill(
          context,
          kind: DrillKind.dualSlot,
          title: '語境雙洞辨析',
          subtitle: '雙格連動文法判斷',
        ),
      ),
    ];

    return EditorialColumn(
      maxWidth: isStudio ? 1140 : 600,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          isStudio ? 36 : 22,
          isStudio ? 26 : 16,
          isStudio ? 36 : 22,
          40,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '練習',
                      style: TextStyle(
                        fontSize: isStudio ? 24 : 21,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '依能力項目專攻輸出，把背過的文法變成自然反射',
                      style: TextStyle(
                        fontSize: 13,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isDesktop) ...[
                IconButton(
                  tooltip: '搜尋文法與動詞反查',
                  onPressed: onOpenSearch,
                  icon: const Icon(Icons.search_rounded, size: 21),
                ),
                IconButton(
                  tooltip: '偏好設定與備份',
                  onPressed: () => unawaited(SettingsSheet.show(context)),
                  icon: const Icon(Icons.settings_outlined, size: 21),
                ),
              ],
            ],
          ),
          const SizedBox(height: 22),

          // 1. 主動輸出訓練
          const _PracticeSectionTitle('主動輸出訓練'),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, box) {
              final cols = isStudio ? 3 : 2;
              const spacing = 10.0;
              final itemWidth = (box.maxWidth - spacing * (cols - 1)) / cols;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final m in modeCards)
                    SizedBox(
                      width: itemWidth,
                      child: _PracticeModeCard(spec: m),
                    ),
                ],
              );
            },
          ),

          // 2. 跨課混淆專練
          const SizedBox(height: 28),
          const _PracticeSectionTitle('跨課混淆專練'),
          const SizedBox(height: 4),
          Text(
            '把分散在不同課別、實際對話最常搞混的句型放在同一輪辨析',
            style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, box) {
              final cols = isStudio ? 2 : 1;
              const spacing = 10.0;
              final itemWidth = (box.maxWidth - spacing * (cols - 1)) / cols;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (
                    var i = 0;
                    i < DailySessionComposer.confusionPacks.length;
                    i++
                  )
                    SizedBox(
                      width: itemWidth,
                      child: _ConfusionPackTile(
                        index: i + 1,
                        pack: DailySessionComposer.confusionPacks[i],
                        onTap: () => _launchConfusionPack(
                          context,
                          DailySessionComposer.confusionPacks[i],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),

          // 3. 我的弱點（有紀錄才呈現）
          if (diag.pitfallStats.isNotEmpty ||
              diag.unresolvedMistakeCount > 0) ...[
            const SizedBox(height: 28),
            const _PracticeSectionTitle('我的弱點與回顧'),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: scheme.surfaceContainer,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: palette.hairline, width: 0.9),
              ),
              child: Column(
                children: [
                  for (
                    var i = 0;
                    i < diag.pitfallStats.take(3).length;
                    i++
                  ) ...[
                    if (i > 0) Divider(color: palette.hairline, height: 1),
                    ListTile(
                      dense: true,
                      leading: Text(
                        '×${diag.pitfallStats[i].missCount}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: palette.warningTone,
                        ),
                      ),
                      title: Text(
                        diag.pitfallStats[i].labelZh,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      trailing: TextButton(
                        onPressed: () =>
                            _launchPitfall(context, diag.pitfallStats[i]),
                        child: const Text('練 3 題'),
                      ),
                    ),
                  ],
                  if (diag.unresolvedMistakeCount > 0) ...[
                    if (diag.pitfallStats.isNotEmpty)
                      Divider(color: palette.hairline, height: 1),
                    ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.bookmark_border_rounded,
                        size: 18,
                        color: scheme.primary,
                      ),
                      title: Text(
                        '猶豫過的題目（${diag.unresolvedMistakeCount} 題）',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      trailing: TextButton(
                        onPressed: () => _launchMistakes(context),
                        child: const Text('溫習 →'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],

          // 4. 離線互動教具與工具箱
          const SizedBox(height: 28),
          const _PracticeSectionTitle('互動教具與離線工具'),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, box) {
              final cols = isStudio ? 3 : 1;
              const spacing = 10.0;
              final itemWidth = (box.maxWidth - spacing * (cols - 1)) / cols;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  SizedBox(
                    width: itemWidth,
                    child: _LabToolCard(
                      icon: Icons.history_edu_rounded,
                      title: '動詞變形反查器',
                      subtitle: '輸入 食べなかった・待たされました 查原形與音變矩陣',
                      onTap: onOpenSearch,
                    ),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: _LabToolCard(
                      icon: Icons.place_outlined,
                      title: 'に・で・へ・と 空間圖解',
                      subtitle: '5 種生活場景視覺比較＋遮答小挑戰',
                      onTap: () {
                        HapticFeedback.selectionClick();
                        unawaited(
                          Navigator.of(context)
                              .push(ParticleSpaceLabScreen.route()),
                        );
                      },
                    ),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: _LabToolCard(
                      icon: Icons.schedule_rounded,
                      title: '時鐘與月曆音變盤',
                      subtitle: '點選 4時/7時/9時、ふん/ぷん 與 13 個特殊日期讀音',
                      onTap: () {
                        HapticFeedback.selectionClick();
                        unawaited(
                          Navigator.of(context).push(TimeDateLabScreen.route()),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PracticeSectionTitle extends StatelessWidget {
  const _PracticeSectionTitle(this.title);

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

class _PracticeModeSpec {
  const _PracticeModeSpec({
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
}

class _PracticeModeCard extends StatelessWidget {
  const _PracticeModeCard({required this.spec});

  final _PracticeModeSpec spec;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    return Material(
      color: scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: spec.onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.hairline, width: 0.85),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(spec.icon, size: 20, color: spec.accent),
              const SizedBox(height: 10),
              Text(
                spec.title,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                spec.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConfusionPackTile extends StatelessWidget {
  const _ConfusionPackTile({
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
    final palette = KotonohaPalette.of(context);
    return Material(
      color: scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.hairline, width: 0.85),
          ),
          child: Row(
            children: [
              Text(
                index.toString().padLeft(2, '0'),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pack.titleZh,
                      style: KotonohaTheme.jpTextStyle(
                        context,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      pack.subtitleZh,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
      ),
    );
  }
}

class _LabToolCard extends StatelessWidget {
  const _LabToolCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.hairline, width: 0.85),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 19, color: scheme.primary),
              ),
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
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
