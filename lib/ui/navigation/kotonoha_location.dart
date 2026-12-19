// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:material_ui/material_ui.dart';

/// Top-level 4-pillar navigation destinations shared across Mobile, macOS, and Web.
enum AppTab {
  today,
  course,
  practice,
  progress;

  String get segment => switch (this) {
    AppTab.today => 'today',
    AppTab.course => 'course',
    AppTab.practice => 'practice',
    AppTab.progress => 'progress',
  };

  String get labelZh => switch (this) {
    AppTab.today => '今日',
    AppTab.course => '課程',
    AppTab.practice => '練習',
    AppTab.progress => '進度',
  };
}

/// Immutable URL-backed navigation state supporting static-site hash URLs on
/// Web (`/#/today`, `/#/course/L14`, `/#/practice`, `/#/progress`).
@immutable
class KotonohaLocation {
  const KotonohaLocation({required this.tab, this.courseUnitCode});

  const KotonohaLocation.today() : tab = AppTab.today, courseUnitCode = null;

  factory KotonohaLocation.fromUri(Uri uri) {
    final segments = uri.pathSegments
        .where((s) => s.isNotEmpty)
        .toList(growable: false);
    if (segments.isEmpty) return const KotonohaLocation.today();
    return switch ([segments.first.toLowerCase(), ...segments.skip(1)]) {
      ['today', ...] => const KotonohaLocation.today(),
      ['course', final unitCode, ...] => KotonohaLocation(
        tab: AppTab.course,
        courseUnitCode: unitCode.toUpperCase(),
      ),
      ['course'] => const KotonohaLocation(tab: AppTab.course),
      ['practice', ...] => const KotonohaLocation(tab: AppTab.practice),
      ['progress', ...] => const KotonohaLocation(tab: AppTab.progress),
      _ => const KotonohaLocation.today(),
    };
  }

  final AppTab tab;
  final String? courseUnitCode;

  Uri toUri() {
    if (tab == AppTab.course &&
        courseUnitCode != null &&
        courseUnitCode!.isNotEmpty) {
      return Uri(pathSegments: ['', 'course', courseUnitCode!]);
    }
    return Uri(pathSegments: ['', tab.segment]);
  }

  @override
  bool operator ==(Object other) =>
      other is KotonohaLocation &&
      other.tab == tab &&
      other.courseUnitCode == courseUnitCode;

  @override
  int get hashCode => Object.hash(tab, courseUnitCode);
}

/// Parses and serializes [KotonohaLocation] to browser URLs without external
/// router packages or server-side rewrite requirements.
class KotonohaRouteParser extends RouteInformationParser<KotonohaLocation> {
  const KotonohaRouteParser();

  @override
  Future<KotonohaLocation> parseRouteInformation(
    RouteInformation routeInformation,
  ) async {
    return KotonohaLocation.fromUri(routeInformation.uri);
  }

  @override
  RouteInformation restoreRouteInformation(KotonohaLocation configuration) {
    return RouteInformation(uri: configuration.toUri());
  }
}

/// Pure-Flutter RouterDelegate keeping browser history, reload, and deep links
/// synced with [AppShell] across Android, iOS, macOS, and Web.
class KotonohaRouterDelegate extends RouterDelegate<KotonohaLocation>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<KotonohaLocation> {
  KotonohaRouterDelegate({
    required this.shellBuilder,
    KotonohaLocation initial = const KotonohaLocation.today(),
  }) : _location = initial;

  final Widget Function(
    BuildContext context,
    KotonohaLocation location,
    ValueChanged<AppTab> onSelectTab,
    ValueChanged<String?> onSelectCourseUnit,
  )
  shellBuilder;

  @override
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  KotonohaLocation _location;

  @override
  KotonohaLocation get currentConfiguration => _location;

  void selectTab(AppTab tab) {
    final next = tab == AppTab.course
        ? KotonohaLocation(
            tab: AppTab.course,
            courseUnitCode: _location.courseUnitCode,
          )
        : KotonohaLocation(tab: tab);
    if (next == _location) return;
    _location = next;
    notifyListeners();
  }

  void selectCourseUnit(String? unitCode) {
    final normalized = unitCode?.trim().toUpperCase();
    final next = KotonohaLocation(
      tab: AppTab.course,
      courseUnitCode: normalized == null || normalized.isEmpty
          ? null
          : normalized,
    );
    if (next == _location) return;
    _location = next;
    notifyListeners();
  }

  @override
  Future<void> setNewRoutePath(KotonohaLocation configuration) async {
    _location = configuration;
  }

  @override
  Widget build(BuildContext context) {
    return Navigator(
      key: navigatorKey,
      pages: [
        MaterialPage<void>(
          key: const ValueKey<String>('kotonoha-root-shell'),
          child: Builder(
            builder: (ctx) =>
                shellBuilder(ctx, _location, selectTab, selectCourseUnit),
          ),
        ),
      ],
      onDidRemovePage: (page) {},
    );
  }
}
