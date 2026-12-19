// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder;
import 'package:flutter/services.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:material_ui/material_ui.dart';

/// Material 3 foundation paired with 3 curated Japanese editorial craft palettes.
abstract final class KotonohaTheme {
  static const String jpFontFamily = 'KleeOne';

  /// Local OS CJK fallbacks so mixed Traditional Chinese labels or uncommon
  /// kanji never render missing-glyph boxes or trigger slow CDN font fetches.
  static const List<String> cjkFontFallback = [
    'Hiragino Sans',
    'PingFang TC',
    'Noto Sans CJK TC',
    'Noto Sans TC',
    'sans-serif',
  ];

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
      fontFamilyFallback: cjkFontFallback,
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
        primary: Color(0xFF284B43),
        onPrimary: Color(0xFFFCFBF7),
        primaryContainer: Color(0xFFDDEAE4),
        onPrimaryContainer: Color(0xFF17332C),
        secondary: Color(0xFF536B63),
        onSecondary: Color(0xFFFCFBF7),
        secondaryContainer: Color(0xFFE7EDE9),
        onSecondaryContainer: Color(0xFF263A34),
        tertiary: Color(0xFF9E7428),
        onTertiary: Color(0xFFFCFBF7),
        tertiaryContainer: Color(0xFFF6EDD9),
        onTertiaryContainer: Color(0xFF47310C),
        error: Color(0xFFB44C3D),
        onError: Color(0xFFFFFFFF),
        errorContainer: Color(0xFFF6E4E0),
        onErrorContainer: Color(0xFF672219),
        surface: Color(0xFFF5F4EE),
        onSurface: Color(0xFF1D2421),
        onSurfaceVariant: Color(0xFF606B65),
        outline: Color(0xFFBCBFB4),
        outlineVariant: Color(0xFFE2E0D6),
        shadow: Color(0xFF161D19),
        scrim: Color(0xFF000000),
        inverseSurface: Color(0xFF1D2421),
        onInverseSurface: Color(0xFFF1F0E8),
        inversePrimary: Color(0xFF8CC4B6),
        surfaceContainerLowest: Color(0xFFFEFEFA),
        surfaceContainerLow: Color(0xFFF8F7F2),
        surfaceContainer: Color(0xFFFCFBF7),
        surfaceContainerHigh: Color(0xFFECEBE2),
        surfaceContainerHighest: Color(0xFFE3E2D8),
      ),
      PalettePreset.aizome => const ColorScheme(
        brightness: Brightness.light,
        primary: Color(0xFF243E6B),
        onPrimary: Color(0xFFFCFBF8),
        primaryContainer: Color(0xFFDFE7F4),
        onPrimaryContainer: Color(0xFF15284A),
        secondary: Color(0xFF4D5E78),
        onSecondary: Color(0xFFFCFBF8),
        secondaryContainer: Color(0xFFE7EAEF),
        onSecondaryContainer: Color(0xFF243145),
        tertiary: Color(0xFF986F30),
        onTertiary: Color(0xFFFCFBF8),
        tertiaryContainer: Color(0xFFF5ECDC),
        onTertiaryContainer: Color(0xFF46300F),
        error: Color(0xFFB44943),
        onError: Color(0xFFFFFFFF),
        errorContainer: Color(0xFFF6E4E3),
        onErrorContainer: Color(0xFF661F1B),
        surface: Color(0xFFF4F3EE),
        onSurface: Color(0xFF1B2230),
        onSurfaceVariant: Color(0xFF5C6576),
        outline: Color(0xFFB8BDC8),
        outlineVariant: Color(0xFFDFE0E3),
        shadow: Color(0xFF121722),
        scrim: Color(0xFF000000),
        inverseSurface: Color(0xFF1B2230),
        onInverseSurface: Color(0xFFF1F1ED),
        inversePrimary: Color(0xFF8DB2EA),
        surfaceContainerLowest: Color(0xFFFEFEFC),
        surfaceContainerLow: Color(0xFFF7F6F1),
        surfaceContainer: Color(0xFFFCFBF8),
        surfaceContainerHigh: Color(0xFFECECE7),
        surfaceContainerHighest: Color(0xFFE2E3DF),
      ),
      PalettePreset.akane => const ColorScheme(
        brightness: Brightness.light,
        primary: Color(0xFF8C392C),
        onPrimary: Color(0xFFFEFBF7),
        primaryContainer: Color(0xFFF4E1DC),
        onPrimaryContainer: Color(0xFF4D1A13),
        secondary: Color(0xFF725B52),
        onSecondary: Color(0xFFFEFBF7),
        secondaryContainer: Color(0xFFEFE6DF),
        onSecondaryContainer: Color(0xFF3C2C26),
        tertiary: Color(0xFF946924),
        onTertiary: Color(0xFFFEFBF7),
        tertiaryContainer: Color(0xFFF4E9D4),
        onTertiaryContainer: Color(0xFF452F0C),
        error: Color(0xFFB43F32),
        onError: Color(0xFFFFFFFF),
        errorContainer: Color(0xFFF6E2DF),
        onErrorContainer: Color(0xFF661D15),
        surface: Color(0xFFF6F2EB),
        onSurface: Color(0xFF261D19),
        onSurfaceVariant: Color(0xFF6D5E57),
        outline: Color(0xFFCBBFB4),
        outlineVariant: Color(0xFFE5DDD3),
        shadow: Color(0xFF221611),
        scrim: Color(0xFF000000),
        inverseSurface: Color(0xFF261D19),
        onInverseSurface: Color(0xFFF4EFE8),
        inversePrimary: Color(0xFFE59789),
        surfaceContainerLowest: Color(0xFFFFFDFB),
        surfaceContainerLow: Color(0xFFFAF6F0),
        surfaceContainer: Color(0xFFFEFBF7),
        surfaceContainerHigh: Color(0xFFEFE7DD),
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
        primary: Color(0xFF84C4B4),
        onPrimary: Color(0xFF0D211C),
        primaryContainer: Color(0xFF1E3731),
        onPrimaryContainer: Color(0xFFD0ECE4),
        secondary: Color(0xFF9BB6AE),
        onSecondary: Color(0xFF142722),
        secondaryContainer: Color(0xFF22302C),
        onSecondaryContainer: Color(0xFFD4E3DE),
        tertiary: Color(0xFFE2BE74),
        onTertiary: Color(0xFF2B200B),
        tertiaryContainer: Color(0xFF382C16),
        onTertiaryContainer: Color(0xFFF5E3BA),
        error: Color(0xFFE78C7C),
        onError: Color(0xFF3A120C),
        errorContainer: Color(0xFF42211C),
        onErrorContainer: Color(0xFFFBDAD4),
        surface: Color(0xFF121513),
        onSurface: Color(0xFFECEAE4),
        onSurfaceVariant: Color(0xFF9CA6A0),
        outline: Color(0xFF48544E),
        outlineVariant: Color(0xFF262E2A),
        shadow: Color(0xFF000000),
        scrim: Color(0xFF000000),
        inverseSurface: Color(0xFFECEAE4),
        onInverseSurface: Color(0xFF191E1B),
        inversePrimary: Color(0xFF284B43),
        surfaceContainerLowest: Color(0xFF0D100E),
        surfaceContainerLow: Color(0xFF161B18),
        surfaceContainer: Color(0xFF1B211E),
        surfaceContainerHigh: Color(0xFF232B27),
        surfaceContainerHighest: Color(0xFF2C3631),
      ),
      PalettePreset.aizome => const ColorScheme(
        brightness: Brightness.dark,
        primary: Color(0xFF8AB0EA),
        onPrimary: Color(0xFF0E213D),
        primaryContainer: Color(0xFF1D2F4C),
        onPrimaryContainer: Color(0xFFD6E4FA),
        secondary: Color(0xFF9EB0CC),
        onSecondary: Color(0xFF152236),
        secondaryContainer: Color(0xFF212B3D),
        onSecondaryContainer: Color(0xFFD5E0F0),
        tertiary: Color(0xFFDFB976),
        onTertiary: Color(0xFF2A1F0B),
        tertiaryContainer: Color(0xFF362A17),
        onTertiaryContainer: Color(0xFFF4E1BA),
        error: Color(0xFFEA8D85),
        onError: Color(0xFF3C1210),
        errorContainer: Color(0xFF43201F),
        onErrorContainer: Color(0xFFFBDAD7),
        surface: Color(0xFF101319),
        onSurface: Color(0xFFEAECEF),
        onSurfaceVariant: Color(0xFF98A3B6),
        outline: Color(0xFF475266),
        outlineVariant: Color(0xFF252D3D),
        shadow: Color(0xFF000000),
        scrim: Color(0xFF000000),
        inverseSurface: Color(0xFFEAECEF),
        onInverseSurface: Color(0xFF181E29),
        inversePrimary: Color(0xFF243E6B),
        surfaceContainerLowest: Color(0xFF0B0E14),
        surfaceContainerLow: Color(0xFF141821),
        surfaceContainer: Color(0xFF191F2B),
        surfaceContainerHigh: Color(0xFF222A38),
        surfaceContainerHighest: Color(0xFF2B3547),
      ),
      PalettePreset.akane => const ColorScheme(
        brightness: Brightness.dark,
        primary: Color(0xFFE29486),
        onPrimary: Color(0xFF39140E),
        primaryContainer: Color(0xFF45221B),
        onPrimaryContainer: Color(0xFFFADAD4),
        secondary: Color(0xFFCBB2A7),
        onSecondary: Color(0xFF2E201A),
        secondaryContainer: Color(0xFF332621),
        onSecondaryContainer: Color(0xFFEDE0DA),
        tertiary: Color(0xFFE3BA72),
        onTertiary: Color(0xFF2D200A),
        tertiaryContainer: Color(0xFF3B2D17),
        onTertiaryContainer: Color(0xFFF6E3BD),
        error: Color(0xFFEC8A7C),
        onError: Color(0xFF3D120C),
        errorContainer: Color(0xFF44201B),
        onErrorContainer: Color(0xFFFCD9D4),
        surface: Color(0xFF161210),
        onSurface: Color(0xFFF0EAE4),
        onSurfaceVariant: Color(0xFFB3A49B),
        outline: Color(0xFF5D4F47),
        outlineVariant: Color(0xFF332924),
        shadow: Color(0xFF000000),
        scrim: Color(0xFF000000),
        inverseSurface: Color(0xFFF0EAE4),
        onInverseSurface: Color(0xFF221C19),
        inversePrimary: Color(0xFF8C392C),
        surfaceContainerLowest: Color(0xFF100D0B),
        surfaceContainerLow: Color(0xFF1B1613),
        surfaceContainer: Color(0xFF221C19),
        surfaceContainerHigh: Color(0xFF2D2521),
        surfaceContainerHighest: Color(0xFF392F2A),
      ),
    };
    return _buildTheme(scheme: scheme, palette: palette);
  }

  static ThemeData _buildTheme({
    required ColorScheme scheme,
    required KotonohaPalette palette,
  }) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      splashFactory: InkRipple.splashFactory,
      extensions: [palette],
    );

    return base.copyWith(
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        },
      ),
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
        backgroundColor: palette.paper,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer.withValues(alpha: 0.8),
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            letterSpacing: 0.4,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 21,
            color: selected
                ? scheme.onPrimaryContainer
                : scheme.onSurfaceVariant,
          );
        }),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: palette.hairline, width: 0.9),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.4,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          side: BorderSide(color: palette.hairline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: scheme.primary,
          selectedForegroundColor: scheme.onPrimary,
          foregroundColor: scheme.onSurfaceVariant,
          side: BorderSide(color: palette.hairline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: scheme.surfaceContainer,
        selectedColor: scheme.primaryContainer,
        side: BorderSide(color: palette.hairline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        labelStyle: TextStyle(
          fontSize: 13.5,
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
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: palette.hairline,
        thickness: 0.9,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
    );
  }
}
