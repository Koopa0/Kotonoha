// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:material_ui/material_ui.dart';

/// Semantic Japanese-learning color tokens extending Material 3's ColorScheme.
///
/// Ships three curated craft presets (Celadon, Aizome Indigo, Akane Warm),
/// each tuned for WCAG AA contrast across light and dark modes.
@immutable
class KotonohaPalette extends ThemeExtension<KotonohaPalette> {
  const KotonohaPalette({
    required this.paper,
    required this.washiFleck,
    required this.hairline,
    required this.komorebi,
    required this.komorebiSoft,
    required this.stemInk,
    required this.inflectionAccent,
    required this.inflectionSoft,
    required this.particleTone,
    required this.particleSoft,
    required this.successTone,
    required this.successSoft,
    required this.errorTone,
    required this.errorSoft,
    required this.warningTone,
    required this.warningSoft,
    required this.swatchPreview,
  });

  // 1. Celadon (青磁和紙)
  static const KotonohaPalette light = KotonohaPalette(
    paper: Color(0xFFF2F5F3),
    washiFleck: Color(0xFFFFFFFF),
    hairline: Color(0xFFD9E3DD),
    komorebi: Color(0xFFC49742),
    komorebiSoft: Color(0xFFF6ECD7),
    stemInk: Color(0xFF222D28),
    inflectionAccent: Color(0xFF1F6A5C),
    inflectionSoft: Color(0xFFDCEEE9),
    particleTone: Color(0xFF2E5778),
    particleSoft: Color(0xFFE0ECF5),
    successTone: Color(0xFF2E7656),
    successSoft: Color(0xFFDFEFE6),
    errorTone: Color(0xFFBA5142),
    errorSoft: Color(0xFFF8E5E1),
    warningTone: Color(0xFFAD7A24),
    warningSoft: Color(0xFFF4EBD8),
    swatchPreview: Color(0xFF34514A),
  );

  static const KotonohaPalette dark = KotonohaPalette(
    paper: Color(0xFF101614),
    washiFleck: Color(0xFF24322D),
    hairline: Color(0xFF273530),
    komorebi: Color(0xFFE2BE74),
    komorebiSoft: Color(0xFF332B1D),
    stemInk: Color(0xFFE7EDE9),
    inflectionAccent: Color(0xFF7ED6C2),
    inflectionSoft: Color(0xFF1A3630),
    particleTone: Color(0xFF8CB9DB),
    particleSoft: Color(0xFF1B2E3D),
    successTone: Color(0xFF72C69C),
    successSoft: Color(0xFF1B3327),
    errorTone: Color(0xFFE78C7C),
    errorSoft: Color(0xFF3A201C),
    warningTone: Color(0xFFE2B45C),
    warningSoft: Color(0xFF342A18),
    swatchPreview: Color(0xFF7EC0B0),
  );

  // 2. Aizome (京都藍染)
  static const KotonohaPalette aizomeLight = KotonohaPalette(
    paper: Color(0xFFF2F4F8),
    washiFleck: Color(0xFFFFFFFF),
    hairline: Color(0xFFD8DFEB),
    komorebi: Color(0xFFB88B4A),
    komorebiSoft: Color(0xFFF5ECDD),
    stemInk: Color(0xFF1D2432),
    inflectionAccent: Color(0xFF2C4D82),
    inflectionSoft: Color(0xFFDDE7F6),
    particleTone: Color(0xFF2A676A),
    particleSoft: Color(0xFFDCF0F0),
    successTone: Color(0xFF2E7559),
    successSoft: Color(0xFFDFEFE7),
    errorTone: Color(0xFFBA4E48),
    errorSoft: Color(0xFFF8E5E4),
    warningTone: Color(0xFFA8772A),
    warningSoft: Color(0xFFF4EAD8),
    swatchPreview: Color(0xFF2C4673),
  );

  static const KotonohaPalette aizomeDark = KotonohaPalette(
    paper: Color(0xFF0F131B),
    washiFleck: Color(0xFF222C3E),
    hairline: Color(0xFF253044),
    komorebi: Color(0xFFDFB976),
    komorebiSoft: Color(0xFF32291C),
    stemInk: Color(0xFFE5EAF3),
    inflectionAccent: Color(0xFF88B0EB),
    inflectionSoft: Color(0xFF1B2B45),
    particleTone: Color(0xFF7CCACA),
    particleSoft: Color(0xFF193335),
    successTone: Color(0xFF70C59D),
    successSoft: Color(0xFF193227),
    errorTone: Color(0xFFEA8D85),
    errorSoft: Color(0xFF3B2020),
    warningTone: Color(0xFFE1B25F),
    warningSoft: Color(0xFF332919),
    swatchPreview: Color(0xFF86ACE6),
  );

  // 3. Akane (朱紙暖墨)
  static const KotonohaPalette akaneLight = KotonohaPalette(
    paper: Color(0xFFF7F3EE),
    washiFleck: Color(0xFFFFFFFF),
    hairline: Color(0xFFE5DCD2),
    komorebi: Color(0xFFB58335),
    komorebiSoft: Color(0xFFF4E9D4),
    stemInk: Color(0xFF2B221E),
    inflectionAccent: Color(0xFF943F33),
    inflectionSoft: Color(0xFFF5E2DD),
    particleTone: Color(0xFF365A6E),
    particleSoft: Color(0xFFE0ECF2),
    successTone: Color(0xFF39724F),
    successSoft: Color(0xFFE1EFE6),
    errorTone: Color(0xFFB84234),
    errorSoft: Color(0xFFF8E2DF),
    warningTone: Color(0xFFA87224),
    warningSoft: Color(0xFFF5E8D2),
    swatchPreview: Color(0xFF8F3E32),
  );

  static const KotonohaPalette akaneDark = KotonohaPalette(
    paper: Color(0xFF171311),
    washiFleck: Color(0xFF302723),
    hairline: Color(0xFF342B26),
    komorebi: Color(0xFFE3BA72),
    komorebiSoft: Color(0xFF372C1B),
    stemInk: Color(0xFFF0EAE4),
    inflectionAccent: Color(0xFFE59789),
    inflectionSoft: Color(0xFF3D221D),
    particleTone: Color(0xFF8EBAD1),
    particleSoft: Color(0xFF1D2F3A),
    successTone: Color(0xFF7CC498),
    successSoft: Color(0xFF1D3326),
    errorTone: Color(0xFFEC8A7C),
    errorSoft: Color(0xFF3E1F1B),
    warningTone: Color(0xFFE3B25D),
    warningSoft: Color(0xFF362A18),
    swatchPreview: Color(0xFFE29486),
  );

  static KotonohaPalette forPreset(
    PalettePreset preset, {
    required Brightness brightness,
  }) {
    final isDark = brightness == Brightness.dark;
    return switch (preset) {
      PalettePreset.celadon => isDark ? dark : light,
      PalettePreset.aizome => isDark ? aizomeDark : aizomeLight,
      PalettePreset.akane => isDark ? akaneDark : akaneLight,
    };
  }

  final Color paper;
  final Color washiFleck;
  final Color hairline;
  final Color komorebi;
  final Color komorebiSoft;
  final Color stemInk;
  final Color inflectionAccent;
  final Color inflectionSoft;
  final Color particleTone;
  final Color particleSoft;
  final Color successTone;
  final Color successSoft;
  final Color errorTone;
  final Color errorSoft;
  final Color warningTone;
  final Color warningSoft;
  final Color swatchPreview;

  static KotonohaPalette of(BuildContext context) {
    return Theme.of(context).extension<KotonohaPalette>() ??
        (Theme.of(context).brightness == Brightness.dark ? dark : light);
  }

  @override
  KotonohaPalette copyWith({
    Color? paper,
    Color? washiFleck,
    Color? hairline,
    Color? komorebi,
    Color? komorebiSoft,
    Color? stemInk,
    Color? inflectionAccent,
    Color? inflectionSoft,
    Color? particleTone,
    Color? particleSoft,
    Color? successTone,
    Color? successSoft,
    Color? errorTone,
    Color? errorSoft,
    Color? warningTone,
    Color? warningSoft,
    Color? swatchPreview,
  }) {
    return KotonohaPalette(
      paper: paper ?? this.paper,
      washiFleck: washiFleck ?? this.washiFleck,
      hairline: hairline ?? this.hairline,
      komorebi: komorebi ?? this.komorebi,
      komorebiSoft: komorebiSoft ?? this.komorebiSoft,
      stemInk: stemInk ?? this.stemInk,
      inflectionAccent: inflectionAccent ?? this.inflectionAccent,
      inflectionSoft: inflectionSoft ?? this.inflectionSoft,
      particleTone: particleTone ?? this.particleTone,
      particleSoft: particleSoft ?? this.particleSoft,
      successTone: successTone ?? this.successTone,
      successSoft: successSoft ?? this.successSoft,
      errorTone: errorTone ?? this.errorTone,
      errorSoft: errorSoft ?? this.errorSoft,
      warningTone: warningTone ?? this.warningTone,
      warningSoft: warningSoft ?? this.warningSoft,
      swatchPreview: swatchPreview ?? this.swatchPreview,
    );
  }

  @override
  KotonohaPalette lerp(ThemeExtension<KotonohaPalette>? other, double t) {
    if (other is! KotonohaPalette) return this;
    return KotonohaPalette(
      paper: Color.lerp(paper, other.paper, t)!,
      washiFleck: Color.lerp(washiFleck, other.washiFleck, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      komorebi: Color.lerp(komorebi, other.komorebi, t)!,
      komorebiSoft: Color.lerp(komorebiSoft, other.komorebiSoft, t)!,
      stemInk: Color.lerp(stemInk, other.stemInk, t)!,
      inflectionAccent: Color.lerp(
        inflectionAccent,
        other.inflectionAccent,
        t,
      )!,
      inflectionSoft: Color.lerp(inflectionSoft, other.inflectionSoft, t)!,
      particleTone: Color.lerp(particleTone, other.particleTone, t)!,
      particleSoft: Color.lerp(particleSoft, other.particleSoft, t)!,
      successTone: Color.lerp(successTone, other.successTone, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      errorTone: Color.lerp(errorTone, other.errorTone, t)!,
      errorSoft: Color.lerp(errorSoft, other.errorSoft, t)!,
      warningTone: Color.lerp(warningTone, other.warningTone, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      swatchPreview: Color.lerp(swatchPreview, other.swatchPreview, t)!,
    );
  }
}
