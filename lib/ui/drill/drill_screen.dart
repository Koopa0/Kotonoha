// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/data/services/speech_service.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/domain/models/drill_item.dart';
import 'package:kotonoha/domain/models/drill_session.dart';
import 'package:kotonoha/ui/drill/drill_viewmodel.dart';
import 'package:kotonoha/ui/drill/session_summary_screen.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/widgets/furigana_text.dart';
import 'package:kotonoha/ui/widgets/inflection_highlight_text.dart';
import 'package:kotonoha/ui/widgets/kana_typing_field.dart';
import 'package:kotonoha/ui/widgets/motion_widgets.dart';
import 'package:kotonoha/ui/widgets/speak_pill_button.dart';
import 'package:kotonoha/ui/widgets/tap_to_fix_sentence.dart';
import 'package:kotonoha/ui/widgets/tile_sentence_builder.dart';
import 'package:kotonoha/ui/widgets/washi_scaffold.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Unified one-handed practice stage supporting all 5 drill types.
class DrillScreen extends StatefulWidget {
  const DrillScreen({required this.plan, super.key});

  final DrillSessionPlan plan;

  static Route<void> route(DrillSessionPlan plan) =>
      MaterialPageRoute<void>(builder: (_) => DrillScreen(plan: plan));

  @override
  State<DrillScreen> createState() => _DrillScreenState();
}

class _DrillScreenState extends State<DrillScreen> {
  late final DrillViewModel _vm;
  late final SpeechService _speech;
  final TextEditingController _typingController = TextEditingController();
  int _lastSpokenIndex = -1;

  @override
  void initState() {
    super.initState();
    _speech = context.read<SpeechService>();
    _vm = DrillViewModel(
      plan: widget.plan,
      progress: context.read<StudyProgressRepository>(),
      settings: context.read<SettingsRepository>(),
      speech: _speech,
    );
    _maybeAutoSpeakListen();
  }

  @override
  void dispose() {
    unawaited(_speech.stop());
    _typingController.dispose();
    _vm.dispose();
    super.dispose();
  }

  void _maybeAutoSpeakListen() {
    final item = _vm.currentItem;
    if (item is ListenDrill &&
        !_vm.quietMode &&
        _lastSpokenIndex != _vm.currentIndex) {
      _lastSpokenIndex = _vm.currentIndex;
      unawaited(_vm.speakCurrent());
    }
  }

  void _handleNext() {
    HapticFeedback.selectionClick();
    _typingController.clear();
    final finished = _vm.next();
    if (finished) {
      final summary = _vm.buildSummary();
      unawaited(
        Navigator.of(context).pushReplacement(
          SessionSummaryScreen.route(summary: summary, plan: widget.plan),
        ),
      );
      return;
    }
    _maybeAutoSpeakListen();
  }

  FuriganaVisibility _effectiveFurigana(bool revealed) {
    if (revealed && _vm.furiganaMode != FuriganaPreference.off) {
      return FuriganaVisibility.always;
    }
    return switch (_vm.furiganaMode) {
      FuriganaPreference.always => FuriganaVisibility.always,
      FuriganaPreference.hiddenInDrill => FuriganaVisibility.tapToReveal,
      FuriganaPreference.off => FuriganaVisibility.off,
    };
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final curriculum = context.read<CurriculumRepository>();

    return WashiBackdrop(
      child: Scaffold(
        body: SafeArea(
          child: ListenableBuilder(
            listenable: _vm,
            builder: (context, _) {
              final item = _vm.currentItem;
              if (item == null) {
                return const Center(child: CircularProgressIndicator());
              }
              final unit = curriculum.unitById(item.unitId);
              final furiVisibility = _effectiveFurigana(_vm.revealed);

              return Column(
                children: [
                  _TopBar(
                    title: _vm.plan.title,
                    unitCode: unit?.code ?? '',
                    kindLabel: item.kind.labelZh,
                    isRequeued: _vm.isRequeuedTurn,
                    index: _vm.currentIndex + 1,
                    total: _vm.totalQueueLength,
                    progress: _vm.progressFraction,
                    furiganaMode: _vm.furiganaMode,
                    quietMode: _vm.quietMode,
                    showTypingToggle: item is ConjugationDrill,
                    typingMode: _vm.typingMode,
                    onClose: () => Navigator.of(context).pop(),
                    onCycleFurigana: _vm.cycleFuriganaMode,
                    onToggleQuietMode: () => unawaited(_vm.toggleQuietMode()),
                    onToggleTyping: _vm.toggleTypingMode,
                  ),
                  Expanded(
                    child: EditorialColumn(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AnimatedSwitcher(
                              duration: MediaQuery.disableAnimationsOf(context)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 240),
                              transitionBuilder: (child, anim) =>
                                  FadeTransition(
                                    opacity: anim,
                                    child: SlideTransition(
                                      position:
                                          Tween<Offset>(
                                            begin: const Offset(0.04, 0),
                                            end: Offset.zero,
                                          ).animate(
                                            CurvedAnimation(
                                              parent: anim,
                                              curve: Curves.easeOutCubic,
                                            ),
                                          ),
                                      child: child,
                                    ),
                                  ),
                              child: ShakeOnTrigger(
                                key: ValueKey('${item.id}-${_vm.currentIndex}'),
                                trigger: _vm.revealed && !_vm.currentCorrect,
                                child: _buildDrillBody(
                                  context: context,
                                  item: item,
                                  furiganaVisibility: furiVisibility,
                                  scheme: scheme,
                                  palette: palette,
                                ),
                              ),
                            ),
                            if (_vm.revealed) ...[
                              const SizedBox(height: 18),
                              _FeedbackCard(
                                item: item,
                                correct: _vm.currentCorrect,
                                isRequeuedTurn: _vm.isRequeuedTurn,
                                matchedAlternativeOrder:
                                    _vm.matchedAlternativeOrder,
                                countedForMastery:
                                    _vm.lastOutcomeCountedForMastery,
                                dualSlot1Correct: _vm.dualSlot1Correct,
                                dualSlot2Correct: _vm.dualSlot2Correct,
                                furiganaVisibility: furiVisibility,
                                speechSpeed: _vm.speechSpeed,
                                isSpeaking: _vm.isSpeaking,
                                onSpeak: () => unawaited(_vm.speakCurrent()),
                                onToggleSpeed: () =>
                                    unawaited(_vm.toggleSpeechSpeed()),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (_vm.revealed)
                    EditorialColumn(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _handleNext,
                            child: Text(
                              _vm.currentIndex + 1 >= _vm.totalQueueLength
                                  ? '完成結算'
                                  : '下一題',
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildDrillBody({
    required BuildContext context,
    required DrillItem item,
    required FuriganaVisibility furiganaVisibility,
    required ColorScheme scheme,
    required KotonohaPalette palette,
  }) {
    return switch (item) {
      final ParticleDrill d => _buildParticle(
        d,
        furiganaVisibility,
        scheme,
        palette,
      ),
      final ConjugationDrill d => _buildConjugation(d, scheme, palette),
      final BuildSentenceDrill d => _buildSentence(
        d,
        furiganaVisibility,
        scheme,
        palette,
      ),
      final ErrorDebugDrill d => _buildErrorDebug(
        d,
        furiganaVisibility,
        scheme,
        palette,
      ),
      final ListenDrill d => _buildListen(
        d,
        furiganaVisibility,
        scheme,
        palette,
      ),
      final DualSlotDrill d => _buildDualSlot(
        d,
        furiganaVisibility,
        scheme,
        palette,
      ),
    };
  }

  Widget _buildParticle(
    ParticleDrill drill,
    FuriganaVisibility furiganaVisibility,
    ColorScheme scheme,
    KotonohaPalette palette,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
            child: Column(
              children: [
                Text(
                  drill.promptZh,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 16),
                FuriganaText(
                  _vm.revealed ? drill.fullSentence : drill.sentenceTemplate,
                  visibility: furiganaVisibility,
                  fontSize: 24,
                  textAlign: TextAlign.center,
                  highlightBlank: !_vm.revealed,
                  onPeek: _vm.markFuriganaPeeked,
                ),
                if (!_vm.revealed &&
                    furiganaVisibility == FuriganaVisibility.tapToReveal)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      '輕點漢字可查看振假名',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 2.3,
          children: [
            for (var i = 0; i < drill.options.length; i++)
              _OptionTile(
                label: drill.options[i],
                useJpFont: true,
                furiganaVisibility: furiganaVisibility,
                state: _optionState(i, drill.correctIndex),
                onTap: _vm.revealed
                    ? null
                    : () => unawaited(_vm.selectOption(i)),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildConjugation(
    ConjugationDrill drill,
    ColorScheme scheme,
    KotonohaPalette palette,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _TagChip(
                      text: drill.wordClass.labelZh,
                      bg: scheme.surfaceContainerHigh,
                      fg: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    _TagChip(
                      text: drill.targetForm.labelZh,
                      bg: palette.inflectionSoft,
                      fg: palette.inflectionAccent,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  drill.baseWritten,
                  style: KotonohaTheme.jpTextStyle(
                    context,
                    fontSize: 34,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${drill.baseReading}　·　${drill.meaningZh}',
                  style: TextStyle(
                    fontSize: 15,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        if (_vm.typingMode)
          KanaTypingField(
            controller: _typingController,
            enabled: !_vm.revealed,
            onSubmit: () =>
                unawaited(_vm.submitConjugationTyping(_typingController.text)),
          )
        else if (!_vm.conjugationChoicesShown && !_vm.revealed)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: palette.hairline),
                ),
                child: Column(
                  children: [
                    Text(
                      '先在心裡完成變形',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '想好後點下方展開選項驗證，或切右上角鍵盤直接手打',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.tonal(
                onPressed: _vm.revealConjugationChoices,
                child: const Text('顯示選項驗證'),
              ),
            ],
          )
        else
          Column(
            children: [
              for (var i = 0; i < drill.options.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ConjugationOptionCard(
                    option: drill.options[i],
                    showHighlight: _vm.revealed,
                    state: _optionState(i, drill.correctIndex),
                    onTap: _vm.revealed
                        ? null
                        : () => unawaited(_vm.selectOption(i)),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildSentence(
    BuildSentenceDrill drill,
    FuriganaVisibility furiganaVisibility,
    ColorScheme scheme,
    KotonohaPalette palette,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            child: Column(
              children: [
                Text(
                  '請組成對應的日文句子',
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  drill.promptZh,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        TileSentenceBuilder(
          tiles: drill.tiles,
          chosenTileIndices: _vm.chosenTileIndices,
          disabled: _vm.revealed,
          furiganaVisibility: furiganaVisibility,
          onTapBankTile: _vm.tapBankTile,
          onTapChosenPosition: _vm.tapChosenTile,
          onClear: _vm.clearChosenTiles,
          onPeekFurigana: _vm.markFuriganaPeeked,
        ),
        if (!_vm.revealed) ...[
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _vm.chosenTileIndices.isEmpty
                ? null
                : () => unawaited(_vm.submitBuildSentence()),
            child: const Text('確認語序'),
          ),
        ],
      ],
    );
  }

  Widget _buildErrorDebug(
    ErrorDebugDrill drill,
    FuriganaVisibility furiganaVisibility,
    ColorScheme scheme,
    KotonohaPalette palette,
  ) {
    final pickedCorrectSegment =
        _vm.selectedErrorSegmentIndex == drill.errorIndex;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 22),
            child: Column(
              children: [
                _TagChip(
                  text: pickedCorrectSegment && !_vm.revealed
                      ? '抓到了！請選出正確改法'
                      : '步驟 1：點出句子裡出錯的那一塊',
                  bg: pickedCorrectSegment
                      ? palette.successSoft
                      : palette.errorSoft,
                  fg: pickedCorrectSegment
                      ? palette.successTone
                      : palette.errorTone,
                ),
                const SizedBox(height: 12),
                Text(
                  drill.promptZh,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                TapToFixSentence(
                  segments: drill.segments,
                  selectedSegmentIndex: _vm.selectedErrorSegmentIndex,
                  errorIndex: drill.errorIndex,
                  revealed: _vm.revealed,
                  furiganaVisibility: furiganaVisibility,
                  onSelectSegment: (i) => unawaited(_vm.selectErrorSegment(i)),
                  onPeekFurigana: _vm.markFuriganaPeeked,
                ),
              ],
            ),
          ),
        ),
        if (pickedCorrectSegment || _vm.revealed) ...[
          const SizedBox(height: 16),
          Text(
            '步驟 2：選擇正確修正',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < drill.corrections.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _OptionTile(
                label: drill.corrections[i],
                useJpFont: true,
                furiganaVisibility: furiganaVisibility,
                state: _optionState(i, drill.correctCorrectionIndex),
                onTap: _vm.revealed
                    ? null
                    : () => unawaited(_vm.selectOption(i)),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildListen(
    ListenDrill drill,
    FuriganaVisibility furiganaVisibility,
    ColorScheme scheme,
    KotonohaPalette palette,
  ) {
    final showTranscript = _vm.revealed || _vm.transcriptRevealed;
    final showSpeakFirst =
        drill.isResponsePrompt && !_vm.responseOptionsShown && !_vm.revealed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: Column(
              children: [
                Text(
                  drill.promptZh,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),
                SpeakPillButton(
                  onPlay: () => unawaited(_vm.speakCurrent()),
                  speed: _vm.speechSpeed,
                  onToggleSpeed: () => unawaited(_vm.toggleSpeechSpeed()),
                  isPlaying: _vm.isSpeaking,
                  label: _vm.quietMode ? '安靜模式中' : '再聽一次',
                ),
                if (_vm.listenAudioUnavailable && !_vm.revealed) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: palette.warningSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Text(
                          _vm.quietMode
                              ? '已開啟安靜模式，這題不計分也不影響熟練度。'
                              : '這台裝置目前無法播放日語語音，這題不會扣分或列入錯題。',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: palette.warningTone,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (!_vm.transcriptRevealed) ...[
                          const SizedBox(height: 6),
                          TextButton(
                            onPressed: _vm.revealListenTranscript,
                            child: const Text('改看日文原句作答'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                if (showTranscript) ...[
                  const SizedBox(height: 18),
                  FuriganaText(
                    drill.transcript,
                    visibility: furiganaVisibility,
                    fontSize: 21,
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (showSpeakFirst)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: scheme.surfaceContainer,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: palette.hairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '先試著自己用日文回答',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '聽完對方說的話，先在心裡或輕聲說出回應，再展開選項驗證。',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.tonal(
                  onPressed: _vm.revealResponseOptions,
                  child: const Text('我說完了，看選項驗證'),
                ),
              ],
            ),
          )
        else
          for (var i = 0; i < drill.options.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _OptionTile(
                label: drill.options[i],
                useJpFont: drill.isResponsePrompt,
                furiganaVisibility: furiganaVisibility,
                state: _optionState(i, drill.correctIndex),
                onTap: _vm.revealed
                    ? null
                    : () => unawaited(_vm.selectOption(i)),
              ),
            ),
      ],
    );
  }

  Widget _buildDualSlot(
    DualSlotDrill drill,
    FuriganaVisibility furiganaVisibility,
    ColorScheme scheme,
    KotonohaPalette palette,
  ) {
    String previewTemplate() {
      if (_vm.revealed) return drill.fullSentence;
      final parts = drill.sentenceTemplate.split('___');
      if (parts.length != 3) return drill.sentenceTemplate;
      final s1 = _vm.selectedSlot1 != null
          ? drill.slot1Options[_vm.selectedSlot1!]
          : '___';
      final s2 = _vm.selectedSlot2 != null
          ? drill.slot2Options[_vm.selectedSlot2!]
          : '___';
      return '${parts[0]}$s1${parts[1]}$s2${parts[2]}';
    }

    _OptionVisualState dualOptionState(int idx, int? selected, int correctIdx) {
      if (!_vm.revealed) {
        return idx == selected
            ? _OptionVisualState.selected
            : _OptionVisualState.idle;
      }
      if (idx == correctIdx) return _OptionVisualState.correct;
      if (idx == selected) return _OptionVisualState.wrong;
      return _OptionVisualState.dimmed;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
            child: Column(
              children: [
                Text(
                  drill.promptZh,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 16),
                FuriganaText(
                  previewTemplate(),
                  visibility: furiganaVisibility,
                  fontSize: 22,
                  textAlign: TextAlign.center,
                  highlightBlank: !_vm.revealed,
                  onPeek: _vm.markFuriganaPeeked,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '① ${drill.slot1LabelZh}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: scheme.primary,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < drill.slot1Options.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _OptionTile(
                  label: drill.slot1Options[i],
                  useJpFont: true,
                  furiganaVisibility: furiganaVisibility,
                  state: dualOptionState(
                    i,
                    _vm.selectedSlot1,
                    drill.slot1CorrectIndex,
                  ),
                  onTap: _vm.revealed ? null : () => _vm.selectDualSlot1(i),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),
        Text(
          '② ${drill.slot2LabelZh}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: palette.inflectionAccent,
          ),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < drill.slot2Options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _OptionTile(
              label: drill.slot2Options[i],
              useJpFont: true,
              furiganaVisibility: furiganaVisibility,
              state: dualOptionState(
                i,
                _vm.selectedSlot2,
                drill.slot2CorrectIndex,
              ),
              onTap: _vm.revealed ? null : () => _vm.selectDualSlot2(i),
            ),
          ),
        if (!_vm.revealed) ...[
          const SizedBox(height: 8),
          FilledButton(
            onPressed: (_vm.selectedSlot1 != null && _vm.selectedSlot2 != null)
                ? () => unawaited(_vm.submitDualSlot())
                : null,
            child: const Text('確認兩格答案'),
          ),
        ],
      ],
    );
  }

  _OptionVisualState _optionState(int index, int correctIndex) {
    if (!_vm.revealed) return _OptionVisualState.idle;
    if (index == correctIndex) return _OptionVisualState.correct;
    if (index == _vm.selectedOptionIndex) return _OptionVisualState.wrong;
    return _OptionVisualState.dimmed;
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.unitCode,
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
  });

  final String title;
  final String unitCode;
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

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded),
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
                              fontWeight: FontWeight.w700,
                              color: scheme.primary,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Text(
                          isRequeued ? '$kindLabel · 再確認一次' : kindLabel,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isRequeued
                                ? palette.warningTone
                                : scheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '$index / $total',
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
                    size: 20,
                  ),
                ),
              IconButton(
                onPressed: onToggleQuietMode,
                tooltip: quietMode ? '關閉安靜模式（恢復播音）' : '開啟安靜模式（不播音）',
                icon: Icon(
                  quietMode
                      ? Icons.volume_off_rounded
                      : Icons.volume_up_outlined,
                  size: 20,
                  color: quietMode ? scheme.primary : null,
                ),
              ),
              TextButton(
                onPressed: onCycleFurigana,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: const Size(0, 36),
                ),
                child: Text(furiLabel, style: const TextStyle(fontSize: 12)),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: progress),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => LinearProgressIndicator(
                  value: value,
                  minHeight: 4,
                  backgroundColor: palette.hairline,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _OptionVisualState { idle, selected, correct, wrong, dimmed }

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.useJpFont,
    required this.furiganaVisibility,
    required this.state,
    required this.onTap,
  });

  final String label;
  final bool useJpFont;
  final FuriganaVisibility furiganaVisibility;
  final _OptionVisualState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);

    final (bg, border, fg, opacity) = switch (state) {
      _OptionVisualState.idle => (
        scheme.surfaceContainer,
        palette.hairline,
        scheme.onSurface,
        1.0,
      ),
      _OptionVisualState.selected => (
        scheme.primaryContainer,
        scheme.primary,
        scheme.onPrimaryContainer,
        1.0,
      ),
      _OptionVisualState.correct => (
        palette.successSoft,
        palette.successTone,
        palette.successTone,
        1.0,
      ),
      _OptionVisualState.wrong => (
        palette.errorSoft,
        palette.errorTone,
        palette.errorTone,
        1.0,
      ),
      _OptionVisualState.dimmed => (
        scheme.surfaceContainerLow,
        palette.hairline,
        scheme.onSurfaceVariant,
        0.55,
      ),
    };

    return Opacity(
      opacity: opacity,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: border,
                width: state == _OptionVisualState.idle ? 1.1 : 1.8,
              ),
            ),
            alignment: Alignment.center,
            child: label.contains('[')
                ? FuriganaText(
                    label,
                    visibility: furiganaVisibility,
                    fontSize: useJpFont ? 19 : 15,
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
                            fontSize: 19,
                            fontWeight: FontWeight.w600,
                            color: fg,
                            height: 1.3,
                          )
                        : TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: fg,
                            height: 1.35,
                          ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _ConjugationOptionCard extends StatelessWidget {
  const _ConjugationOptionCard({
    required this.option,
    required this.showHighlight,
    required this.state,
    required this.onTap,
  });

  final ConjugationOption option;
  final bool showHighlight;
  final _OptionVisualState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final (bg, border, opacity) = switch (state) {
      _OptionVisualState.idle => (
        scheme.surfaceContainer,
        palette.hairline,
        1.0,
      ),
      _OptionVisualState.selected => (
        scheme.primaryContainer,
        scheme.primary,
        1.0,
      ),
      _OptionVisualState.correct => (
        palette.successSoft,
        palette.successTone,
        1.0,
      ),
      _OptionVisualState.wrong => (palette.errorSoft, palette.errorTone, 1.0),
      _OptionVisualState.dimmed => (
        scheme.surfaceContainerLow,
        palette.hairline,
        0.55,
      ),
    };

    return Opacity(
      opacity: opacity,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: border,
                width: state == _OptionVisualState.idle ? 1.1 : 1.8,
              ),
            ),
            child: showHighlight
                ? InflectionHighlightText(
                    stem: option.stem,
                    inflection: option.inflection,
                    reading: option.reading,
                    fontSize: 21,
                    centered: true,
                  )
                : Column(
                    children: [
                      Text(
                        option.written,
                        style: KotonohaTheme.jpTextStyle(
                          context,
                          fontSize: 21,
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
          ),
        ),
      ),
    );
  }
}

class _FeedbackCard extends StatelessWidget {
  const _FeedbackCard({
    required this.item,
    required this.correct,
    required this.isRequeuedTurn,
    required this.matchedAlternativeOrder,
    required this.countedForMastery,
    required this.dualSlot1Correct,
    required this.dualSlot2Correct,
    required this.furiganaVisibility,
    required this.speechSpeed,
    required this.isSpeaking,
    required this.onSpeak,
    required this.onToggleSpeed,
  });

  final DrillItem item;
  final bool correct;
  final bool isRequeuedTurn;
  final bool matchedAlternativeOrder;
  final bool countedForMastery;
  final bool dualSlot1Correct;
  final bool dualSlot2Correct;
  final FuriganaVisibility furiganaVisibility;
  final SpeechSpeed speechSpeed;
  final bool isSpeaking;
  final VoidCallback onSpeak;
  final VoidCallback onToggleSpeed;

  String? _diagnosticNote() {
    if (!countedForMastery) {
      return '本次未播音，此題不計入熟練度與錯題紀錄。';
    }
    if (isRequeuedTurn && correct) {
      return '本輪已修正完成！下次複習會再確認一次記憶是否穩定。';
    }
    if (matchedAlternativeOrder && correct) {
      return '這樣排列也很自然！下方是本課建議的標準語序：';
    }
    if (!correct && item is DualSlotDrill) {
      final d = item as DualSlotDrill;
      if (dualSlot1Correct && !dualSlot2Correct) {
        return '① ${d.slot1LabelZh}選對了，但 ② ${d.slot2LabelZh}需要再調整。';
      }
      if (!dualSlot1Correct && dualSlot2Correct) {
        return '② ${d.slot2LabelZh}選對了，但 ① ${d.slot1LabelZh}搭配錯了。';
      }
      return '兩格搭配都有些落差，對照下方完整句感受助詞與動詞的連動。';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final accentBg = correct ? palette.successSoft : palette.errorSoft;
    final accentFg = correct ? palette.successTone : palette.errorTone;

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: accentFg.withValues(alpha: 0.6),
            width: 1.4,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: accentBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        correct
                            ? Icons.check_circle_outline_rounded
                            : Icons.lightbulb_outline_rounded,
                        size: 16,
                        color: accentFg,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        correct ? '答對了' : '看看差異',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: accentFg,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                SpeakPillButton(
                  onPlay: onSpeak,
                  speed: speechSpeed,
                  onToggleSpeed: onToggleSpeed,
                  isPlaying: isSpeaking,
                  label: item is ListenDrill ? '重聽' : '聽整句',
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_diagnosticNote() case final note?) ...[
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  note,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
            GestureDetector(
              onTap: onSpeak,
              behavior: HitTestBehavior.opaque,
              child: item is ConjugationDrill
                  ? InflectionHighlightText(
                      stem: (item as ConjugationDrill).correctOption.stem,
                      inflection:
                          (item as ConjugationDrill).correctOption.inflection,
                      reading: (item as ConjugationDrill).correctOption.reading,
                    )
                  : FuriganaText(
                      item.revealSentence,
                      visibility: furiganaVisibility,
                      fontSize: 21,
                    ),
            ),
            const SizedBox(height: 10),
            Text(
              item.explanationZh,
              style: TextStyle(
                fontSize: 14,
                height: 1.6,
                color: scheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.text, required this.bg, required this.fg});

  final String text;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}
