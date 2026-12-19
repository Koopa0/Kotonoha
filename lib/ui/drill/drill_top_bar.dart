// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/widgets/top_progress_rule.dart';
import 'package:material_ui/material_ui.dart';

/// Header bar for the active drill stage with progress rule and quick toggles.
class DrillTopBar extends StatelessWidget {
  const DrillTopBar({
    required this.unitCode,
    required this.unitTitle,
    required this.kindLabel,
    required this.isRequeued,
    required this.index,
    required this.total,
    required this.progress,
    required this.furiganaMode,
    required this.quietMode,
    required this.showTypingToggle,
    required this.typingMode,
    required this.onClose,
    required this.onCycleFurigana,
    required this.onToggleQuietMode,
    required this.onToggleTyping,
    super.key,
  });

  final String unitCode;
  final String unitTitle;
  final String kindLabel;
  final bool isRequeued;
  final int index;
  final int total;
  final double progress;
  final FuriganaPreference furiganaMode;
  final bool quietMode;
  final bool showTypingToggle;
  final bool typingMode;
  final VoidCallback onClose;
  final VoidCallback onCycleFurigana;
  final VoidCallback onToggleQuietMode;
  final VoidCallback onToggleTyping;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final furiLabel = switch (furiganaMode) {
      FuriganaPreference.hiddenInDrill => '振假名：點看',
      FuriganaPreference.always => '振假名：開',
      FuriganaPreference.off => '振假名：關',
    };

    return Column(
      children: [
        TopProgressRule(
          progress: progress,
          duration: const Duration(milliseconds: 280),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 10, 2),
          child: Row(
            children: [
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded, size: 21),
                tooltip: '離開操練',
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (unitCode.isNotEmpty) ...[
                          Text(
                            unitCode,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                              color: scheme.primary,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            isRequeued
                                ? '再確認一次'
                                : (unitTitle.isNotEmpty
                                      ? unitTitle
                                      : kindLabel),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isRequeued
                                  ? palette.warningTone
                                  : scheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '$kindLabel · $index / $total',
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (showTypingToggle)
                IconButton(
                  onPressed: onToggleTyping,
                  tooltip: typingMode ? '切換為單手點選' : '切換為日文鍵盤手打',
                  icon: Icon(
                    typingMode
                        ? Icons.touch_app_rounded
                        : Icons.keyboard_alt_outlined,
                    size: 19,
                  ),
                ),
              Semantics(
                toggled: quietMode,
                child: Tooltip(
                  excludeFromSemantics: true,
                  message: quietMode ? '關閉安靜模式（恢復播音）' : '開啟安靜模式（不播音）',
                  child: TextButton.icon(
                    onPressed: onToggleQuietMode,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: const Size(0, 44),
                    ),
                    icon: Icon(
                      quietMode
                          ? Icons.volume_off_rounded
                          : Icons.hearing_rounded,
                      size: 16,
                      color: quietMode
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                    label: Text(
                      quietMode ? '安靜' : '有聲',
                      style: TextStyle(
                        fontSize: 12,
                        color: quietMode
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
              Tooltip(
                excludeFromSemantics: true,
                message: '切換振假名顯示模式（點看 → 開 → 關）',
                child: TextButton(
                  onPressed: onCycleFurigana,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: const Size(0, 44),
                  ),
                  child: Text(furiLabel, style: const TextStyle(fontSize: 12)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
