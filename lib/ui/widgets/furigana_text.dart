// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/domain/conjugation/furigana_parser.dart';
import 'package:kotonoha/domain/models/drill_item.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Controls how ruby readings render on [FuriganaText].
enum FuriganaVisibility {
  /// Always display furigana above kanji.
  always,

  /// Hide furigana initially; tapping any kanji reveals its reading in-place.
  tapToReveal,

  /// Never display furigana.
  off,
}

/// Renders Japanese text with inline `漢字[かな]` ruby annotations.
///
/// Uses a bottom-aligned [Wrap] (`WrapCrossAlignment.end`) instead of
/// `WidgetSpan(PlaceholderAlignment.baseline)` on a `Column` (which aligns to the
/// top ruby child and drops kanji below the line). Every kana run and kanji
/// base sits strictly flush on the exact same horizontal line while ruby floats
/// cleanly above its kanji.
class FuriganaText extends StatefulWidget {
  const FuriganaText(
    this.markup, {
    super.key,
    this.visibility = FuriganaVisibility.always,
    this.fontSize = 22,
    this.fontWeight = FontWeight.w400,
    this.color,
    this.useJpFont = true,
    this.textAlign = TextAlign.start,
    this.highlightBlank = false,
    this.allowTapToReveal = true,
    this.onPeek,
  });

  final String markup;
  final FuriganaVisibility visibility;
  final double fontSize;
  final FontWeight fontWeight;
  final Color? color;
  final bool useJpFont;
  final TextAlign textAlign;
  final bool highlightBlank;
  final bool allowTapToReveal;
  final VoidCallback? onPeek;

  @override
  State<FuriganaText> createState() => _FuriganaTextState();
}

class _FuriganaTextState extends State<FuriganaText> {
  final Set<int> _peekedIndices = {};

  @override
  void didUpdateWidget(FuriganaText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.markup != widget.markup) {
      _peekedIndices.clear();
    }
  }

  void _toggleSpan(int index) {
    if (!widget.allowTapToReveal ||
        widget.visibility != FuriganaVisibility.tapToReveal) {
      return;
    }
    final added = _peekedIndices.add(index);
    if (added) {
      widget.onPeek?.call();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final spans = FuriganaParser.parse(widget.markup);
    final hasAnyRuby = spans.any((s) => s.hasReading);

    final baseStyle = widget.useJpFont
        ? KotonohaTheme.jpTextStyle(
            context,
            fontSize: widget.fontSize,
            fontWeight: widget.fontWeight,
            height: 1.25,
            color: widget.color ?? scheme.onSurface,
          )
        : TextStyle(
            fontSize: widget.fontSize,
            fontWeight: widget.fontWeight,
            height: 1.25,
            color: widget.color ?? scheme.onSurface,
          );

    // Fast path: plain text with no ruby and no blank highlight.
    if (!hasAnyRuby &&
        !(widget.highlightBlank && widget.markup.contains('___'))) {
      return Text(
        widget.markup,
        textAlign: widget.textAlign,
        style: baseStyle.copyWith(height: 1.45),
      );
    }

    final rubyFontSize = (widget.fontSize * 0.48).clamp(11.0, 14.5);
    final rubyStyle = TextStyle(
      fontSize: rubyFontSize,
      height: 1.15,
      color: scheme.onSurfaceVariant,
      fontWeight: FontWeight.w500,
    );
    final reserveRubyRow = widget.visibility != FuriganaVisibility.off;

    final children = <Widget>[];
    for (var i = 0; i < spans.length; i++) {
      final span = spans[i];
      if (!span.hasReading) {
        if (widget.highlightBlank && span.surface.contains('___')) {
          final parts = span.surface.split('___');
          for (var p = 0; p < parts.length; p++) {
            _appendPlainChunks(
              children,
              parts[p],
              baseStyle,
              rubyStyle,
              reserveRubyRow,
            );
            if (p < parts.length - 1) {
              children.add(_BlankPill(baseStyle: baseStyle, palette: palette));
            }
          }
        } else {
          _appendPlainChunks(
            children,
            span.surface,
            baseStyle,
            rubyStyle,
            reserveRubyRow,
          );
        }
        continue;
      }

      final showReading = switch (widget.visibility) {
        FuriganaVisibility.always => true,
        FuriganaVisibility.off => false,
        FuriganaVisibility.tapToReveal => _peekedIndices.contains(i),
      };
      final canTap =
          widget.allowTapToReveal &&
          widget.visibility == FuriganaVisibility.tapToReveal &&
          !showReading;

      children.add(
        _RubyToken(
          span: span,
          baseStyle: baseStyle,
          rubyStyle: rubyStyle,
          reserveRubyRow: reserveRubyRow,
          showReading: showReading,
          canTap: canTap,
          underlineColor: palette.hairline,
          onTap: canTap ? () => _toggleSpan(i) : null,
        ),
      );
    }

    final wrapAlignment = switch (widget.textAlign) {
      TextAlign.center => WrapAlignment.center,
      TextAlign.end || TextAlign.right => WrapAlignment.end,
      _ => WrapAlignment.start,
    };

    final interactiveReveal =
        widget.allowTapToReveal &&
        widget.visibility == FuriganaVisibility.tapToReveal;
    final spokenLabel = FuriganaParser.stripToWritten(widget.markup)
        .replaceAll('___', '空格');

    return Semantics(
      label: interactiveReveal ? null : spokenLabel,
      excludeSemantics: !interactiveReveal,
      child: Wrap(
        alignment: wrapAlignment,
        crossAxisAlignment: WrapCrossAlignment.end,
        runSpacing: 8,
        children: children,
      ),
    );
  }

  /// Splits plain runs so Japanese wraps naturally while keeping Latin words,
  /// numbers, and katakana loanwords (`エンジニア`) intact across line breaks.
  static void _appendPlainChunks(
    List<Widget> out,
    String text,
    TextStyle baseStyle,
    TextStyle rubyStyle,
    bool reserveRubyRow,
  ) {
    if (text.isEmpty) return;
    final tokens = RegExp(
      r'[A-Za-z0-9]+|[\u30A0-\u30FFー]+|.',
      dotAll: true,
    ).allMatches(text).map((m) => m.group(0)!);
    for (final token in tokens) {
      out.add(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (reserveRubyRow)
              Text(' ', style: rubyStyle.copyWith(color: Colors.transparent)),
            Text(token, style: baseStyle),
          ],
        ),
      );
    }
  }
}

class _BlankPill extends StatelessWidget {
  const _BlankPill({required this.baseStyle, required this.palette});

  final TextStyle baseStyle;
  final KotonohaPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 5),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 1),
      decoration: BoxDecoration(
        color: palette.particleSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: palette.particleTone, width: 1.4),
      ),
      child: Text(
        '？',
        style: baseStyle.copyWith(
          color: palette.particleTone,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _RubyToken extends StatelessWidget {
  const _RubyToken({
    required this.span,
    required this.baseStyle,
    required this.rubyStyle,
    required this.reserveRubyRow,
    required this.showReading,
    required this.canTap,
    required this.underlineColor,
    this.onTap,
  });

  final FuriganaSpan span;
  final TextStyle baseStyle;
  final TextStyle rubyStyle;
  final bool reserveRubyRow;
  final bool showReading;
  final bool canTap;
  final Color underlineColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (reserveRubyRow)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: Visibility(
              visible: showReading,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: Text(span.reading ?? '', style: rubyStyle),
            ),
          ),
        DecoratedBox(
          decoration: canTap
              ? BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: underlineColor, width: 1.1),
                  ),
                )
              : const BoxDecoration(),
          child: Text(span.surface, style: baseStyle),
        ),
      ],
    );

    if (onTap == null) {
      return Semantics(
        label: showReading && span.reading != null
            ? '${span.surface}（${span.reading}）'
            : span.surface,
        excludeSemantics: true,
        child: column,
      );
    }
    return Semantics(
      button: true,
      label: span.surface,
      hint: '點兩下顯示振假名',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 36, minHeight: 44),
            child: Align(
              alignment: Alignment.bottomCenter,
              widthFactor: 1,
              heightFactor: 1,
              child: column,
            ),
          ),
        ),
      ),
    );
  }
}
