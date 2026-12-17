// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/domain/models/drill_item.dart';

/// Parses inline ruby markup (`漢字[かな]`) into displayable [FuriganaSpan]s.
///
/// The kanji/surface preceding `[reading]` is captured greedily across CJK
/// ideographs, iteration marks (`々`), and katakana/hiragana immediately
/// grouped inside an optional brace `{...}` if mixed characters need one ruby.
/// Example: `私[わたし]は 学生[がくせい]です。`
abstract final class FuriganaParser {
  static final RegExp _tokenPattern = RegExp(
    r'(?:\{([^{}]+)\}|([\u4E00-\u9FFF\u3400-\u4DBF々ヶ]+))\[([^\[\]]+)\]',
  );

  /// Splits [markup] into plain text and ruby spans.
  static List<FuriganaSpan> parse(String markup) {
    if (markup.isEmpty) return const [];
    final spans = <FuriganaSpan>[];
    var cursor = 0;

    for (final match in _tokenPattern.allMatches(markup)) {
      if (match.start > cursor) {
        spans.add(FuriganaSpan(surface: markup.substring(cursor, match.start)));
      }
      final surface = match.group(1) ?? match.group(2)!;
      final reading = match.group(3)!;
      spans.add(FuriganaSpan(surface: surface, reading: reading));
      cursor = match.end;
    }

    if (cursor < markup.length) {
      spans.add(FuriganaSpan(surface: markup.substring(cursor)));
    }
    return List<FuriganaSpan>.unmodifiable(spans);
  }

  /// Returns plain written Japanese with all `[reading]` annotations stripped.
  static String stripToWritten(String markup) {
    final buffer = StringBuffer();
    for (final span in parse(markup)) {
      buffer.write(span.surface);
    }
    return buffer.toString();
  }

  /// Returns kana-only reading by replacing annotated surfaces with their ruby.
  static String toReading(String markup) {
    final buffer = StringBuffer();
    for (final span in parse(markup)) {
      buffer.write(span.reading ?? span.surface);
    }
    return buffer.toString();
  }

  /// Validates that [markup] has no stray unbalanced brackets or empty ruby.
  static bool isValidMarkup(String markup) {
    var depth = 0;
    for (var i = 0; i < markup.length; i++) {
      final ch = markup[i];
      if (ch == '[') {
        depth++;
        if (depth > 1) return false;
        if (i + 1 >= markup.length || markup[i + 1] == ']') return false;
      } else if (ch == ']') {
        depth--;
        if (depth < 0) return false;
      }
    }
    if (depth != 0) return false;
    // After stripping valid matches, no `[` or `]` should remain.
    final remainder = markup.replaceAll(_tokenPattern, '');
    return !remainder.contains('[') && !remainder.contains(']');
  }
}
