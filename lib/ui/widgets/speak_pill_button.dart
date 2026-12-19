// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:flutter/services.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/widgets/motion_widgets.dart';
import 'package:material_ui/material_ui.dart';

/// Tactile Japanese TTS playback control with live waveform & speed toggle.
class SpeakPillButton extends StatelessWidget {
  const SpeakPillButton({
    required this.onPlay,
    required this.speed,
    required this.onToggleSpeed,
    super.key,
    this.isPlaying = false,
    this.label = '聽發音',
  });

  final VoidCallback onPlay;
  final SpeechSpeed speed;
  final VoidCallback onToggleSpeed;
  final bool isPlaying;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final fg = isPlaying ? scheme.onPrimary : scheme.onPrimaryContainer;

    void handlePlay() {
      HapticFeedback.selectionClick();
      onPlay();
    }

    void handleToggleSpeed() {
      HapticFeedback.selectionClick();
      onToggleSpeed();
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          label: label,
          value: isPlaying ? '播放中' : null,
          onTap: handlePlay,
          excludeSemantics: true,
          child: Material(
            color: isPlaying ? scheme.primary : scheme.primaryContainer,
            borderRadius: BorderRadius.circular(24),
            child: InkWell(
              onTap: handlePlay,
              borderRadius: BorderRadius.circular(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SoundWaveIndicator(active: isPlaying, color: fg),
                      const SizedBox(width: 7),
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: fg,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Semantics(
          button: true,
          label: speed == SpeechSpeed.slow ? '目前慢速，切換常速' : '目前常速，切換慢速',
          onTap: handleToggleSpeed,
          excludeSemantics: true,
          child: Material(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              onTap: handleToggleSpeed,
              borderRadius: BorderRadius.circular(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: palette.hairline),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    speed == SpeechSpeed.slow ? '慢速' : '常速',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
