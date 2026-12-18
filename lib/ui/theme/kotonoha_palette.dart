// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:material_ui/material_ui.dart';

/// Semantic Japanese-learning color tokens extending Material 3's ColorScheme.
///
/// Ships three curated craft presets (Celadon, Aizome Indigo, Akane Warm),
/// tuned for warm Japanese paper aesthetics and WCAG AA contrast across light
/// and dark modes.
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

  // 1. Celadon (青磁和紙) — warm unbleached ivory-washi + deep celadon sumi ink
  static const KotonohaPalette light = KotonohaPalette(
    paper: Color(0xFFF5F4EE),
    washiFleck: Color(0xFFD8D5C8),
    hairline: Color(0xFFE2E0D6),
    komorebi: Color(0xFFB88836),
    komorebiSoft: Color(0xFFF6EDD9),
    stemInk: Color(0xFF1D2421),
    inflectionAccent: Color(0xFF1F6658),
    inflectionSoft: Color(0xFFDFEBE6),
    particleTone: Color(0xFF2B5372),
    particleSoft: Color(0xFFE2EBF2),
    successTone: Color(0xFF2A6F51),
    successSoft: Color(0xFFE0EDE6),
    errorTone: Color(0xFFB44C3D),
    errorSoft: Color(0xFFF6E4E0),
    warningTone: Color(0xFFA67321),
    warningSoft: Color(0xFFF4EAD6),
    swatchPreview: Color(0xFF284B43),
  );

  static const KotonohaPalette dark = KotonohaPalette(
    paper: Color(0xFF121513),
    washiFleck: Color(0xFF28312D),
    hairline: Color(0xFF262E2A),
    komorebi: Color(0xFFE2BE74),
    komorebiSoft: Color(0xFF332B1D),
    stemInk: Color(0xFFECEAE4),
    inflectionAccent: Color(0xFF7ED6C2),
    inflectionSoft: Color(0xFF1B342E),
    particleTone: Color(0xFF8CB9DB),
    particleSoft: Color(0xFF1B2C3A),
    successTone: Color(0xFF72C69C),
    successSoft: Color(0xFF1B3126),
    errorTone: Color(0xFFE78C7C),
    errorSoft: Color(0xFF38201C),
    warningTone: Color(0xFFE2B45C),
    warningSoft: Color(0xFF332918),
    swatchPreview: Color(0xFF7EC0B0),
  );

  // 2. Aizome (藍染和紙) — warm shironeri linen + deep aizome indigo
  static const KotonohaPalette aizomeLight = KotonohaPalette(
    paper: Color(0xFFF4F3EE),
    washiFleck: Color(0xFFD5D7DC),
    hairline: Color(0xFFDFE0E3),
    komorebi: Color(0xFFB38440),
    komorebiSoft: Color(0xFFF5ECDC),
    stemInk: Color(0xFF1B2230),
    inflectionAccent: Color(0xFF28487A),
    inflectionSoft: Color(0xFFE0E8F4),
    particleTone: Color(0xFF296468),
    particleSoft: Color(0xFFDFEFEF),
    successTone: Color(0xFF2B7055),
    successSoft: Color(0xFFE0EDE6),
    errorTone: Color(0xFFB44943),
    errorSoft: Color(0xFFF6E4E3),
    warningTone: Color(0xFFA37226),
    warningSoft: Color(0xFFF4EAD8),
    swatchPreview: Color(0xFF243E6B),
  );

  static const KotonohaPalette aizomeDark = KotonohaPalette(
    paper: Color(0xFF101319),
    washiFleck: Color(0xFF232B3A),
    hairline: Color(0xFF252D3D),
    komorebi: Color(0xFFDFB976),
    komorebiSoft: Color(0xFF32291C),
    stemInk: Color(0xFFEAECEF),
    inflectionAccent: Color(0xFF88B0EB),
    inflectionSoft: Color(0xFF1B2A42),
    particleTone: Color(0xFF7CCACA),
    particleSoft: Color(0xFF193133),
    successTone: Color(0xFF70C59D),
    successSoft: Color(0xFF193126),
    errorTone: Color(0xFFEA8D85),
    errorSoft: Color(0xFF392020),
    warningTone: Color(0xFFE1B25F),
    warningSoft: Color(0xFF322819),
    swatchPreview: Color(0xFF86ACE6),
  );

  // 3. Akane (朱紙暖墨) — warm parchment + lacquer vermilion
  static const KotonohaPalette akaneLight = KotonohaPalette(
    paper: Color(0xFFF6F2EB),
    washiFleck: Color(0xFFDCD3C8),
    hairline: Color(0xFFE5DDD3),
    komorebi: Color(0xFFB27F32),
    komorebiSoft: Color(0xFFF4E9D4),
    stemInk: Color(0xFF261D19),
    inflectionAccent: Color(0xFF8C392C),
    inflectionSoft: Color(0xFFF4E2DD),
    particleTone: Color(0xFF35586C),
    particleSoft: Color(0xFFE1ECF2),
    successTone: Color(0xFF366E4C),
    successSoft: Color(0xFFE2EFE7),
    errorTone: Color(0xFFB43F32),
    errorSoft: Color(0xFFF6E2DF),
    warningTone: Color(0xFFA56E22),
    warningSoft: Color(0xFFF5E8D2),
    swatchPreview: Color(0xFF8C392C),
  );

  static const KotonohaPalette akaneDark = KotonohaPalette(
    paper: Color(0xFF161210),
    washiFleck: Color(0xFF2F2622),
    hairline: Color(0xFF332924),
    komorebi: Color(0xFFE3BA72),
    komorebiSoft: Color(0xFF372C1B),
    stemInk: Color(0xFFF0EAE4),
    inflectionAccent: Color(0xFFE59789),
    inflectionSoft: Color(0xFF3B211C),
    particleTone: Color(0xFF8EBAD1),
    particleSoft: Color(0xFF1D2E38),
    successTone: Color(0xFF7CC498),
    successSoft: Color(0xFF1D3225),
    errorTone: Color(0xFFEC8A7C),
    errorSoft: Color(0xFF3C1F1B),
    warningTone: Color(0xFFE3B25D),
    warningSoft: Color(0xFF352918),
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
