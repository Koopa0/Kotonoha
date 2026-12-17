// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Displays a conjugated word with distinct color emphasis on the inflected ending.
class InflectionHighlightText extends StatelessWidget {
  const InflectionHighlightText({
    required this.stem,
    required this.inflection,
    super.key,
    this.reading,
    this.fontSize = 22,
    this.centered = false,
  });

  final String stem;
  final String inflection;
  final String? reading;
  final double fontSize;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final palette = KotonohaPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    final stemStyle = KotonohaTheme.jpTextStyle(
      context,
      fontSize: fontSize,
      color: palette.stemInk,
      height: 1.25,
    );
    final inflStyle = KotonohaTheme.jpTextStyle(
      context,
      fontSize: fontSize,
      fontWeight: FontWeight.w600,
      color: palette.inflectionAccent,
      height: 1.25,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              if (stem.isNotEmpty) TextSpan(text: stem, style: stemStyle),
              TextSpan(text: inflection, style: inflStyle),
            ],
          ),
          textAlign: centered ? TextAlign.center : TextAlign.start,
        ),
        if (reading != null &&
            reading!.isNotEmpty &&
            reading != '$stem$inflection')
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              reading!,
              style: TextStyle(
                fontSize: (fontSize * 0.55).clamp(11.0, 14.0),
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}
