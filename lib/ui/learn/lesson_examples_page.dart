// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/widgets/furigana_text.dart';
import 'package:kotonoha/ui/widgets/speak_pill_button.dart';
import 'package:material_ui/material_ui.dart';

/// Shadowing example list page inside [LessonLearnScreen].
class const LessonExamplesPage({
  required final List<SkeletonExample> examples,
  required final SpeechSpeed speed,
  required final bool isSpeaking,
  required final ValueChanged<String> onSpeak,
  required final VoidCallback onToggleSpeed,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '例句跟讀',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
            SpeakPillButton(
              onPlay: examples.isEmpty
                  ? () {}
                  : () => onSpeak(examples.first.jp),
              speed: speed,
              onToggleSpeed: onToggleSpeed,
              isPlaying: isSpeaking,
              label: '示範',
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '點任一句朗讀，聽完試著跟著覆誦一次',
          style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 18),
        for (var i = 0; i < examples.length; i++) ...[
          if (i > 0) Divider(color: palette.hairline),
          InkWell(
            onTap: () => onSpeak(examples[i].jp),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FuriganaText(examples[i].jp, fontSize: 22),
                        const SizedBox(height: 8),
                        Text(
                          examples[i].zh,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: scheme.onSurface,
                          ),
                        ),
                        if (examples[i].noteZh.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            examples[i].noteZh,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: scheme.onSurfaceVariant,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.volume_up_rounded,
                    size: 18,
                    color: scheme.primary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
