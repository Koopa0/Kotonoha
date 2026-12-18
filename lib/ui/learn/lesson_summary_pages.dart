// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/widgets/furigana_text.dart';
import 'package:material_ui/material_ui.dart';

/// Opening overview page for a lesson unit.
class const LessonOverviewPage({required final LessonUnit unit, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '這一課要學什麼？',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
            color: scheme.primary,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          unit.titleJp,
          style: KotonohaTheme.jpTextStyle(
            context,
            fontSize: 34,
            fontWeight: FontWeight.w600,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          unit.coreQuestionZh,
          style: TextStyle(fontSize: 16, height: 1.65, color: scheme.onSurface),
        ),
        const SizedBox(height: 24),
        Divider(color: palette.hairline),
        const SizedBox(height: 20),
        Text(
          unit.skeleton.summaryZh,
          style: TextStyle(
            fontSize: 14.5,
            height: 1.7,
            color: scheme.onSurfaceVariant,
          ),
        ),
        if (unit.skeleton.formulas.isNotEmpty) ...[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.only(left: 14),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: palette.komorebi, width: 2.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final f in unit.skeleton.formulas)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      f,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                        height: 1.45,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Contrastive common-pitfall page inside [LessonLearnScreen].
class const LessonPitfallsPage({
  required final List<PitfallNote> pitfalls,
  super.key,
}) extends StatelessWidget {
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
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '常見誤用與自然日語對照',
          style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 18),
        for (var i = 0; i < pitfalls.length; i++) ...[
          if (i > 0) Divider(color: palette.hairline),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      label: '錯誤例句',
                      excludeSemantics: true,
                      child: Text(
                        '✗ ',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: palette.errorTone,
                        ),
                      ),
                    ),
                    Expanded(
                      child: FuriganaText(
                        pitfalls[i].wrong,
                        fontSize: 18,
                        color: palette.errorTone,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      label: '正確例句',
                      excludeSemantics: true,
                      child: Text(
                        '✓ ',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: palette.successTone,
                        ),
                      ),
                    ),
                    Expanded(
                      child: FuriganaText(
                        pitfalls[i].right,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: palette.successTone,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  pitfalls[i].reasonZh,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.6,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Closing completion page leading directly into a 5-question warm-up drill.
class const LessonFinishPage({
  required final LessonUnit unit,
  required final UnitStatus status,
  required final VoidCallback onMarkStudying,
  required final VoidCallback onStartWarmup,
  required final VoidCallback onOpenNotebook,
  required final VoidCallback onDone,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: palette.komorebiSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.auto_stories_rounded,
                color: palette.komorebi,
                size: 26,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            '${unit.code} 預習完成',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '趁記憶還溫熱，順手做 5 題暖身，或先回首頁休息。',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.55,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 30),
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
          const SizedBox(height: 10),
          TextButton(
            onPressed: () {
              if (status == UnitStatus.unstudied) onMarkStudying();
              onDone();
            },
            child: Text(status == UnitStatus.unstudied ? '標記學習中並返回' : '完成並返回'),
          ),
        ],
      ),
    );
  }
}
