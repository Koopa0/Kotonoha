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
import 'package:kotonoha/ui/drill/drill_answer_dock.dart';
import 'package:kotonoha/ui/drill/drill_feedback_dock.dart';
import 'package:kotonoha/ui/drill/drill_prompt_stage.dart';
import 'package:kotonoha/ui/drill/drill_top_bar.dart';
import 'package:kotonoha/ui/drill/drill_viewmodel.dart';
import 'package:kotonoha/ui/drill/session_summary_screen.dart';
import 'package:kotonoha/ui/widgets/focus_utils.dart';
import 'package:kotonoha/ui/widgets/furigana_text.dart';
import 'package:kotonoha/ui/widgets/motion_widgets.dart';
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
  final TextEditingController _typingController = TextEditingController();
  final FocusNode _keyboardFocusNode = FocusNode(debugLabel: 'drill-keyboard');
  int _lastSpokenIndex = -1;

  @override
  void initState() {
    super.initState();
    _vm = DrillViewModel(
      plan: widget.plan,
      progress: context.read<StudyProgressRepository>(),
      settings: context.read<SettingsRepository>(),
      speech: context.read<SpeechService>(),
      pitfallAliases: context.read<CurriculumRepository>().pitfallAliases,
    );
    _maybeAutoSpeakListen();
  }

  @override
  void dispose() {
    _keyboardFocusNode.dispose();
    _typingController.dispose();
    // DrillViewModel owns SpeechPlaybackScope and cancels only its own speech.
    _vm.dispose();
    super.dispose();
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
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      Navigator.of(context).pop();
      return KeyEventResult.handled;
    }
    if (isTextFieldFocused()) {
      return KeyEventResult.ignored;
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
    final nextItem = _vm.currentItem;
    if (!(nextItem is ConjugationDrill && _vm.typingMode)) {
      _keyboardFocusNode.requestFocus();
    }
    _maybeAutoSpeakListen();
  }

  String _shortcutHintFor(DrillItem item) {
    final supportsDigits = switch (item) {
      ParticleDrill() => true,
      ConjugationDrill() => !_vm.typingMode && _vm.conjugationChoicesShown,
      ListenDrill d => !d.isResponsePrompt || _vm.responseOptionsShown,
      ErrorDebugDrill d => _vm.selectedErrorSegmentIndex == d.errorIndex,
      BuildSentenceDrill() || DualSlotDrill() => false,
    };
    final parts = <String>[
      if (supportsDigits) '1–4 選擇',
      'Enter / Space 繼續',
      'R 朗讀',
      'Esc 返回',
    ];
    return parts.join('  ·  ');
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
    final curriculum = context.read<CurriculumRepository>();
    final isWide = MediaQuery.sizeOf(context).width >= 840;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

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
                        DrillTopBar(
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
                                        duration: reduceMotion
                                            ? Duration.zero
                                            : const Duration(milliseconds: 220),
                                        transitionBuilder: (child, anim) =>
                                            FadeTransition(
                                              opacity: anim,
                                              child: SlideTransition(
                                                position: anim
                                                    .drive(
                                                      CurveTween(
                                                        curve:
                                                            Curves.easeOutCubic,
                                                      ),
                                                    )
                                                    .drive(
                                                      Tween<Offset>(
                                                        begin: const Offset(
                                                          0.03,
                                                          0,
                                                        ),
                                                        end: Offset.zero,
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
                                          child: DrillPromptStage(
                                            vm: _vm,
                                            item: item,
                                            furiganaVisibility: furiVisibility,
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
                        EditorialColumn(
                          maxWidth: isWide ? 740 : 600,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight: maxDockHeight,
                            ),
                            child: AnimatedSwitcher(
                              duration: reduceMotion
                                  ? Duration.zero
                                  : const Duration(milliseconds: 200),
                              transitionBuilder: (child, anim) =>
                                  FadeTransition(
                                    opacity: anim,
                                    child: SlideTransition(
                                      position: anim
                                          .drive(
                                            CurveTween(
                                              curve: Curves.easeOutCubic,
                                            ),
                                          )
                                          .drive(
                                            Tween<Offset>(
                                              begin: const Offset(0, 0.05),
                                              end: Offset.zero,
                                            ),
                                          ),
                                      child: child,
                                    ),
                                  ),
                              child: _vm.revealed
                                  ? DrillFeedbackDock(
                                      key: ValueKey(
                                        'feedback-${item.id}-${_vm.currentIndex}',
                                      ),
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
                                      key: ValueKey(
                                        'answer-${item.id}-${_vm.currentIndex}',
                                      ),
                                      padding: const EdgeInsets.fromLTRB(
                                        20,
                                        8,
                                        20,
                                        20,
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          DrillAnswerDock(
                                            vm: _vm,
                                            item: item,
                                            furiganaVisibility: furiVisibility,
                                            typingController: _typingController,
                                            showKeycaps: isWide,
                                          ),
                                          if (isWide) ...[
                                            const SizedBox(height: 10),
                                            Text(
                                              _shortcutHintFor(item),
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: scheme.onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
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
}
