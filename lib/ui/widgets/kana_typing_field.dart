// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Optional Japanese IME input field for strict conjugation recall mode.
class KanaTypingField extends StatelessWidget {
  const KanaTypingField({
    required this.controller,
    required this.enabled,
    required this.onSubmit,
    super.key,
    this.hintText = '輸入平假名或漢字活用形…',
  });

  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onSubmit;
  final String hintText;

  @override
  Widget build(BuildContext context) {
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
            hintStyle: TextStyle(
              fontSize: 15,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 16,
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: enabled ? onSubmit : null,
          child: const Text('送出驗證'),
        ),
      ],
    );
  }
}
