// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/domain/conjugation/kana_normalizer.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Optional Japanese IME or Romaji-bridge input field for strict conjugation recall.
class KanaTypingField extends StatelessWidget {
  const KanaTypingField({
    required this.controller,
    required this.enabled,
    required this.onSubmit,
    super.key,
    this.hintText = '輸入假名、漢字或羅馬拼音（如 itte / kawanai）',
  });

  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onSubmit;
  final String hintText;

  static final RegExp _latinPattern = RegExp('[A-Za-z]');

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: controller,
          enabled: enabled,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) {
            if (enabled) onSubmit();
          },
          style: KotonohaTheme.jpTextStyle(context, fontSize: 22),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 16,
            ),
          ),
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) {
            final raw = value.text.trim();
            if (raw.isEmpty || !_latinPattern.hasMatch(raw)) {
              return const SizedBox(height: 12);
            }
            final converted = KanaNormalizer.romajiToHiragana(raw);
            return Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: palette.inflectionSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.translate_rounded,
                      size: 15,
                      color: palette.inflectionAccent,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '假名預覽：',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        converted,
                        style: KotonohaTheme.jpTextStyle(
                          context,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: palette.inflectionAccent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        FilledButton(
          onPressed: enabled ? onSubmit : null,
          child: const Text('送出驗證'),
        ),
      ],
    );
  }
}
