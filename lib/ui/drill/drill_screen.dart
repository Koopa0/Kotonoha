// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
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

/// Precision two-zone one-handed practice stage across all 6 drill types:
/// - Upper canvas: breathable Japanese prompt floating directly on washi paper.
/// - Lower thumb dock: tactile choices, typing, or editorial feedback panel.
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
  final FocusNode _keyboardFocusNode = FocusNode(debugLabel: 'drill-keyboard');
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
    _keyboardFocusNode.dispose();
    _typingController.dispose();
    _vm.dispose();
    super.dispose();
  }

  bool _isTextFieldFocused() {
    final focusContext = FocusManager.instance.primaryFocus?.context;
    if (focusContext == null) return false;
    return focusContext.widget is EditableText ||
        focusContext.findAncestorStateOfType<EditableTextState>() != null;
  }

  int? _choiceIndexForKey(LogicalKeyboardKey key) {
    if (key == LogicalKeyboardKey.digit1 || key == LogicalKeyboardKey.numpad1) {
      return 0;
    }
    if (key == LogicalKeyboardKey.digit2 || key == LogicalKeyboardKey.numpad2) {
      return 1;
    }
    if (key == LogicalKeyboardKey.digit3 || key == LogicalKeyboardKey.numpad3) {
      return 2;
    }
    if (key == LogicalKeyboardKey.digit4 || key == LogicalKeyboardKey.numpad4) {
      return 3;
    }
    return null;
  }

  KeyEventResult _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent || _isTextFieldFocused()) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      Navigator.of(context).pop();
      return KeyEventResult.handled;
    }
    final item = _vm.currentItem;
    if (item == null) return KeyEventResult.ignored;

    if (key == LogicalKeyboardKey.keyR) {
      unawaited(_vm.speakCurrent());
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.space) {
      if (_vm.revealed) {
        _handleNext();
        return KeyEventResult.handled;
      }
      if (item is ConjugationDrill &&
          !_vm.typingMode &&
          !_vm.conjugationChoicesShown) {
        _vm.revealConjugationChoices();
        return KeyEventResult.handled;
      }
      if (item is ListenDrill &&
          item.isResponsePrompt &&
          !_vm.responseOptionsShown) {
        _vm.revealResponseOptions();
        return KeyEventResult.handled;
      }
      if (item is BuildSentenceDrill && _vm.chosenTileIndices.isNotEmpty) {
        unawaited(_vm.submitBuildSentence());
        return KeyEventResult.handled;
      }
      if (item is DualSlotDrill &&
          _vm.selectedSlot1 != null &&
          _vm.selectedSlot2 != null) {
        unawaited(_vm.submitDualSlot());
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (_vm.revealed) return KeyEventResult.ignored;
    final choiceIndex = _choiceIndexForKey(key);
    if (choiceIndex == null) return KeyEventResult.ignored;

    switch (item) {
      case final ParticleDrill d:
        if (choiceIndex < d.options.length) {
          unawaited(_vm.selectOption(choiceIndex));
          return KeyEventResult.handled;
        }
      case final ListenDrill d:
        if ((!d.isResponsePrompt || _vm.responseOptionsShown) &&
            choiceIndex < d.options.length) {
          unawaited(_vm.selectOption(choiceIndex));
          return KeyEventResult.handled;
        }
      case final ConjugationDrill d:
        if (!_vm.typingMode &&
            _vm.conjugationChoicesShown &&
            choiceIndex < d.options.length) {
          unawaited(_vm.selectOption(choiceIndex));
          return KeyEventResult.handled;
        }
      case final ErrorDebugDrill d:
        if (_vm.selectedErrorSegmentIndex == d.errorIndex &&
            choiceIndex < d.corrections.length) {
          unawaited(_vm.selectOption(choiceIndex));
          return KeyEventResult.handled;
        }
      case BuildSentenceDrill():
      case DualSlotDrill():
        return KeyEventResult.ignored;
    }
    return KeyEventResult.ignored;
  }

  void _maybeAutoSpeakListen() {
    final item = _vm.currentItem;
    // On Web, browsers block speechSynthesis before a user gesture; let the
    // learner click or press R to trigger playback reliably.
    if (!kIsWeb &&
        item is ListenDrill &&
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
    if (!_vm.typingMode) {
      _keyboardFocusNode.requestFocus();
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
    final isWide = MediaQuery.sizeOf(context).width >= 840;

    return Focus(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: (_, event) => _handleKeyEvent(event),
      child: WashiBackdrop(
        child: Scaffold(
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, outerConstraints) {
                final maxDockHeight = (outerConstraints.maxHeight * 0.56).clamp(
                  0.0,
                  outerConstraints.maxHeight,
                );
                return ListenableBuilder(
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
                          unitCode: unit?.code ?? '',
                          unitTitle: unit?.titleZh ?? '',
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
                          onToggleQuietMode: () =>
                              unawaited(_vm.toggleQuietMode()),
                          onToggleTyping: _vm.toggleTypingMode,
                        ),
                        // Upper editorial prompt stage: breathes centered on the paper.
                        Expanded(
                          child: EditorialColumn(
                            maxWidth: isWide ? 740 : 600,
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                return SingleChildScrollView(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 16,
                                  ),
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minHeight: (constraints.maxHeight - 32)
                                          .clamp(0.0, double.infinity),
                                    ),
                                    child: Center(
                                      child: AnimatedSwitcher(
                                        duration:
                                            MediaQuery.disableAnimationsOf(
                                              context,
                                            )
                                            ? Duration.zero
                                            : const Duration(milliseconds: 220),
                                        transitionBuilder: (child, anim) =>
                                            FadeTransition(
                                              opacity: anim,
                                              child: SlideTransition(
                                                position:
                                                    Tween<Offset>(
                                                      begin: const Offset(
                                                        0.03,
                                                        0,
                                                      ),
                                                      end: Offset.zero,
                                                    ).animate(
                                                      CurvedAnimation(
                                                        parent: anim,
                                                        curve:
                                                            Curves.easeOutCubic,
                                                      ),
                                                    ),
                                                child: child,
                                              ),
                                            ),
                                        child: ShakeOnTrigger(
                                          key: ValueKey(
                                            '${item.id}-${_vm.currentIndex}',
                                          ),
                                          trigger:
                                              _vm.revealed &&
                                              !_vm.currentCorrect,
                                          child: _buildPromptStage(
                                            context: context,
                                            item: item,
                                            furiganaVisibility: furiVisibility,
                                            scheme: scheme,
                                            palette: palette,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        // Lower thumb-zone dock: tactile answer deck or editorial feedback.
                        EditorialColumn(
                          maxWidth: isWide ? 740 : 600,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight: maxDockHeight,
                            ),
                            child: _vm.revealed
                                ? _FeedbackDock(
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
                                    isLastItem:
                                        _vm.currentIndex + 1 >=
                                        _vm.totalQueueLength,
                                    onSpeak: () =>
                                        unawaited(_vm.speakCurrent()),
                                    onToggleSpeed: () =>
                                        unawaited(_vm.toggleSpeechSpeed()),
                                    onNext: _handleNext,
                                  )
                                : SingleChildScrollView(
                                    padding: const EdgeInsets.fromLTRB(
                                      20,
                                      8,
                                      20,
                                      20,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        _buildAnswerDock(
                                          context: context,
                                          item: item,
                                          furiganaVisibility: furiVisibility,
                                          scheme: scheme,
                                          palette: palette,
                                          showKeycaps: isWide,
                                        ),
                                        if (isWide) ...[
                                          const SizedBox(height: 10),
                                          Text(
                                            '1–4 選擇  ·  Enter 繼續  ·  R 朗讀  ·  Esc 返回',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: scheme.onSurfaceVariant
                                                  .withValues(alpha: 0.72),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPromptStage({
    required BuildContext context,
    required DrillItem item,
    required FuriganaVisibility furiganaVisibility,
    required ColorScheme scheme,
    required KotonohaPalette palette,
  }) {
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
            _vm.revealed ? d.fullSentence : d.sentenceTemplate,
            visibility: furiganaVisibility,
            fontSize: 27,
            textAlign: TextAlign.center,
            highlightBlank: !_vm.revealed,
            onPeek: _vm.markFuriganaPeeked,
          ),
          if (!_vm.revealed &&
              furiganaVisibility == FuriganaVisibility.tapToReveal)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(
                '輕點漢字可查看振假名',
                style: TextStyle(
                  fontSize: 12,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
                ),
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
            chosenTileIndices: _vm.chosenTileIndices,
            disabled: _vm.revealed,
            furiganaVisibility: furiganaVisibility,
            onTapBankTile: _vm.tapBankTile,
            onTapChosenPosition: _vm.tapChosenTile,
            onClear: _vm.clearChosenTiles,
            onPeekFurigana: _vm.markFuriganaPeeked,
          ),
        ],
      ),
      final ErrorDebugDrill d => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _vm.selectedErrorSegmentIndex == d.errorIndex && !_vm.revealed
                ? '抓到了 · 請在下方選出正確改法'
                : '步驟 1 · 點出句子裡出錯的那一塊',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: _vm.selectedErrorSegmentIndex == d.errorIndex
                  ? palette.successTone
                  : palette.errorTone,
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
            selectedSegmentIndex: _vm.selectedErrorSegmentIndex,
            errorIndex: d.errorIndex,
            revealed: _vm.revealed,
            furiganaVisibility: furiganaVisibility,
            onSelectSegment: (i) => unawaited(_vm.selectErrorSegment(i)),
            onPeekFurigana: _vm.markFuriganaPeeked,
          ),
        ],
      ),
      final ListenDrill d => _buildListenPrompt(
        d,
        furiganaVisibility,
        scheme,
        palette,
      ),
      final DualSlotDrill d => _buildDualSlotPrompt(
        d,
        furiganaVisibility,
        scheme,
      ),
    };
  }

  Widget _buildListenPrompt(
    ListenDrill drill,
    FuriganaVisibility furiganaVisibility,
    ColorScheme scheme,
    KotonohaPalette palette,
  ) {
    final showTranscript = _vm.revealed || _vm.transcriptRevealed;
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
          onPlay: () => unawaited(_vm.speakCurrent()),
          speed: _vm.speechSpeed,
          onToggleSpeed: () => unawaited(_vm.toggleSpeechSpeed()),
          isPlaying: _vm.isSpeaking,
          label: _vm.quietMode
              ? '安靜模式中'
              : (kIsWeb &&
                    !_vm.audioConfirmedPlayed &&
                    !_vm.listenAudioUnavailable)
              ? '點擊播音'
              : '再聽一次',
        ),
        if (_vm.listenAudioUnavailable && !_vm.revealed) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                  const SizedBox(height: 4),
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

  Widget _buildDualSlotPrompt(
    DualSlotDrill drill,
    FuriganaVisibility furiganaVisibility,
    ColorScheme scheme,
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
          highlightBlank: !_vm.revealed,
          onPeek: _vm.markFuriganaPeeked,
        ),
      ],
    );
  }

  Widget _buildAnswerDock({
    required BuildContext context,
    required DrillItem item,
    required FuriganaVisibility furiganaVisibility,
    required ColorScheme scheme,
    required KotonohaPalette palette,
    required bool showKeycaps,
  }) {
    return switch (item) {
      final ParticleDrill d => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          mainAxisExtent: showKeycaps ? 60 : 66,
        ),
        itemCount: d.options.length,
        itemBuilder: (_, i) => _OptionTile(
          label: d.options[i],
          useJpFont: true,
          furiganaVisibility: furiganaVisibility,
          state: _optionState(i, d.correctIndex),
          shortcutNumber: showKeycaps && !_vm.revealed ? i + 1 : null,
          onTap: () => unawaited(_vm.selectOption(i)),
        ),
      ),
      final ConjugationDrill d => _buildConjugationDock(
        d,
        scheme,
        showKeycaps: showKeycaps,
      ),
      final BuildSentenceDrill _ => SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: _vm.chosenTileIndices.isEmpty
              ? null
              : () => unawaited(_vm.submitBuildSentence()),
          child: const Text('確認語序'),
        ),
      ),
      final ErrorDebugDrill d =>
        _vm.selectedErrorSegmentIndex == d.errorIndex
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '步驟 2 · 選擇正確修正',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < d.corrections.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _OptionTile(
                        label: d.corrections[i],
                        useJpFont: true,
                        furiganaVisibility: furiganaVisibility,
                        state: _optionState(i, d.correctCorrectionIndex),
                        shortcutNumber: showKeycaps && !_vm.revealed
                            ? i + 1
                            : null,
                        onTap: () => unawaited(_vm.selectOption(i)),
                      ),
                    ),
                ],
              )
            : const SizedBox.shrink(),
      final ListenDrill d => _buildListenDock(
        d,
        furiganaVisibility,
        scheme,
        palette,
        showKeycaps: showKeycaps,
      ),
      final DualSlotDrill d => _buildDualSlotDock(
        d,
        furiganaVisibility,
        scheme,
        palette,
      ),
    };
  }

  Widget _buildConjugationDock(
    ConjugationDrill drill,
    ColorScheme scheme, {
    required bool showKeycaps,
  }) {
    if (_vm.typingMode) {
      return KanaTypingField(
        controller: _typingController,
        enabled: !_vm.revealed,
        onSubmit: () =>
            unawaited(_vm.submitConjugationTyping(_typingController.text)),
      );
    }
    if (!_vm.conjugationChoicesShown) {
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
            onPressed: _vm.revealConjugationChoices,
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
            child: _ConjugationOptionCard(
              option: drill.options[i],
              showHighlight: _vm.revealed,
              state: _optionState(i, drill.correctIndex),
              shortcutNumber: showKeycaps && !_vm.revealed ? i + 1 : null,
              onTap: () => unawaited(_vm.selectOption(i)),
            ),
          ),
      ],
    );
  }

  Widget _buildListenDock(
    ListenDrill drill,
    FuriganaVisibility furiganaVisibility,
    ColorScheme scheme,
    KotonohaPalette palette, {
    required bool showKeycaps,
  }) {
    if (drill.isResponsePrompt && !_vm.responseOptionsShown) {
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
            onPressed: _vm.revealResponseOptions,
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
            child: _OptionTile(
              label: drill.options[i],
              useJpFont: drill.isResponsePrompt,
              furiganaVisibility: furiganaVisibility,
              state: _optionState(i, drill.correctIndex),
              shortcutNumber: showKeycaps && !_vm.revealed ? i + 1 : null,
              onTap: () => unawaited(_vm.selectOption(i)),
            ),
          ),
      ],
    );
  }

  Widget _buildDualSlotDock(
    DualSlotDrill drill,
    FuriganaVisibility furiganaVisibility,
    ColorScheme scheme,
    KotonohaPalette palette,
  ) {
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
                child: _OptionTile(
                  label: drill.slot1Options[i],
                  useJpFont: true,
                  furiganaVisibility: furiganaVisibility,
                  state: dualOptionState(
                    i,
                    _vm.selectedSlot1,
                    drill.slot1CorrectIndex,
                  ),
                  onTap: () => _vm.selectDualSlot1(i),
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
            child: _OptionTile(
              label: drill.slot2Options[i],
              useJpFont: true,
              furiganaVisibility: furiganaVisibility,
              state: dualOptionState(
                i,
                _vm.selectedSlot2,
                drill.slot2CorrectIndex,
              ),
              onTap: () => _vm.selectDualSlot2(i),
            ),
          ),
        const SizedBox(height: 6),
        FilledButton(
          onPressed: (_vm.selectedSlot1 != null && _vm.selectedSlot2 != null)
              ? () => unawaited(_vm.submitDualSlot())
              : null,
          child: const Text('確認兩格答案'),
        ),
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
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: progress),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) => LinearProgressIndicator(
            value: value,
            minHeight: 2.5,
            backgroundColor: palette.hairline.withValues(alpha: 0.6),
          ),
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
                                ? '$kindLabel · 再確認一次'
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
              Tooltip(
                message: quietMode ? '關閉安靜模式（恢復播音）' : '開啟安靜模式（不播音）',
                child: TextButton.icon(
                  onPressed: onToggleQuietMode,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 34),
                  ),
                  icon: Icon(
                    quietMode
                        ? Icons.volume_off_rounded
                        : Icons.hearing_rounded,
                    size: 16,
                    color: quietMode ? scheme.primary : scheme.onSurfaceVariant,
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
              TextButton(
                onPressed: onCycleFurigana,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 34),
                ),
                child: Text(furiLabel, style: const TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

enum _OptionVisualState { idle, selected, correct, wrong, dimmed }

class _KeycapBadge extends StatelessWidget {
  const _KeycapBadge({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    return Container(
      width: 22,
      height: 22,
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
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.useJpFont,
    required this.furiganaVisibility,
    required this.state,
    required this.onTap,
    this.shortcutNumber,
  });

  final String label;
  final bool useJpFont;
  final FuriganaVisibility furiganaVisibility;
  final _OptionVisualState state;
  final VoidCallback? onTap;
  final int? shortcutNumber;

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
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: border,
                width: state == _OptionVisualState.idle ? 0.9 : 1.6,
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
                      child: _KeycapBadge(number: shortcutNumber!),
                    ),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: shortcutNumber != null ? 26 : 0,
                    ),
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
                  ),
                ],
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
    this.shortcutNumber,
  });

  final ConjugationOption option;
  final bool showHighlight;
  final _OptionVisualState state;
  final VoidCallback? onTap;
  final int? shortcutNumber;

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
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: border,
                width: state == _OptionVisualState.idle ? 0.9 : 1.6,
              ),
            ),
            child: SizedBox(
              width: double.infinity,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (shortcutNumber != null)
                    Positioned(
                      left: 0,
                      child: _KeycapBadge(number: shortcutNumber!),
                    ),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: shortcutNumber != null ? 26 : 0,
                    ),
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
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeedbackDock extends StatelessWidget {
  const _FeedbackDock({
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
    required this.isLastItem,
    required this.onSpeak,
    required this.onToggleSpeed,
    required this.onNext,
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
  final bool isLastItem;
  final VoidCallback onSpeak;
  final VoidCallback onToggleSpeed;
  final VoidCallback onNext;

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
    final accentFg = correct ? palette.successTone : palette.errorTone;

    return Semantics(
      liveRegion: true,
      child: Container(
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: palette.hairline, width: 0.9)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 3.5,
                    height: 18,
                    decoration: BoxDecoration(
                      color: accentFg,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    correct ? '答對了' : '看看差異',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: accentFg,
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
              if (_diagnosticNote() case final note?) ...[
                const SizedBox(height: 10),
                Text(
                  note,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              SelectionArea(
                child: GestureDetector(
                  onTap: onSpeak,
                  behavior: HitTestBehavior.opaque,
                  child: item is ConjugationDrill
                      ? InflectionHighlightText(
                          stem: (item as ConjugationDrill).correctOption.stem,
                          inflection: (item as ConjugationDrill)
                              .correctOption
                              .inflection,
                          reading:
                              (item as ConjugationDrill).correctOption.reading,
                        )
                      : FuriganaText(
                          item.revealSentence,
                          visibility: furiganaVisibility,
                          fontSize: 20,
                        ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.explanationZh,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.6,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onNext,
                child: Text(isLastItem ? '完成結算' : '下一題'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
