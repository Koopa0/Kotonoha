// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kotonoha/main.dart' as app;
import 'package:material_ui/material_ui.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('app launches on Today tab with bundled J1–J4 curriculum', (
    tester,
  ) async {
    final widget = await app.bootstrap();
    await tester.pumpWidget(widget);
    await tester.pumpAndSettle();

    expect(find.text('預習學習卡'), findsOneWidget);
    expect(find.text('5 題暖身練習'), findsOneWidget);
    expect(find.text('輕鬆複習'), findsOneWidget);
    expect(find.text('動詞活用'), findsOneWidget);
  });

  testWidgets('real navigation: Today → Lesson Learn Cards → Warm-up Drill', (
    tester,
  ) async {
    final widget = await app.bootstrap();
    await tester.pumpWidget(widget);
    await tester.pumpAndSettle();

    await tester.tap(find.text('預習學習卡'));
    await tester.pumpAndSettle();
    expect(find.text('這一課要學什麼？'), findsOneWidget);

    await tester.tap(find.text('下一張'));
    await tester.pumpAndSettle();
    expect(find.text('N1 は N2 です'), findsOneWidget);

    await tester.tap(find.byTooltip('離開學習'));
    await tester.pumpAndSettle();
    expect(find.text('繼續學習'), findsOneWidget);

    await tester.tap(find.text('5 題暖身練習'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 / 5'), findsOneWidget);
  });

  testWidgets(
    'real navigation: Course J1–J4 roadmap, Practice hub, SearchAnchor, and Progress tab',
    (tester) async {
      final widget = await app.bootstrap();
      await tester.pumpWidget(widget);
      await tester.pumpAndSettle();

      await tester.tap(find.text('課程'));
      await tester.pumpAndSettle();
      expect(find.text('J1'), findsOneWidget);
      expect(find.text('J4'), findsOneWidget);

      await tester.tap(find.byType(SearchBar));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, '食べる');
      await tester.pumpAndSettle();
      expect(find.textContaining('食べる'), findsWidgets);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await tester.tap(find.text('練習'));
      await tester.pumpAndSettle();
      expect(find.text('跨課混淆專練'), findsOneWidget);
      expect(find.text('は・が・も・の'), findsOneWidget);

      await tester.tap(find.text('進度'));
      await tester.pumpAndSettle();
      expect(find.text('學習進度'), findsOneWidget);
    },
  );
}
