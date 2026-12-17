// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:flutter/services.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:material_ui/material_ui.dart';

/// Material 3 foundation paired with 3 curated Japanese craft palettes.
abstract final class KotonohaTheme {
  static const String jpFontFamily = 'KleeOne';

  /// Textbook-handwriting style for featured Japanese prompts and sentences.
  static TextStyle jpTextStyle(
    BuildContext context, {
    double fontSize = 24,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.5,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: jpFontFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      color: color ?? Theme.of(context).colorScheme.onSurface,
    );
  }

  static SystemUiOverlayStyle overlayFor(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: isDark
          ? Brightness.light
          : Brightness.dark,
    );
  }

  static ThemeData light({PalettePreset preset = PalettePreset.celadon}) {
    final palette = KotonohaPalette.forPreset(
      preset,
      brightness: Brightness.light,
    );
    final scheme = switch (preset) {
      PalettePreset.celadon => const ColorScheme(
        brightness: Brightness.light,
        primary: Color(0xFF2E524A),
        onPrimary: Color(0xFFFFFFFF),
        primaryContainer: Color(0xFFDCECE7),
        onPrimaryContainer: Color(0xFF1A3832),
        secondary: Color(0xFF4F6B64),
        onSecondary: Color(0xFFFFFFFF),
        secondaryContainer: Color(0xFFE4ECE9),
        onSecondaryContainer: Color(0xFF283D37),
        tertiary: Color(0xFF9A732A),
        onTertiary: Color(0xFFFFFFFF),
        tertiaryContainer: Color(0xFFF6ECD7),
        onTertiaryContainer: Color(0xFF4A340E),
        error: Color(0xFFBA5142),
        onError: Color(0xFFFFFFFF),
        errorContainer: Color(0xFFF8E5E1),
        onErrorContainer: Color(0xFF6B241A),
        surface: Color(0xFFF2F5F3),
        onSurface: Color(0xFF222D28),
        onSurfaceVariant: Color(0xFF5D6B64),
        outline: Color(0xFFB5C4BC),
        outlineVariant: Color(0xFFD9E3DD),
        shadow: Color(0xFF14211B),
        scrim: Color(0xFF000000),
        inverseSurface: Color(0xFF222D28),
        onInverseSurface: Color(0xFFEAF0EC),
        inversePrimary: Color(0xFF8CC4B6),
        surfaceContainerLowest: Color(0xFFFFFFFF),
        surfaceContainerLow: Color(0xFFF8FBF9),
        surfaceContainer: Color(0xFFFBFDFC),
        surfaceContainerHigh: Color(0xFFE8F0EC),
        surfaceContainerHighest: Color(0xFFDDE7E2),
      ),
      PalettePreset.aizome => const ColorScheme(
        brightness: Brightness.light,
        primary: Color(0xFF2C4673),
        onPrimary: Color(0xFFFFFFFF),
        primaryContainer: Color(0xFFDDE6F6),
        onPrimaryContainer: Color(0xFF182C4E),
        secondary: Color(0xFF4C5E7A),
        onSecondary: Color(0xFFFFFFFF),
        secondaryContainer: Color(0xFFE4E9F2),
        onSecondaryContainer: Color(0xFF253247),
        tertiary: Color(0xFF966E32),
        onTertiary: Color(0xFFFFFFFF),
        tertiaryContainer: Color(0xFFF5ECDD),
        onTertiaryContainer: Color(0xFF473210),
        error: Color(0xFFBA4E48),
        onError: Color(0xFFFFFFFF),
        errorContainer: Color(0xFFF8E5E4),
        onErrorContainer: Color(0xFF69201C),
        surface: Color(0xFFF2F4F8),
        onSurface: Color(0xFF1D2432),
        onSurfaceVariant: Color(0xFF596478),
        outline: Color(0xFFB4C0D4),
        outlineVariant: Color(0xFFD8DFEB),
        shadow: Color(0xFF101828),
        scrim: Color(0xFF000000),
        inverseSurface: Color(0xFF1D2432),
        onInverseSurface: Color(0xFFEAF0F8),
        inversePrimary: Color(0xFF8DB2EA),
        surfaceContainerLowest: Color(0xFFFFFFFF),
        surfaceContainerLow: Color(0xFFF7F9FC),
        surfaceContainer: Color(0xFFFAFBFD),
        surfaceContainerHigh: Color(0xFFE7ECF5),
        surfaceContainerHighest: Color(0xFFDCE3F0),
      ),
      PalettePreset.akane => const ColorScheme(
        brightness: Brightness.light,
        primary: Color(0xFF8F3E32),
        onPrimary: Color(0xFFFFFFFF),
        primaryContainer: Color(0xFFF5E1DC),
        onPrimaryContainer: Color(0xFF4F1D16),
        secondary: Color(0xFF725B52),
        onSecondary: Color(0xFFFFFFFF),
        secondaryContainer: Color(0xFFEFE6E0),
        onSecondaryContainer: Color(0xFF3E2E28),
        tertiary: Color(0xFF946924),
        onTertiary: Color(0xFFFFFFFF),
        tertiaryContainer: Color(0xFFF4E9D4),
        onTertiaryContainer: Color(0xFF46300C),
        error: Color(0xFFB84234),
        onError: Color(0xFFFFFFFF),
        errorContainer: Color(0xFFF8E2DF),
        onErrorContainer: Color(0xFF681E16),
        surface: Color(0xFFF7F3EE),
        onSurface: Color(0xFF2B221E),
        onSurfaceVariant: Color(0xFF6D5E57),
        outline: Color(0xFFCBBFB4),
        outlineVariant: Color(0xFFE5DCD2),
        shadow: Color(0xFF241812),
        scrim: Color(0xFF000000),
        inverseSurface: Color(0xFF2B221E),
        onInverseSurface: Color(0xFFF5EFE8),
        inversePrimary: Color(0xFFE59789),
        surfaceContainerLowest: Color(0xFFFFFFFF),
        surfaceContainerLow: Color(0xFFFAF7F3),
        surfaceContainer: Color(0xFFFDFBF8),
        surfaceContainerHigh: Color(0xFFF0E8DF),
        surfaceContainerHighest: Color(0xFFE6DDD2),
      ),
    };
    return _buildTheme(scheme: scheme, palette: palette);
  }

  static ThemeData dark({PalettePreset preset = PalettePreset.celadon}) {
    final palette = KotonohaPalette.forPreset(
      preset,
      brightness: Brightness.dark,
    );
    final scheme = switch (preset) {
      PalettePreset.celadon => const ColorScheme(
        brightness: Brightness.dark,
        primary: Color(0xFF7EC0B0),
        onPrimary: Color(0xFF0C231E),
        primaryContainer: Color(0xFF1F3B34),
        onPrimaryContainer: Color(0xFFCBECE3),
        secondary: Color(0xFF9AB8B0),
        onSecondary: Color(0xFF142924),
        secondaryContainer: Color(0xFF22332E),
        onSecondaryContainer: Color(0xFFD2E4DF),
        tertiary: Color(0xFFE2BE74),
        onTertiary: Color(0xFF2B200B),
        tertiaryContainer: Color(0xFF382C16),
        onTertiaryContainer: Color(0xFFF5E3BA),
        error: Color(0xFFE78C7C),
        onError: Color(0xFF3A120C),
        errorContainer: Color(0xFF42211C),
        onErrorContainer: Color(0xFFFBDAD4),
        surface: Color(0xFF101614),
        onSurface: Color(0xFFE7EDE9),
        onSurfaceVariant: Color(0xFF9AA9A1),
        outline: Color(0xFF4A5B53),
        outlineVariant: Color(0xFF273530),
        shadow: Color(0xFF000000),
        scrim: Color(0xFF000000),
        inverseSurface: Color(0xFFE7EDE9),
        onInverseSurface: Color(0xFF1A221F),
        inversePrimary: Color(0xFF2E524A),
        surfaceContainerLowest: Color(0xFF0B100E),
        surfaceContainerLow: Color(0xFF151D1A),
        surfaceContainer: Color(0xFF1A2420),
        surfaceContainerHigh: Color(0xFF23302B),
        surfaceContainerHighest: Color(0xFF2C3B35),
      ),
      PalettePreset.aizome => const ColorScheme(
        brightness: Brightness.dark,
        primary: Color(0xFF86ACE6),
        onPrimary: Color(0xFF0E213D),
        primaryContainer: Color(0xFF1D304F),
        onPrimaryContainer: Color(0xFFD4E3FA),
        secondary: Color(0xFF9EB0CC),
        onSecondary: Color(0xFF152236),
        secondaryContainer: Color(0xFF222D40),
        onSecondaryContainer: Color(0xFFD5E0F0),
        tertiary: Color(0xFFDFB976),
        onTertiary: Color(0xFF2A1F0B),
        tertiaryContainer: Color(0xFF362A17),
        onTertiaryContainer: Color(0xFFF4E1BA),
        error: Color(0xFFEA8D85),
        onError: Color(0xFF3C1210),
        errorContainer: Color(0xFF43201F),
        onErrorContainer: Color(0xFFFBDAD7),
        surface: Color(0xFF0F131B),
        onSurface: Color(0xFFE5EAF3),
        onSurfaceVariant: Color(0xFF97A4BA),
        outline: Color(0xFF48556B),
        outlineVariant: Color(0xFF253044),
        shadow: Color(0xFF000000),
        scrim: Color(0xFF000000),
        inverseSurface: Color(0xFFE5EAF3),
        onInverseSurface: Color(0xFF181F2C),
        inversePrimary: Color(0xFF2C4673),
        surfaceContainerLowest: Color(0xFF0A0D14),
        surfaceContainerLow: Color(0xFF141924),
        surfaceContainer: Color(0xFF181F2C),
        surfaceContainerHigh: Color(0xFF212B3B),
        surfaceContainerHighest: Color(0xFF2B374B),
      ),
      PalettePreset.akane => const ColorScheme(
        brightness: Brightness.dark,
        primary: Color(0xFFE29486),
        onPrimary: Color(0xFF39140E),
        primaryContainer: Color(0xFF47231C),
        onPrimaryContainer: Color(0xFFFADAD4),
        secondary: Color(0xFFCBB2A7),
        onSecondary: Color(0xFF2E201A),
        secondaryContainer: Color(0xFF352823),
        onSecondaryContainer: Color(0xFFEDE0DA),
        tertiary: Color(0xFFE3BA72),
        onTertiary: Color(0xFF2D200A),
        tertiaryContainer: Color(0xFF3B2D17),
        onTertiaryContainer: Color(0xFFF6E3BD),
        error: Color(0xFFEC8A7C),
        onError: Color(0xFF3D120C),
        errorContainer: Color(0xFF44201B),
        onErrorContainer: Color(0xFFFCD9D4),
        surface: Color(0xFF171311),
        onSurface: Color(0xFFF0EAE4),
        onSurfaceVariant: Color(0xFFB3A49B),
        outline: Color(0xFF5D4F47),
        outlineVariant: Color(0xFF342B26),
        shadow: Color(0xFF000000),
        scrim: Color(0xFF000000),
        inverseSurface: Color(0xFFF0EAE4),
        onInverseSurface: Color(0xFF231D1A),
        inversePrimary: Color(0xFF8F3E32),
        surfaceContainerLowest: Color(0xFF110E0C),
        surfaceContainerLow: Color(0xFF1C1714),
        surfaceContainer: Color(0xFF231D1A),
        surfaceContainerHigh: Color(0xFF2E2622),
        surfaceContainerHighest: Color(0xFF3A302B),
      ),
    };
    return _buildTheme(scheme: scheme, palette: palette);
  }

  static ThemeData _buildTheme({
    required ColorScheme scheme,
    required KotonohaPalette palette,
  }) {
    final isDark = scheme.brightness == Brightness.dark;
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      splashFactory: InkRipple.splashFactory,
      extensions: [palette],
    );

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: overlayFor(scheme.brightness),
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
          letterSpacing: 0.4,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        elevation: 0,
        height: 70,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected
                ? scheme.onPrimaryContainer
                : scheme.onSurfaceVariant,
          );
        }),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        elevation: isDark ? 0 : 1,
        shadowColor: scheme.shadow.withValues(alpha: 0.05),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: palette.hairline),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 50),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          side: BorderSide(color: palette.hairline, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: scheme.primaryContainer,
          selectedForegroundColor: scheme.onPrimaryContainer,
          foregroundColor: scheme.onSurfaceVariant,
          side: BorderSide(color: palette.hairline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: scheme.surfaceContainer,
        selectedColor: scheme.primaryContainer,
        side: BorderSide(color: palette.hairline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        labelStyle: TextStyle(
          fontSize: 14,
          color: scheme.onSurface,
          fontWeight: FontWeight.w500,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: palette.hairline,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: palette.hairline,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 1.8),
        ),
      ),
    );
  }
}
