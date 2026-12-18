// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/domain/models/drill_item.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/widgets/furigana_text.dart';
import 'package:kotonoha/ui/widgets/inflection_highlight_text.dart';
import 'package:material_ui/material_ui.dart';

/// Visual feedback state shared by drill option tiles and conjugation cards.
enum DrillOptionVisualState { idle, selected, correct, wrong, dimmed }

/// Compact desktop keycap indicator (`1`–`4`) overlaid inside drill options.
class const DrillKeycapBadge({required final int number, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    return ExcludeSemantics(
      child: Container(
        constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: palette.hairline, width: 0.9),
        ),
        child: Text(
          '$number',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

(Color bg, Color border, Color fg, double opacity) _optionColors(
  DrillOptionVisualState state,
  ColorScheme scheme,
  KotonohaPalette palette,
) {
  return switch (state) {
    DrillOptionVisualState.idle => (
      scheme.surfaceContainer,
      palette.hairline,
      scheme.onSurface,
      1.0,
    ),
    DrillOptionVisualState.selected => (
      scheme.primaryContainer,
      scheme.primary,
      scheme.onPrimaryContainer,
      1.0,
    ),
    DrillOptionVisualState.correct => (
      palette.successSoft,
      palette.successTone,
      palette.successTone,
      1.0,
    ),
    DrillOptionVisualState.wrong => (
      palette.errorSoft,
      palette.errorTone,
      palette.errorTone,
      1.0,
    ),
    DrillOptionVisualState.dimmed => (
      scheme.surfaceContainerLow,
      palette.hairline,
      scheme.onSurfaceVariant,
      0.68,
    ),
  };
}

class _OptionShell extends StatelessWidget {
  const _OptionShell({
    required this.state,
    required this.padding,
    required this.onTap,
    required this.shortcutNumber,
    required this.child,
  });

  final DrillOptionVisualState state;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final int? shortcutNumber;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final (bg, border, fg, opacity) = _optionColors(state, scheme, palette);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160);
    final stateHint = switch (state) {
      DrillOptionVisualState.selected => '已選取',
      DrillOptionVisualState.correct => '正確答案',
      DrillOptionVisualState.wrong => '選錯了',
      _ => null,
    };
    final statusIcon = switch (state) {
      DrillOptionVisualState.correct => Icons.check_circle_outline_rounded,
      DrillOptionVisualState.wrong => Icons.cancel_outlined,
      _ => null,
    };

    return Semantics(
      button: true,
      selected: state == DrillOptionVisualState.selected,
      enabled: onTap != null,
      hint: stateHint,
      child: AnimatedOpacity(
        duration: duration,
        opacity: opacity,
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: AnimatedContainer(
              duration: duration,
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 48),
              padding: padding,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: border,
                  width: state == DrillOptionVisualState.idle ? 0.9 : 1.6,
                ),
              ),
              alignment: Alignment.center,
              child: SizedBox(
                width: double.infinity,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (shortcutNumber != null)
                      Positioned(
                        left: 0,
                        child: DrillKeycapBadge(number: shortcutNumber!),
                      ),
                    if (statusIcon != null)
                      Positioned(
                        right: 0,
                        child: Icon(statusIcon, size: 17, color: fg),
                      ),
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal:
                            (shortcutNumber != null || statusIcon != null)
                            ? 26
                            : 0,
                      ),
                      child: child,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tactile multiple-choice tile for particle, listen, error-debug, and dual-slot drills.
class DrillOptionTile extends StatelessWidget {
  const DrillOptionTile({
    required this.label,
    required this.useJpFont,
    required this.furiganaVisibility,
    required this.state,
    required this.onTap,
    this.shortcutNumber,
    super.key,
  });

  final String label;
  final bool useJpFont;
  final FuriganaVisibility furiganaVisibility;
  final DrillOptionVisualState state;
  final VoidCallback? onTap;
  final int? shortcutNumber;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final (_, _, fg, _) = _optionColors(state, scheme, palette);

    return _OptionShell(
      state: state,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      onTap: onTap,
      shortcutNumber: shortcutNumber,
      child: label.contains('[')
          ? FuriganaText(
              label,
              visibility: furiganaVisibility,
              fontSize: useJpFont ? 18.5 : 15,
              fontWeight: FontWeight.w600,
              color: fg,
              useJpFont: useJpFont,
              textAlign: TextAlign.center,
              allowTapToReveal: false,
            )
          : Text(
              label,
              textAlign: TextAlign.center,
              style: useJpFont
                  ? KotonohaTheme.jpTextStyle(
                      context,
                      fontSize: 18.5,
                      fontWeight: FontWeight.w600,
                      color: fg,
                      height: 1.3,
                    )
                  : TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: fg,
                      height: 1.35,
                    ),
            ),
    );
  }
}

/// Option card specialized for conjugation forms with stem/inflection highlight.
class ConjugationOptionCard extends StatelessWidget {
  const ConjugationOptionCard({
    required this.option,
    required this.showHighlight,
    required this.state,
    required this.onTap,
    this.shortcutNumber,
    super.key,
  });

  final ConjugationOption option;
  final bool showHighlight;
  final DrillOptionVisualState state;
  final VoidCallback? onTap;
  final int? shortcutNumber;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return _OptionShell(
      state: state,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      onTap: onTap,
      shortcutNumber: shortcutNumber,
      child: showHighlight
          ? InflectionHighlightText(
              stem: option.stem,
              inflection: option.inflection,
              reading: option.reading,
              fontSize: 20,
              centered: true,
            )
          : Column(
              children: [
                Text(
                  option.written,
                  style: KotonohaTheme.jpTextStyle(
                    context,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                ),
                if (option.reading != option.written)
                  Text(
                    option.reading,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
    );
  }
}
