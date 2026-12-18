// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

/// Normalizes typed Japanese answers (including optional Romaji-to-Hiragana
/// conversion) so keyboard mode stays fast and forgiving on any IME.
abstract final class KanaNormalizer {
  static final RegExp _ignoredChars = RegExp(r'[\s\u3000。、！？!?.,・「」『』（）()]');
  static final RegExp _hasLatin = RegExp('[A-Za-z]');

  static const Map<String, String> _romajiTable = {
    // 3-char yoon / sokuon-adjacent digraphs
    'kya': 'きゃ', 'kyu': 'きゅ', 'kyo': 'きょ',
    'sha': 'しゃ', 'shu': 'しゅ', 'sho': 'しょ',
    'sya': 'しゃ', 'syu': 'しゅ', 'syo': 'しょ',
    'cha': 'ちゃ', 'chu': 'ちゅ', 'cho': 'ちょ',
    'tya': 'ちゃ', 'tyu': 'ちゅ', 'tyo': 'ちょ',
    'nya': 'にゃ', 'nyu': 'にゅ', 'nyo': 'にょ',
    'hya': 'ひゃ', 'hyu': 'ひゅ', 'hyo': 'ひょ',
    'mya': 'みゃ', 'myu': 'みゅ', 'myo': 'みょ',
    'rya': 'りゃ', 'ryu': 'りゅ', 'ryo': 'りょ',
    'gya': 'ぎゃ', 'gyu': 'ぎゅ', 'gyo': 'ぎょ',
    'bya': 'びゃ', 'byu': 'びゅ', 'byo': 'びょ',
    'pya': 'ぴゃ', 'pyu': 'ぴゅ', 'pyo': 'ぴょ',
    'jya': 'じゃ', 'jyu': 'じゅ', 'jyo': 'じょ',
    'zya': 'じゃ', 'zyu': 'じゅ', 'zyo': 'じょ',
    'dya': 'ぢゃ', 'dyu': 'ぢゅ', 'dyo': 'ぢょ',
    'she': 'しぇ', 'che': 'ちぇ', 'je': 'じぇ',
    'shi': 'し', 'chi': 'ち', 'tsu': 'つ',
    'xtu': 'っ', 'ltu': 'っ', 'xtsu': 'っ', 'ltsu': 'っ',
    // 2-char kana
    'ka': 'か', 'ki': 'き', 'ku': 'く', 'ke': 'け', 'ko': 'こ',
    'sa': 'さ', 'si': 'し', 'su': 'す', 'se': 'せ', 'so': 'そ',
    'ta': 'た', 'ti': 'ち', 'tu': 'つ', 'te': 'て', 'to': 'と',
    'na': 'な', 'ni': 'に', 'nu': 'ぬ', 'ne': 'ね', 'no': 'の',
    'ha': 'は', 'hi': 'ひ', 'fu': 'ふ', 'hu': 'ふ', 'he': 'へ', 'ho': 'ほ',
    'fa': 'ふぁ', 'fi': 'ふぃ', 'fe': 'ふぇ', 'fo': 'ふぉ',
    'ma': 'ま', 'mi': 'み', 'mu': 'む', 'me': 'め', 'mo': 'も',
    'ya': 'や', 'yu': 'ゆ', 'yo': 'よ',
    'ra': 'ら', 'ri': 'り', 'ru': 'る', 're': 'れ', 'ro': 'ろ',
    'wa': 'わ', 'wi': 'うぃ', 'we': 'うぇ', 'wo': 'を',
    'ga': 'が', 'gi': 'ぎ', 'gu': 'ぐ', 'ge': 'げ', 'go': 'ご',
    'za': 'ざ', 'ji': 'じ', 'zi': 'じ', 'zu': 'ず', 'ze': 'ぜ', 'zo': 'ぞ',
    'da': 'だ', 'di': 'ぢ', 'du': 'づ', 'de': 'で', 'do': 'ど',
    'ba': 'ば', 'bi': 'び', 'bu': 'ぶ', 'be': 'べ', 'bo': 'ぼ',
    'pa': 'ぱ', 'pi': 'ぴ', 'pu': 'ぷ', 'pe': 'ぺ', 'po': 'ぽ',
    'ja': 'じゃ', 'ju': 'じゅ', 'jo': 'じょ',
    'nn': 'ん', "n'": 'ん',
    // 1-char vowels
    'a': 'あ', 'i': 'い', 'u': 'う', 'e': 'え', 'o': 'お',
  };

  /// Converts ASCII Romaji (e.g. `itte`, `kawanai`, `tabesaserareru`) into
  /// hiragana while leaving existing kana/kanji untouched.
  static String romajiToHiragana(String input) {
    if (!_hasLatin.hasMatch(input)) return input;
    final lower = input.toLowerCase();
    final out = StringBuffer();
    var i = 0;
    while (i < lower.length) {
      final ch = lower[i];
      // Sokuon (doubled consonant like tt, kk, ss, pp, cc — not nn/vowels).
      if (i + 1 < lower.length &&
          ch == lower[i + 1] &&
          _isSokuonConsonant(ch)) {
        out.write('っ');
        i++;
        continue;
      }
      // Special `tch` -> `っち` (e.g. `matcha`).
      if (i + 2 < lower.length && lower.substring(i, i + 3) == 'tch') {
        out.write('っ');
        i++;
        continue;
      }

      // Avoid greedily consuming `nn` in words like `konnichiwa` / `minna`:
      // emit `ん` for the first `n` and let the second `n` start `ni`/`na`/etc.
      if (ch == 'n' && i + 1 < lower.length && lower[i + 1] == 'n') {
        final afterSecond = i + 2 < lower.length ? lower[i + 2] : '';
        if (afterSecond.isNotEmpty && 'aiueoy'.contains(afterSecond)) {
          out.write('ん');
          i++;
          continue;
        }
      }

      var matched = false;
      for (final len in const [4, 3, 2, 1]) {
        if (i + len <= lower.length) {
          final slice = lower.substring(i, i + len);
          final kana = _romajiTable[slice];
          if (kana != null) {
            out.write(kana);
            i += len;
            matched = true;
            break;
          }
        }
      }
      if (matched) continue;

      // Single `n` followed by a non-vowel/non-y char, space, punctuation, or
      // end of string -> `ん`.
      if (ch == 'n') {
        final next = i + 1 < lower.length ? lower[i + 1] : '';
        if (next.isEmpty || (!'aiueoy'.contains(next) && next != 'n')) {
          out.write('ん');
          i++;
          continue;
        }
      }

      out.write(ch);
      i++;
    }
    return out.toString();
  }

  static bool _isSokuonConsonant(String ch) =>
      'bcdfghjklmpqrstvwxz'.contains(ch);

  /// Normalizes whitespace/punctuation, converts Romaji if present, and folds
  /// katakana to hiragana.
  static String normalize(String input) {
    final converted = romajiToHiragana(input);
    final cleaned = converted.trim().replaceAll(_ignoredChars, '');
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
