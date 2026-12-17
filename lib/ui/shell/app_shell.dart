// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/ui/course/course_screen.dart';
import 'package:kotonoha/ui/mastery/mastery_screen.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/today/today_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Root 3-tab MD3 NavigationBar shell preserving each tab's scroll state.
class AppShell extends StatefulWidget {
  const AppShell({super.key, this.clock});

  final DateTime Function()? clock;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  void _selectTab(int index) {
    if (_selectedIndex == index) return;
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final palette = KotonohaPalette.of(context);
    final unresolvedMistakes = context.select<StudyProgressRepository, int>(
      (repo) => repo.progress.unresolvedMistakes.length,
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            TodayScreen(
              onJumpToCourse: () => _selectTab(1),
              clock: widget.clock,
            ),
            const CourseScreen(),
            MasteryScreen(clock: widget.clock),
          ],
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: palette.hairline)),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _selectTab,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.today_outlined),
              selectedIcon: Icon(Icons.today_rounded),
              label: '今日',
            ),
            const NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book_rounded),
              label: '課程',
            ),
            NavigationDestination(
              icon: Badge.count(
                count: unresolvedMistakes,
                isLabelVisible: unresolvedMistakes > 0,
                child: const Icon(Icons.insights_outlined),
              ),
              selectedIcon: Badge.count(
                count: unresolvedMistakes,
                isLabelVisible: unresolvedMistakes > 0,
                child: const Icon(Icons.insights_rounded),
              ),
              label: '進度',
            ),
          ],
        ),
      ),
    );
  }
}
