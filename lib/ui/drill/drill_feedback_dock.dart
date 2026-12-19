// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/domain/models/drill_item.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/widgets/furigana_text.dart';
import 'package:kotonoha/ui/widgets/inflection_highlight_text.dart';
import 'package:kotonoha/ui/widgets/speak_pill_button.dart';
import 'package:material_ui/material_ui.dart';

/// Editorial post-answer feedback dock announced via [Semantics.liveRegion].
class DrillFeedbackDock extends StatelessWidget {
  const DrillFeedbackDock({
    required this.item,
    required this.correct,
    required this.isRequeuedTurn,
    required this.matchedAlternativeOrder,
    required this.countedForMastery,
    required this.dualSlot1Correct,
    required this.dualSlot2Correct,
    required this.furiganaVisibility,
    required this.speechSpeed,
    required this.isSpeaking,
    required this.isLastItem,
    required this.onSpeak,
    required this.onToggleSpeed,
    required this.onNext,
    super.key,
  });

  final DrillItem item;
  final bool correct;
  final bool isRequeuedTurn;
  final bool matchedAlternativeOrder;
  final bool countedForMastery;
  final bool dualSlot1Correct;
  final bool dualSlot2Correct;
  final FuriganaVisibility furiganaVisibility;
  final SpeechSpeed speechSpeed;
  final bool isSpeaking;
  final bool isLastItem;
  final VoidCallback onSpeak;
  final VoidCallback onToggleSpeed;
  final VoidCallback onNext;

  String? _diagnosticNote() {
    if (!countedForMastery) {
      return '本次未播音，此題不計入熟練度與錯題紀錄。';
    }
    if (isRequeuedTurn && correct) {
      return '本輪已修正完成！下次複習會再確認一次記憶是否穩定。';
    }
    if (matchedAlternativeOrder && correct) {
      return '這樣排列也很自然！下方是本課建議的標準語序：';
    }
    if (!correct && item is DualSlotDrill) {
      final d = item as DualSlotDrill;
      if (dualSlot1Correct && !dualSlot2Correct) {
        return '① ${d.slot1LabelZh}選對了，但 ② ${d.slot2LabelZh}需要再調整。';
      }
      if (!dualSlot1Correct && dualSlot2Correct) {
        return '② ${d.slot2LabelZh}選對了，但 ① ${d.slot1LabelZh}搭配錯了。';
      }
      return '兩格搭配都有些落差，對照下方完整句感受助詞與動詞的連動。';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final accentFg = correct ? palette.successTone : palette.errorTone;

    final diagnosticNote = _diagnosticNote();

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: palette.hairline, width: 0.9)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    container: true,
                    liveRegion: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 3.5,
                              height: 18,
                              decoration: BoxDecoration(
                                color: accentFg,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              correct
                                  ? Icons.check_circle_outline_rounded
                                  : Icons.info_outline_rounded,
                              size: 18,
                              color: accentFg,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                correct ? '答對了' : '看看差異',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: accentFg,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (diagnosticNote != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            diagnosticNote,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SpeakPillButton(
                  onPlay: onSpeak,
                  speed: speechSpeed,
                  onToggleSpeed: onToggleSpeed,
                  isPlaying: isSpeaking,
                  label: item is ListenDrill ? '重聽' : '聽整句',
                ),
              ],
            ),
            const SizedBox(height: 12),
            SelectionArea(
              child: item is ConjugationDrill
                  ? InflectionHighlightText(
                      stem: (item as ConjugationDrill).correctOption.stem,
                      inflection:
                          (item as ConjugationDrill).correctOption.inflection,
                      reading: (item as ConjugationDrill).correctOption.reading,
                    )
                  : FuriganaText(
                      item.revealSentence,
                      visibility: furiganaVisibility,
                      fontSize: 20,
                    ),
            ),
            const SizedBox(height: 8),
            Text(
              item.explanationZh,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.6,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onNext,
              child: Text(isLastItem ? '完成結算' : '下一題'),
            ),
          ],
        ),
      ),
    );
  }
}
