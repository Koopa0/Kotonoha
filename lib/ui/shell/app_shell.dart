// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/ui/course/course_screen.dart';
import 'package:kotonoha/ui/mastery/mastery_screen.dart';
import 'package:kotonoha/ui/mastery/settings_sheet.dart';
import 'package:kotonoha/ui/navigation/kotonoha_location.dart';
import 'package:kotonoha/ui/practice/practice_screen.dart';
import 'package:kotonoha/ui/search/command_palette_dialog.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/today/today_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _OpenSearchIntent extends Intent {
  const _OpenSearchIntent();
}

class _OpenSettingsIntent extends Intent {
  const _OpenSettingsIntent();
}

class _SelectTabIntent extends Intent {
  const _SelectTabIntent(this.tab);
  final AppTab tab;
}

/// Root 4-pillar adaptive shell (`今日 / 課程 / 練習 / 進度`) with URL-synced
/// state, macOS native `PlatformMenuBar`, global `⌘K` / `⌘,` shortcuts, and
/// state preservation across the 840px layout breakpoint.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    this.location = const KotonohaLocation.today(),
    this.onSelectTab,
    this.onSelectCourseUnit,
    this.clock,
  });

  static const double wideBreakpoint = 840;
  static const double extendedRailBreakpoint = 1040;

  final KotonohaLocation location;
  final ValueChanged<AppTab>? onSelectTab;
  final ValueChanged<String?>? onSelectCourseUnit;
  final DateTime Function()? clock;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const ValueKey<String> _tabContentKey = ValueKey<String>(
    'shell-tab-content',
  );

  late AppTab _fallbackTab;
  String? _fallbackCourseUnitCode;

  @override
  void initState() {
    super.initState();
    _fallbackTab = widget.location.tab;
    _fallbackCourseUnitCode = widget.location.courseUnitCode;
  }

  AppTab get _currentTab =>
      widget.onSelectTab != null ? widget.location.tab : _fallbackTab;

  String? get _currentCourseUnitCode => widget.onSelectCourseUnit != null
      ? widget.location.courseUnitCode
      : _fallbackCourseUnitCode;

  void _selectTab(AppTab tab) {
    if (widget.onSelectTab != null) {
      widget.onSelectTab!(tab);
    } else if (_fallbackTab != tab) {
      setState(() => _fallbackTab = tab);
    }
  }

  void _selectCourseUnitCode(String? unitCode) {
    if (widget.onSelectCourseUnit != null) {
      widget.onSelectCourseUnit!(unitCode);
    } else {
      setState(() {
        _fallbackTab = AppTab.course;
        _fallbackCourseUnitCode = unitCode;
      });
    }
  }

  void _openUnitFromGlobalSearch(LessonUnit unit) {
    // CourseScreen owns presenting the unit (embedded Master-Detail at >=960px
    // or adaptive modal below 960px), keeping global search and URL reload
    // routed through one single path.
    _selectCourseUnitCode(unit.code);
  }

  void _openGlobalSearch() {
    unawaited(
      CommandPaletteDialog.show(
        context,
        onSelectUnit: _openUnitFromGlobalSearch,
      ),
    );
  }

  void _openGlobalSettings() {
    unawaited(SettingsSheet.show(context));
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
    final isMacNative =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;
    final selectedIdx = _currentTab.index;

    final shortcutMap = <ShortcutActivator, Intent>{
      const SingleActivator(LogicalKeyboardKey.keyK, meta: true):
          const _OpenSearchIntent(),
      const SingleActivator(LogicalKeyboardKey.keyK, control: true):
          const _OpenSearchIntent(),
      const SingleActivator(LogicalKeyboardKey.comma, meta: true):
          const _OpenSettingsIntent(),
      const SingleActivator(LogicalKeyboardKey.comma, control: true):
          const _OpenSettingsIntent(),
      // Bind ⌘1–⌘4 on native macOS only so Web browsers keep native tab switch.
      if (isMacNative) ...{
        const SingleActivator(LogicalKeyboardKey.digit1, meta: true):
            const _SelectTabIntent(AppTab.today),
        const SingleActivator(LogicalKeyboardKey.digit2, meta: true):
            const _SelectTabIntent(AppTab.course),
        const SingleActivator(LogicalKeyboardKey.digit3, meta: true):
            const _SelectTabIntent(AppTab.practice),
        const SingleActivator(LogicalKeyboardKey.digit4, meta: true):
            const _SelectTabIntent(AppTab.progress),
      },
    };

    final scaffold = Scaffold(
      body: SafeArea(
        bottom: isWide,
        child: Row(
          children: [
            if (isWide) ...[
              NavigationRail(
                selectedIndex: selectedIdx,
                onDestinationSelected: (i) => _selectTab(AppTab.values[i]),
                extended: extendedRail,
                minWidth: 78,
                minExtendedWidth: 214,
                backgroundColor: scheme.surfaceContainerLow,
                indicatorColor: scheme.primaryContainer,
                labelType: extendedRail
                    ? NavigationRailLabelType.none
                    : NavigationRailLabelType.all,
                leading: _RailBrandHeader(
                  extended: extendedRail,
                  onOpenSearch: _openGlobalSearch,
                ),
                trailing: Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        extendedRail ? 14 : 8,
                        0,
                        extendedRail ? 14 : 8,
                        16,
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
                        onOpenSettings: _openGlobalSettings,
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
                    icon: Icon(Icons.bolt_outlined),
                    selectedIcon: Icon(Icons.bolt_rounded),
                    label: Text('練習'),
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
              child: _WashiTabSwitcher(
                index: selectedIdx,
                children: [
                  TodayScreen(
                    onJumpToCourse: () => _selectTab(AppTab.course),
                    onJumpToPractice: () => _selectTab(AppTab.practice),
                    onOpenSearch: _openGlobalSearch,
                    clock: widget.clock,
                  ),
                  CourseScreen(
                    selectedUnitCode: _currentCourseUnitCode,
                    onSelectUnitCode: _selectCourseUnitCode,
                    onOpenSearch: _openGlobalSearch,
                  ),
                  PracticeScreen(
                    onOpenSearch: _openGlobalSearch,
                    clock: widget.clock,
                  ),
                  MasteryScreen(
                    onJumpToPractice: () => _selectTab(AppTab.practice),
                    onOpenSearch: _openGlobalSearch,
                    clock: widget.clock,
                  ),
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
                selectedIndex: selectedIdx,
                onDestinationSelected: (i) => _selectTab(AppTab.values[i]),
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
                    icon: Icon(Icons.bolt_outlined),
                    selectedIcon: Icon(Icons.bolt_rounded),
                    label: '練習',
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

    final withShortcuts = Shortcuts(
      shortcuts: shortcutMap,
      child: Actions(
        actions: <Type, Action<Intent>>{
          _OpenSearchIntent: CallbackAction<_OpenSearchIntent>(
            onInvoke: (_) {
              _openGlobalSearch();
              return null;
            },
          ),
          _OpenSettingsIntent: CallbackAction<_OpenSettingsIntent>(
            onInvoke: (_) {
              _openGlobalSettings();
              return null;
            },
          ),
          _SelectTabIntent: CallbackAction<_SelectTabIntent>(
            onInvoke: (intent) {
              _selectTab(intent.tab);
              return null;
            },
          ),
        },
        child: Focus(child: scaffold),
      ),
    );

    if (!isMacNative) return withShortcuts;

    return PlatformMenuBar(
      menus: [
        PlatformMenu(
          label: 'Kotonoha',
          menus: [
            const PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.about,
            ),
            PlatformMenuItemGroup(
              members: [
                PlatformMenuItem(
                  label: '偏好設定…',
                  shortcut: const SingleActivator(
                    LogicalKeyboardKey.comma,
                    meta: true,
                  ),
                  onSelected: _openGlobalSettings,
                ),
              ],
            ),
            const PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.servicesSubmenu,
            ),
            const PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.hide,
            ),
            const PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.hideOtherApplications,
            ),
            const PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.showAllApplications,
            ),
            const PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.quit,
            ),
          ],
        ),
        PlatformMenu(
          label: '導覽',
          menus: [
            PlatformMenuItem(
              label: '全域搜尋與動詞反查…',
              shortcut: const SingleActivator(
                LogicalKeyboardKey.keyK,
                meta: true,
              ),
              onSelected: _openGlobalSearch,
            ),
            PlatformMenuItemGroup(
              members: [
                PlatformMenuItem(
                  label: '今日',
                  shortcut: const SingleActivator(
                    LogicalKeyboardKey.digit1,
                    meta: true,
                  ),
                  onSelected: () => _selectTab(AppTab.today),
                ),
                PlatformMenuItem(
                  label: '課程',
                  shortcut: const SingleActivator(
                    LogicalKeyboardKey.digit2,
                    meta: true,
                  ),
                  onSelected: () => _selectTab(AppTab.course),
                ),
                PlatformMenuItem(
                  label: '練習',
                  shortcut: const SingleActivator(
                    LogicalKeyboardKey.digit3,
                    meta: true,
                  ),
                  onSelected: () => _selectTab(AppTab.practice),
                ),
                PlatformMenuItem(
                  label: '進度',
                  shortcut: const SingleActivator(
                    LogicalKeyboardKey.digit4,
                    meta: true,
                  ),
                  onSelected: () => _selectTab(AppTab.progress),
                ),
              ],
            ),
          ],
        ),
        const PlatformMenu(
          label: '檢視',
          menus: [
            PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.toggleFullScreen,
            ),
          ],
        ),
        const PlatformMenu(
          label: '視窗',
          menus: [
            PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.minimizeWindow,
            ),
            PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.zoomWindow,
            ),
            PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.arrangeWindowsInFront,
            ),
          ],
        ),
      ],
      child: withShortcuts,
    );
  }
}

class _WashiTabSwitcher extends StatefulWidget {
  const _WashiTabSwitcher({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  State<_WashiTabSwitcher> createState() => _WashiTabSwitcherState();
}

class _WashiTabSwitcherState extends State<_WashiTabSwitcher>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curved;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: 1,
    );
    _curved = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _opacity = Tween<double>(begin: 0.72, end: 1).animate(_curved);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.012),
      end: Offset.zero,
    ).animate(_curved);
  }

  @override
  void didUpdateWidget(_WashiTabSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1;
      } else {
        unawaited(_controller.forward(from: 0));
      }
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: IndexedStack(index: widget.index, children: widget.children),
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
    required this.onOpenSettings,
  });

  final bool extended;
  final bool isDark;
  final bool quietMode;
  final VoidCallback onToggleTheme;
  final VoidCallback onToggleQuiet;
  final VoidCallback onOpenSettings;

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
          IconButton(
            tooltip: defaultTargetPlatform == TargetPlatform.macOS
                ? '偏好設定與備份（⌘,）'
                : '偏好設定與備份（Ctrl+,）',
            onPressed: onOpenSettings,
            icon: Icon(
              Icons.settings_outlined,
              size: 19,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      );
    }

    return SizedBox(
      width: 186,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Divider(color: palette.hairline, height: 18),
          _SidebarActionRow(
            icon: quietMode
                ? Icons.volume_off_rounded
                : Icons.volume_up_outlined,
            label: quietMode ? '安靜模式：開' : '安靜模式：關',
            active: quietMode,
            onTap: onToggleQuiet,
          ),
          const SizedBox(height: 2),
          _SidebarActionRow(
            icon: isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            label: isDark ? '淺色和紙' : '深色暖墨',
            active: false,
            onTap: onToggleTheme,
          ),
          const SizedBox(height: 2),
          _SidebarActionRow(
            icon: Icons.settings_outlined,
            label: '設定',
            trailingHint: defaultTargetPlatform == TargetPlatform.macOS
                ? '⌘,'
                : 'Ctrl+,',
            active: false,
            onTap: onOpenSettings,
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
    this.trailingHint,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final String? trailingHint;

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
            if (trailingHint != null)
              Text(
                trailingHint!,
                style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
              ),
          ],
        ),
      ),
    );
  }
}

class _RailBrandHeader extends StatelessWidget {
  const _RailBrandHeader({required this.extended, required this.onOpenSearch});

  final bool extended;
  final VoidCallback onOpenSearch;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    if (!extended) {
      return Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 16),
        child: Column(
          children: [
            Container(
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
                  fontWeight: FontWeight.w600,
                  color: scheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 12),
            IconButton(
              tooltip: '搜尋課程・文法・變形（⌘K）',
              onPressed: onOpenSearch,
              icon: const Icon(Icons.search_rounded, size: 20),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      width: 214,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer.withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '言',
                      style: KotonohaTheme.jpTextStyle(
                        context,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '言の葉',
                        style: KotonohaTheme.jpTextStyle(
                          context,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: scheme.primary,
                        ).copyWith(letterSpacing: 0.8, height: 1.1),
                      ),
                      Text(
                        'KOTONOHA',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.6,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Material(
              color: palette.paper,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                onTap: onOpenSearch,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: palette.hairline, width: 0.85),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.search_rounded,
                        size: 16,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '搜尋・反查',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Text(
                        defaultTargetPlatform == TargetPlatform.macOS
                            ? '⌘K'
                            : 'Ctrl+K',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
