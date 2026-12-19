// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:kotonoha/domain/models/drill_item.dart';
import 'package:kotonoha/ui/drill/drill_option_widgets.dart';
import 'package:kotonoha/ui/drill/drill_viewmodel.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/widgets/furigana_text.dart';
import 'package:kotonoha/ui/widgets/kana_typing_field.dart';
import 'package:material_ui/material_ui.dart';

/// Lower thumb-zone answer dock rendering the controls for each [DrillItem].
class DrillAnswerDock extends StatelessWidget {
  const DrillAnswerDock({
    required this.vm,
    required this.item,
    required this.furiganaVisibility,
    required this.typingController,
    required this.showKeycaps,
    super.key,
  });

  final DrillViewModel vm;
  final DrillItem item;
  final FuriganaVisibility furiganaVisibility;
  final TextEditingController typingController;
  final bool showKeycaps;

  DrillOptionVisualState _optionState(int index, int correctIndex) {
    if (!vm.revealed) return DrillOptionVisualState.idle;
    if (index == correctIndex) return DrillOptionVisualState.correct;
    if (index == vm.selectedOptionIndex) return DrillOptionVisualState.wrong;
    return DrillOptionVisualState.dimmed;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);

    return switch (item) {
      final ParticleDrill d => Column(
        children: [
          for (var i = 0; i < d.options.length; i += 2) ...[
            if (i > 0) const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: DrillOptionTile(
                      label: d.options[i],
                      useJpFont: true,
                      furiganaVisibility: furiganaVisibility,
                      state: _optionState(i, d.correctIndex),
                      shortcutNumber: showKeycaps && !vm.revealed
                          ? i + 1
                          : null,
                      onTap: () => unawaited(vm.selectOption(i)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: i + 1 < d.options.length
                        ? DrillOptionTile(
                            label: d.options[i + 1],
                            useJpFont: true,
                            furiganaVisibility: furiganaVisibility,
                            state: _optionState(i + 1, d.correctIndex),
                            shortcutNumber: showKeycaps && !vm.revealed
                                ? i + 2
                                : null,
                            onTap: () => unawaited(vm.selectOption(i + 1)),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      final ConjugationDrill d => _buildConjugationDock(d, scheme),
      final BuildSentenceDrill _ => SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: vm.chosenTileIndices.isEmpty
              ? null
              : () => unawaited(vm.submitBuildSentence()),
          child: const Text('確認語序'),
        ),
      ),
      final ErrorDebugDrill d =>
        vm.selectedErrorSegmentIndex == d.errorIndex
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    container: true,
                    liveRegion: true,
                    child: Text(
                      '步驟 2 · 選擇正確修正',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < d.corrections.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: DrillOptionTile(
                        label: d.corrections[i],
                        useJpFont: true,
                        furiganaVisibility: furiganaVisibility,
                        state: _optionState(i, d.correctCorrectionIndex),
                        shortcutNumber: showKeycaps && !vm.revealed
                            ? i + 1
                            : null,
                        onTap: () => unawaited(vm.selectOption(i)),
                      ),
                    ),
                ],
              )
            : const SizedBox.shrink(),
      final ListenDrill d => _buildListenDock(d, scheme),
      final DualSlotDrill d => _buildDualSlotDock(d, scheme, palette),
    };
  }

  Widget _buildConjugationDock(ConjugationDrill drill, ColorScheme scheme) {
    if (vm.typingMode) {
      return KanaTypingField(
        controller: typingController,
        enabled: !vm.revealed,
        onSubmit: () =>
            unawaited(vm.submitConjugationTyping(typingController.text)),
      );
    }
    if (!vm.conjugationChoicesShown) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '先在心裡完成變形，再展開選項驗證（或點右上角鍵盤手打）',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: vm.revealConjugationChoices,
            child: const Text('顯示選項驗證'),
          ),
        ],
      );
    }
    return Column(
      children: [
        for (var i = 0; i < drill.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ConjugationOptionCard(
              option: drill.options[i],
              showHighlight: vm.revealed,
              state: _optionState(i, drill.correctIndex),
              shortcutNumber: showKeycaps && !vm.revealed ? i + 1 : null,
              onTap: () => unawaited(vm.selectOption(i)),
            ),
          ),
      ],
    );
  }

  Widget _buildListenDock(ListenDrill drill, ColorScheme scheme) {
    if (drill.isResponsePrompt && !vm.responseOptionsShown) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '先試著輕聲或心裡用日文回答對方',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: vm.revealResponseOptions,
            child: const Text('我說完了，看選項驗證'),
          ),
        ],
      );
    }
    return Column(
      children: [
        for (var i = 0; i < drill.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DrillOptionTile(
              label: drill.options[i],
              useJpFont: drill.isResponsePrompt,
              furiganaVisibility: furiganaVisibility,
              state: _optionState(i, drill.correctIndex),
              shortcutNumber: showKeycaps && !vm.revealed ? i + 1 : null,
              onTap: () => unawaited(vm.selectOption(i)),
            ),
          ),
      ],
    );
  }

  Widget _buildDualSlotDock(
    DualSlotDrill drill,
    ColorScheme scheme,
    KotonohaPalette palette,
  ) {
    DrillOptionVisualState dualOptionState(
      int idx,
      int? selected,
      int correctIdx,
    ) {
      if (!vm.revealed) {
        return idx == selected
            ? DrillOptionVisualState.selected
            : DrillOptionVisualState.idle;
      }
      if (idx == correctIdx) return DrillOptionVisualState.correct;
      if (idx == selected) return DrillOptionVisualState.wrong;
      return DrillOptionVisualState.dimmed;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '① ${drill.slot1LabelZh}',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: scheme.primary,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (var i = 0; i < drill.slot1Options.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: DrillOptionTile(
                  label: drill.slot1Options[i],
                  useJpFont: true,
                  furiganaVisibility: furiganaVisibility,
                  state: dualOptionState(
                    i,
                    vm.selectedSlot1,
                    drill.slot1CorrectIndex,
                  ),
                  onTap: () => vm.selectDualSlot1(i),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        Text(
          '② ${drill.slot2LabelZh}',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: palette.inflectionAccent,
          ),
        ),
        const SizedBox(height: 6),
        for (var i = 0; i < drill.slot2Options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: DrillOptionTile(
              label: drill.slot2Options[i],
              useJpFont: true,
              furiganaVisibility: furiganaVisibility,
              state: dualOptionState(
                i,
                vm.selectedSlot2,
                drill.slot2CorrectIndex,
              ),
              onTap: () => vm.selectDualSlot2(i),
            ),
          ),
        const SizedBox(height: 6),
        FilledButton(
          onPressed: (vm.selectedSlot1 != null && vm.selectedSlot2 != null)
              ? () => unawaited(vm.submitDualSlot())
              : null,
          child: const Text('確認兩格答案'),
        ),
      ],
    );
  }
}
