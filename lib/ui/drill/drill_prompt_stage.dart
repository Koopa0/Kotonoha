// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:kotonoha/domain/models/drill_item.dart';
import 'package:kotonoha/ui/drill/drill_viewmodel.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/widgets/furigana_text.dart';
import 'package:kotonoha/ui/widgets/speak_pill_button.dart';
import 'package:kotonoha/ui/widgets/tap_to_fix_sentence.dart';
import 'package:kotonoha/ui/widgets/tile_sentence_builder.dart';
import 'package:material_ui/material_ui.dart';

/// Upper editorial prompt canvas rendering the active [DrillItem].
class DrillPromptStage extends StatelessWidget {
  const DrillPromptStage({
    required this.vm,
    required this.item,
    required this.furiganaVisibility,
    super.key,
  });

  final DrillViewModel vm;
  final DrillItem item;
  final FuriganaVisibility furiganaVisibility;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);

    return switch (item) {
      final ParticleDrill d => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            d.promptZh,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 22),
          FuriganaText(
            vm.revealed ? d.fullSentence : d.sentenceTemplate,
            visibility: furiganaVisibility,
            fontSize: 27,
            textAlign: TextAlign.center,
            highlightBlank: !vm.revealed,
            onPeek: vm.markFuriganaPeeked,
          ),
          if (!vm.revealed &&
              furiganaVisibility == FuriganaVisibility.tapToReveal)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(
                '輕點漢字可查看振假名',
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ),
        ],
      ),
      final ConjugationDrill d => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${d.wordClass.labelZh}  ·  ${d.targetForm.labelZh}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: palette.inflectionAccent,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            d.baseWritten,
            style: KotonohaTheme.jpTextStyle(
              context,
              fontSize: 40,
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${d.baseReading}　·　${d.meaningZh}',
            style: TextStyle(fontSize: 15, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
      final BuildSentenceDrill d => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '組成日文句子',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: scheme.primary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            d.promptZh,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          TileSentenceBuilder(
            tiles: d.tiles,
            chosenTileIndices: vm.chosenTileIndices,
            disabled: vm.revealed,
            furiganaVisibility: furiganaVisibility,
            onTapBankTile: vm.tapBankTile,
            onTapChosenPosition: vm.tapChosenTile,
            onClear: vm.clearChosenTiles,
            onPeekFurigana: vm.markFuriganaPeeked,
          ),
        ],
      ),
      final ErrorDebugDrill d => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            container: true,
            liveRegion: true,
            child: Text(
              vm.selectedErrorSegmentIndex == d.errorIndex && !vm.revealed
                  ? '抓到了 · 請在下方選出正確改法'
                  : '步驟 1 · 點出句子裡出錯的那一塊',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: vm.selectedErrorSegmentIndex == d.errorIndex
                    ? palette.successTone
                    : palette.errorTone,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            d.promptZh,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: scheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          TapToFixSentence(
            segments: d.segments,
            selectedSegmentIndex: vm.selectedErrorSegmentIndex,
            errorIndex: d.errorIndex,
            revealed: vm.revealed,
            furiganaVisibility: furiganaVisibility,
            onSelectSegment: (i) => unawaited(vm.selectErrorSegment(i)),
            onPeekFurigana: vm.markFuriganaPeeked,
          ),
        ],
      ),
      final ListenDrill d => _buildListenPrompt(d, scheme, palette),
      final DualSlotDrill d => _buildDualSlotPrompt(d, scheme),
    };
  }

  Widget _buildListenPrompt(
    ListenDrill drill,
    ColorScheme scheme,
    KotonohaPalette palette,
  ) {
    final showTranscript = vm.revealed || vm.transcriptRevealed;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          drill.promptZh,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14.5,
            color: scheme.onSurfaceVariant,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 22),
        SpeakPillButton(
          onPlay: () => unawaited(vm.speakCurrent()),
          speed: vm.speechSpeed,
          onToggleSpeed: () => unawaited(vm.toggleSpeechSpeed()),
          isPlaying: vm.isSpeaking,
          label: vm.quietMode
              ? '安靜模式中'
              : vm.listenAudioUnavailable
              ? '重試播音'
              : (kIsWeb && !vm.audioConfirmedPlayed)
              ? '點擊播音'
              : '再聽一次',
        ),
        if (vm.listenAudioUnavailable && !vm.revealed) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: palette.warningSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Semantics(
                  container: true,
                  liveRegion: true,
                  child: Text(
                    vm.quietMode
                        ? '已開啟安靜模式，這題不計分也不影響熟練度。'
                        : '這台裝置目前無法播放日語語音，這題不會扣分或列入錯題。',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: palette.warningTone,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (!vm.transcriptRevealed) ...[
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: vm.revealListenTranscript,
                    child: const Text('改看日文原句作答'),
                  ),
                ],
              ],
            ),
          ),
        ],
        if (showTranscript) ...[
          const SizedBox(height: 20),
          FuriganaText(
            drill.transcript,
            visibility: furiganaVisibility,
            fontSize: 23,
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }

  Widget _buildDualSlotPrompt(DualSlotDrill drill, ColorScheme scheme) {
    String previewTemplate() {
      if (vm.revealed) return drill.fullSentence;
      final parts = drill.sentenceTemplate.split('___');
      if (parts.length != 3) return drill.sentenceTemplate;
      final s1 = vm.selectedSlot1 != null
          ? drill.slot1Options[vm.selectedSlot1!]
          : '___';
      final s2 = vm.selectedSlot2 != null
          ? drill.slot2Options[vm.selectedSlot2!]
          : '___';
      return '${parts[0]}$s1${parts[1]}$s2${parts[2]}';
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          drill.promptZh,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: scheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 20),
        FuriganaText(
          previewTemplate(),
          visibility: furiganaVisibility,
          fontSize: 24,
          textAlign: TextAlign.center,
          highlightBlank: !vm.revealed,
          onPeek: vm.markFuriganaPeeked,
        ),
      ],
    );
  }
}
