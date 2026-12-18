// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/ui/course/course_screen.dart';
import 'package:kotonoha/ui/mastery/mastery_screen.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/today/today_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Root 3-tab adaptive shell preserving each tab's scroll state without
/// guilt-inducing notification badges: bottom NavigationBar on compact screens
/// and a tonal editorial sidebar NavigationRail on desktop/web (`>= 840px`).
class AppShell extends StatefulWidget {
  const AppShell({super.key, this.clock});

  static const double wideBreakpoint = 840;
  static const double extendedRailBreakpoint = 1040;

  final DateTime Function()? clock;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const ValueKey<String> _tabContentKey = ValueKey<String>(
    'shell-tab-content',
  );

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
    final settingsRepo = context.watch<SettingsRepository>();
    final settings = settingsRepo.settings;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Keep a single stable Scaffold > SafeArea > Row > Expanded > IndexedStack
    // subtree across the 840px breakpoint so tab state and scroll positions
    // survive window resizing without remounting.
    return Scaffold(
      body: SafeArea(
        bottom: isWide,
        child: Row(
          children: [
            if (isWide) ...[
              NavigationRail(
                selectedIndex: _selectedIndex,
                onDestinationSelected: _selectTab,
                extended: extendedRail,
                minWidth: 78,
                minExtendedWidth: 212,
                backgroundColor: scheme.surfaceContainerLow,
                indicatorColor: scheme.primaryContainer,
                labelType: extendedRail
                    ? NavigationRailLabelType.none
                    : NavigationRailLabelType.all,
                leading: _RailBrandHeader(extended: extendedRail),
                trailing: Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        extendedRail ? 14 : 8,
                        0,
                        extendedRail ? 14 : 8,
                        18,
                      ),
                      child: _RailUtilityFooter(
                        extended: extendedRail,
                        isDark: isDark,
                        quietMode: settings.quietMode,
                        onToggleTheme: () => unawaited(
                          settingsRepo.update(
                            settings.copyWith(
                              theme: isDark
                                  ? AppThemePreference.light
                                  : AppThemePreference.dark,
                            ),
                          ),
                        ),
                        onToggleQuiet: () => unawaited(
                          settingsRepo.update(
                            settings.copyWith(quietMode: !settings.quietMode),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                selectedIconTheme: IconThemeData(
                  color: scheme.primary,
                  size: 21,
                ),
                unselectedIconTheme: IconThemeData(
                  color: scheme.onSurfaceVariant,
                  size: 21,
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
            ],
            Expanded(
              key: _tabContentKey,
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
          ],
        ),
      ),
      bottomNavigationBar: isWide
          ? null
          : DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: palette.hairline, width: 0.8),
                ),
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

class _RailUtilityFooter extends StatelessWidget {
  const _RailUtilityFooter({
    required this.extended,
    required this.isDark,
    required this.quietMode,
    required this.onToggleTheme,
    required this.onToggleQuiet,
  });

  final bool extended;
  final bool isDark;
  final bool quietMode;
  final VoidCallback onToggleTheme;
  final VoidCallback onToggleQuiet;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);

    if (!extended) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: quietMode ? '關閉安靜模式' : '開啟安靜模式',
            onPressed: onToggleQuiet,
            icon: Icon(
              quietMode ? Icons.volume_off_rounded : Icons.volume_up_outlined,
              size: 19,
              color: quietMode ? scheme.primary : scheme.onSurfaceVariant,
            ),
          ),
          IconButton(
            tooltip: isDark ? '切換為淺色和紙' : '切換為深色暖墨',
            onPressed: onToggleTheme,
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              size: 19,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      );
    }

    return SizedBox(
      width: 184,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Divider(color: palette.hairline, height: 20),
          _SidebarActionRow(
            icon: quietMode
                ? Icons.volume_off_rounded
                : Icons.volume_up_outlined,
            label: quietMode ? '安靜模式：開' : '安靜模式：關',
            active: quietMode,
            onTap: onToggleQuiet,
          ),
          const SizedBox(height: 4),
          _SidebarActionRow(
            icon: isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            label: isDark ? '切換淺色和紙' : '切換深色暖墨',
            active: false,
            onTap: onToggleTheme,
          ),
        ],
      ),
    );
  }
}

class _SidebarActionRow extends StatelessWidget {
  const _SidebarActionRow({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          children: [
            Icon(
              icon,
              size: 17,
              color: active ? scheme.primary : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? scheme.primary : scheme.onSurfaceVariant,
                ),
              ),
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
    final palette = KotonohaPalette.of(context);
    if (!extended) {
      return Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 20),
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: scheme.primaryContainer.withValues(alpha: 0.72),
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
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  '言',
                  style: KotonohaTheme.jpTextStyle(
                    context,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: scheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '言の葉',
                    style: KotonohaTheme.jpTextStyle(
                      context,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ).copyWith(letterSpacing: 1.0, height: 1.1),
                  ),
                  Text(
                    'KOTONOHA',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.6,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: 32,
            height: 1.5,
            color: palette.komorebi.withValues(alpha: 0.8),
          ),
        ],
      ),
    );
  }
}
