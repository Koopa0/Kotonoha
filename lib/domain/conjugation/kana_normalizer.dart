// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

/// Normalizes typed Japanese answers so keyboard mode stays fair and forgiving.
abstract final class KanaNormalizer {
  static final RegExp _ignoredChars = RegExp(r'[\s\u3000。、！？!?.,・「」『』（）()]');

  /// Normalizes whitespace/punctuation and folds katakana to hiragana.
  static String normalize(String input) {
    final cleaned = input.trim().replaceAll(_ignoredChars, '');
    final buffer = StringBuffer();
    for (final rune in cleaned.runes) {
      // Katakana range U+30A1..U+30F6 -> Hiragana U+3041..U+3096.
      if (rune >= 0x30A1 && rune <= 0x30F6) {
        buffer.writeCharCode(rune - 0x60);
      } else {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }

  /// Returns true if [userInput] matches any candidate in [accepted].
  static bool matchesAny(String userInput, Iterable<String> accepted) {
    final normalizedInput = normalize(userInput);
    if (normalizedInput.isEmpty) return false;
    for (final candidate in accepted) {
      if (normalize(candidate) == normalizedInput) return true;
    }
    return false;
  }
}
