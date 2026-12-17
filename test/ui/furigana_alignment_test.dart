// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:flutter_test/flutter_test.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/widgets/furigana_text.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'kanji base aligns flush with sibling plain kana instead of sinking below baseline',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: KotonohaTheme.dark(),
          home: const Scaffold(
            body: Center(
              child: SizedBox(
                width: 360,
                child: FuriganaText(
                  'つばさ航空[こうくう]の',
                  fontSize: 24,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ),
      );

      final kanaBottom = tester.getBottomLeft(find.text('さ')).dy;
      final kanjiBottom = tester.getBottomLeft(find.text('航空')).dy;
      final rubyBottom = tester.getBottomLeft(find.text('こうくう')).dy;
      final kanjiTop = tester.getTopLeft(find.text('航空')).dy;

      // Kanji base must share the exact same horizontal line as sibling kana.
      expect((kanjiBottom - kanaBottom).abs(), lessThanOrEqualTo(1.5));
      // Ruby reading must float strictly above its kanji.
      expect(rubyBottom, lessThanOrEqualTo(kanjiTop + 1.0));
    },
  );
}
