// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:flutter/services.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/widgets/furigana_text.dart';
import 'package:kotonoha/ui/widgets/speak_pill_button.dart';
import 'package:material_ui/material_ui.dart';

/// Example-first editorial grammar point page with expandable nuance notes.
class LessonGrammarPage extends StatefulWidget {
  const LessonGrammarPage({
    required this.point,
    required this.speed,
    required this.isSpeaking,
    required this.onSpeak,
    required this.onToggleSpeed,
    super.key,
  });

  final GrammarPoint point;
  final SpeechSpeed speed;
  final bool isSpeaking;
  final ValueChanged<String> onSpeak;
  final VoidCallback onToggleSpeed;

  @override
  State<LessonGrammarPage> createState() => _LessonGrammarPageState();
}

class _LessonGrammarPageState extends State<LessonGrammarPage> {
  bool _notesExpanded = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final point = widget.point;
    final hasExtra = point.nuanceZh.isNotEmpty || point.examples.length > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: palette.particleTone,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 7),
            Text(
              point.category.labelZh,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: palette.particleTone,
              ),
            ),
            const Spacer(),
            if (point.examples.isNotEmpty)
              SpeakPillButton(
                onPlay: () => widget.onSpeak(point.examples.first.jp),
                speed: widget.speed,
                onToggleSpeed: widget.onToggleSpeed,
                isPlaying: widget.isSpeaking,
                label: '聽例句',
              ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          point.pattern,
          style: KotonohaTheme.jpTextStyle(
            context,
            fontSize: 28,
            fontWeight: FontWeight.w600,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          point.meaningZh,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: scheme.onSurfaceVariant,
            height: 1.4,
          ),
        ),
        if (point.examples.isNotEmpty) ...[
          const SizedBox(height: 22),
          EditorialExampleCallout(
            example: point.examples.first,
            accentColor: scheme.primary,
            emphasized: true,
            onSpeak: widget.onSpeak,
          ),
        ],
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            point.formula,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
        ),
        if (point.tipZh.isNotEmpty) ...[
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 2, 4, 2),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: palette.warningTone, width: 2.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '中文母語者容易搞混',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: palette.warningTone,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  point.tipZh,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.6,
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
        if (hasExtra) ...[
          const SizedBox(height: 22),
          Divider(color: palette.hairline),
          Semantics(
            button: true,
            expanded: _notesExpanded,
            label: _notesExpanded ? '收合語感解說與更多例句' : '展開語感解說與更多例句',
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _notesExpanded = !_notesExpanded);
            },
            excludeSemantics: true,
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _notesExpanded = !_notesExpanded);
              },
              borderRadius: BorderRadius.circular(8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _notesExpanded ? '收合語感解說與更多例句' : '展開語感解說與更多例句',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                      Icon(
                        _notesExpanded
                            ? Icons.remove_rounded
                            : Icons.add_rounded,
                        size: 18,
                        color: scheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (point.nuanceZh.isNotEmpty) ...[
                    Text(
                      point.nuanceZh,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.7,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  for (final ex in point.examples.skip(1))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: EditorialExampleCallout(
                        example: ex,
                        accentColor: palette.hairline,
                        emphasized: false,
                        onSpeak: widget.onSpeak,
                      ),
                    ),
                ],
              ),
            ),
            crossFadeState: _notesExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 220),
          ),
        ],
      ],
    );
  }
}

/// Tappable Japanese example callout with left ink bar and audio trigger.
class const EditorialExampleCallout({
  required final SkeletonExample example,
  required final Color accentColor,
  required final bool emphasized,
  required final ValueChanged<String> onSpeak,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Material(
        color: emphasized ? scheme.surfaceContainer : Colors.transparent,
        child: InkWell(
          onTap: () => onSpeak(example.jp),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              14,
              emphasized ? 16 : 6,
              12,
              emphasized ? 16 : 6,
            ),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: accentColor, width: emphasized ? 3 : 2),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FuriganaText(example.jp, fontSize: emphasized ? 22 : 19),
                      const SizedBox(height: 6),
                      Text(
                        example.zh,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: emphasized
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: scheme.onSurface,
                        ),
                      ),
                      if (example.noteZh.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          example.noteZh,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: scheme.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Icon(
                    Icons.volume_up_rounded,
                    size: 18,
                    color: scheme.primary,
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
