// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/ui/course/course_screen.dart';
import 'package:kotonoha/ui/mastery/mastery_screen.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/today/today_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Root 3-tab adaptive shell preserving each tab's scroll state without
/// guilt-inducing notification badges: bottom NavigationBar on compact screens
/// and an editorial NavigationRail on desktop/web widths (`>= 840px`).
class AppShell extends StatefulWidget {
  const AppShell({super.key, this.clock});

  static const double wideBreakpoint = 840;
  static const double extendedRailBreakpoint = 1080;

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
    final scheme = Theme.of(context).colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= AppShell.wideBreakpoint;
    final extendedRail = width >= AppShell.extendedRailBreakpoint;

    final tabStack = IndexedStack(
      index: _selectedIndex,
      children: [
        TodayScreen(onJumpToCourse: () => _selectTab(1), clock: widget.clock),
        const CourseScreen(),
        MasteryScreen(clock: widget.clock),
      ],
    );

    if (isWide) {
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              NavigationRail(
                selectedIndex: _selectedIndex,
                onDestinationSelected: _selectTab,
                extended: extendedRail,
                minWidth: 80,
                minExtendedWidth: 188,
                backgroundColor: palette.paper,
                indicatorColor: scheme.primaryContainer,
                labelType: extendedRail
                    ? NavigationRailLabelType.none
                    : NavigationRailLabelType.all,
                leading: _RailBrandHeader(extended: extendedRail),
                selectedIconTheme: IconThemeData(
                  color: scheme.primary,
                  size: 22,
                ),
                unselectedIconTheme: IconThemeData(
                  color: scheme.onSurfaceVariant,
                  size: 22,
                ),
                selectedLabelTextStyle: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: scheme.primary,
                ),
                unselectedLabelTextStyle: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: scheme.onSurfaceVariant,
                ),
                destinations: const [
                  NavigationRailDestination(
                    icon: Icon(Icons.wb_sunny_outlined),
                    selectedIcon: Icon(Icons.wb_sunny_rounded),
                    label: Text('今日'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.menu_book_outlined),
                    selectedIcon: Icon(Icons.menu_book_rounded),
                    label: Text('課程'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.auto_graph_outlined),
                    selectedIcon: Icon(Icons.auto_graph_rounded),
                    label: Text('進度'),
                  ),
                ],
              ),
              VerticalDivider(
                width: 1,
                thickness: 0.8,
                color: palette.hairline,
              ),
              Expanded(child: tabStack),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(bottom: false, child: tabStack),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: palette.hairline, width: 0.8)),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _selectTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.wb_sunny_outlined),
              selectedIcon: Icon(Icons.wb_sunny_rounded),
              label: '今日',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book_rounded),
              label: '課程',
            ),
            NavigationDestination(
              icon: Icon(Icons.auto_graph_outlined),
              selectedIcon: Icon(Icons.auto_graph_rounded),
              label: '進度',
            ),
          ],
        ),
      ),
    );
  }
}

class _RailBrandHeader extends StatelessWidget {
  const _RailBrandHeader({required this.extended});

  final bool extended;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (!extended) {
      return Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 20),
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: scheme.primaryContainer.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '言',
            style: KotonohaTheme.jpTextStyle(
              context,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: scheme.primary,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '言の葉',
            style: KotonohaTheme.jpTextStyle(
              context,
              fontSize: 21,
              fontWeight: FontWeight.w700,
              color: scheme.primary,
            ).copyWith(letterSpacing: 1.2),
          ),
          const SizedBox(height: 3),
          Text(
            'KOTONOHA',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.8,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
