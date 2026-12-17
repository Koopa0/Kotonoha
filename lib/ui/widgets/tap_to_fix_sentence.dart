// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/widgets/furigana_text.dart';
import 'package:material_ui/material_ui.dart';

/// Interactive sentence debugger: tap the buggy segment, then pick the fix.
class TapToFixSentence extends StatelessWidget {
  const TapToFixSentence({
    required this.segments,
    required this.selectedSegmentIndex,
    required this.errorIndex,
    required this.revealed,
    required this.furiganaVisibility,
    required this.onSelectSegment,
    super.key,
    this.onPeekFurigana,
  });

  final List<String> segments;
  final int? selectedSegmentIndex;
  final int errorIndex;
  final bool revealed;
  final FuriganaVisibility furiganaVisibility;
  final ValueChanged<int> onSelectSegment;
  final VoidCallback? onPeekFurigana;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);

    return Wrap(
      spacing: 8,
      runSpacing: 10,
      alignment: WrapAlignment.center,
      children: [
        for (var i = 0; i < segments.length; i++)
          _SegmentChip(
            markup: segments[i],
            selected: selectedSegmentIndex == i,
            isTrueError: revealed && i == errorIndex,
            isWrongPick:
                revealed && selectedSegmentIndex == i && i != errorIndex,
            isPickedRight:
                selectedSegmentIndex == i && i == errorIndex && !revealed,
            furiganaVisibility: furiganaVisibility,
            scheme: scheme,
            palette: palette,
            onTap: revealed ? null : () => onSelectSegment(i),
            onPeekFurigana: onPeekFurigana,
          ),
      ],
    );
  }
}

class _SegmentChip extends StatelessWidget {
  const _SegmentChip({
    required this.markup,
    required this.selected,
    required this.isTrueError,
    required this.isWrongPick,
    required this.isPickedRight,
    required this.furiganaVisibility,
    required this.scheme,
    required this.palette,
    required this.onTap,
    this.onPeekFurigana,
  });

  final String markup;
  final bool selected;
  final bool isTrueError;
  final bool isWrongPick;
  final bool isPickedRight;
  final FuriganaVisibility furiganaVisibility;
  final ColorScheme scheme;
  final KotonohaPalette palette;
  final VoidCallback? onTap;
  final VoidCallback? onPeekFurigana;

  @override
  Widget build(BuildContext context) {
    Color bg = scheme.surfaceContainerHigh;
    Color border = palette.hairline;
    Color? textColor;

    if (isTrueError) {
      bg = palette.errorSoft;
      border = palette.errorTone;
      textColor = palette.errorTone;
    } else if (isWrongPick) {
      bg = palette.warningSoft;
      border = palette.warningTone;
    } else if (isPickedRight || selected) {
      bg = palette.errorSoft;
      border = palette.errorTone;
      textColor = palette.errorTone;
    }

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: border,
              width: selected || isTrueError ? 1.8 : 1.1,
            ),
          ),
          child: FuriganaText(
            markup,
            visibility: furiganaVisibility,
            fontSize: 20,
            color: textColor,
            allowTapToReveal: false,
            onPeek: onPeekFurigana,
          ),
        ),
      ),
    );
  }
}
