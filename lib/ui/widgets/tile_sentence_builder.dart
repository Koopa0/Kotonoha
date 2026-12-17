// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/widgets/furigana_text.dart';
import 'package:material_ui/material_ui.dart';

/// One-handed SOV tile sentence builder with tap-to-add and tap-to-remove.
class TileSentenceBuilder extends StatelessWidget {
  const TileSentenceBuilder({
    required this.tiles,
    required this.chosenTileIndices,
    required this.disabled,
    required this.furiganaVisibility,
    required this.onTapBankTile,
    required this.onTapChosenPosition,
    required this.onClear,
    super.key,
    this.onPeekFurigana,
  });

  final List<String> tiles;
  final List<int> chosenTileIndices;
  final bool disabled;
  final FuriganaVisibility furiganaVisibility;
  final ValueChanged<int> onTapBankTile;
  final ValueChanged<int> onTapChosenPosition;
  final VoidCallback onClear;
  final VoidCallback? onPeekFurigana;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final usedSet = chosenTileIndices.toSet();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          constraints: const BoxConstraints(minHeight: 82),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: palette.hairline, width: 1.2),
          ),
          child: chosenTileIndices.isEmpty
              ? Center(
                  child: Text(
                    '依序點選下方詞塊組成日文句子',
                    style: TextStyle(
                      fontSize: 14,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                )
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var pos = 0; pos < chosenTileIndices.length; pos++)
                      Material(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          onTap: disabled
                              ? null
                              : () => onTapChosenPosition(pos),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: FuriganaText(
                              tiles[chosenTileIndices[pos]],
                              visibility: furiganaVisibility,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: scheme.onPrimaryContainer,
                              allowTapToReveal: false,
                              onPeek: onPeekFurigana,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
        if (chosenTileIndices.isNotEmpty && !disabled)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onClear,
              icon: const Icon(Icons.backspace_outlined, size: 16),
              label: const Text('清空重排'),
            ),
          )
        else
          const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < tiles.length; i++)
              Opacity(
                opacity: usedSet.contains(i) ? 0.3 : 1.0,
                child: Material(
                  color: scheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: (disabled || usedSet.contains(i))
                        ? null
                        : () => onTapBankTile(i),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: palette.hairline),
                      ),
                      child: FuriganaText(
                        tiles[i],
                        visibility: furiganaVisibility,
                        fontSize: 18,
                        allowTapToReveal: false,
                        onPeek: onPeekFurigana,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
