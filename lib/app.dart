// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/ui/shell/app_shell.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/widgets/washi_scaffold.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Root widget for Kotonoha with MD3 light/dark editorial themes.
class KotonohaApp extends StatelessWidget {
  const KotonohaApp({super.key, this.clock});

  static const Locale _locale = Locale('zh', 'TW');

  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context) {
    final settingsRepo = context.watch<SettingsRepository>();
    final preset = settingsRepo.settings.palette;
    final themeMode = switch (settingsRepo.settings.theme) {
      AppThemePreference.system => ThemeMode.system,
      AppThemePreference.light => ThemeMode.light,
      AppThemePreference.dark => ThemeMode.dark,
    };

    return MaterialApp(
      title: '言の葉',
      debugShowCheckedModeBanner: false,
      theme: KotonohaTheme.light(preset: preset),
      darkTheme: KotonohaTheme.dark(preset: preset),
      themeMode: themeMode,
      locale: _locale,
      supportedLocales: const [_locale],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        final brightness = Theme.of(context).brightness;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: KotonohaTheme.overlayFor(brightness),
          child: WashiBackdrop(child: child ?? const SizedBox.shrink()),
        );
      },
      home: AppShell(clock: clock),
    );
  }
}
