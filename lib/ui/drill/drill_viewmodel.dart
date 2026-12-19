// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/data/services/speech_playback_scope.dart';
import 'package:kotonoha/data/services/speech_service.dart';
import 'package:kotonoha/domain/conjugation/kana_normalizer.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/domain/models/drill_item.dart';
import 'package:kotonoha/domain/models/drill_session.dart';
import 'package:kotonoha/domain/use_cases/mastery_scheduler.dart';

/// Drives a complete practice session across all six [DrillItem] kinds.
///
/// Missed items are requeued once at the tail of the session (when enabled by
/// [DrillSessionPlan.allowRequeue]) so the learner closes with a clean recall,
/// while SRS records only the first-try outcome.
class DrillViewModel extends ChangeNotifier {
  DrillViewModel({
    required DrillSessionPlan plan,
    required StudyProgressRepository progress,
    required SettingsRepository settings,
    required SpeechService speech,
    this._pitfallAliases = const {},
    DateTime Function()? clock,
  }) : _plan = plan,
       _progressRepo = progress,
       _settings = settings,
       _speechScope = SpeechPlaybackScope(speech),
       _clock = clock ?? DateTime.now,
       _queue = List<DrillItem>.of(plan.items),
       _typingMode = settings.settings.preferTypingForConjugation,
       _furiganaOverride = settings.settings.furigana,
       _quietMode = settings.settings.quietMode,
       _itemStartedAt = (clock ?? DateTime.now)() {
    _prepareCurrentItem();
  }

  final DrillSessionPlan _plan;
  final StudyProgressRepository _progressRepo;
  final SettingsRepository _settings;
  final SpeechPlaybackScope _speechScope;
  final Map<String, String> _pitfallAliases;
  final DateTime Function() _clock;

  final List<DrillItem> _queue;
  final Set<String> _requeuedIds = {};
  final Map<String, DrillOutcome> _firstOutcomes = {};

  int _index = 0;
  DateTime _itemStartedAt;
  bool _revealed = false;
  bool _currentCorrect = false;
  bool _currentTurnIsRequeued = false;
  bool _matchedAlternativeOrder = false;
  bool _lastOutcomeCountedForMastery = true;
  bool _usedHint = false;
  bool _hadBuildReset = false;
  int? _selectedOptionIndex;
  int? _selectedErrorSegmentIndex;
  int? _selectedSlot1;
  int? _selectedSlot2;
  final List<int> _chosenTileIndices = [];
  String _submittedTyping = '';
  bool _typingMode;
  bool _conjugationChoicesShown = false;
  bool _responseOptionsShown = false;
  bool _transcriptRevealed = false;
  FuriganaPreference _furiganaOverride;
  bool _quietMode;
  bool _isSpeaking = false;
  bool _audioConfirmedPlayed = false;
  SpeechPlaybackResult? _lastPlaybackResult;
  bool _disposed = false;

  DrillSessionPlan get plan => _plan;
  int get currentIndex => _index;
  int get totalQueueLength => _queue.length;
  int get initialCount => _plan.items.length;
  bool get isFinished => _index >= _queue.length;
  DrillItem? get currentItem => isFinished ? null : _queue[_index];

  bool get revealed => _revealed;
  bool get currentCorrect => _currentCorrect;
  bool get isRequeuedTurn => _currentTurnIsRequeued;
  bool get matchedAlternativeOrder => _matchedAlternativeOrder;
  bool get lastOutcomeCountedForMastery => _lastOutcomeCountedForMastery;

  int? get selectedOptionIndex => _selectedOptionIndex;
  int? get selectedErrorSegmentIndex => _selectedErrorSegmentIndex;
  int? get selectedSlot1 => _selectedSlot1;
  int? get selectedSlot2 => _selectedSlot2;
  List<int> get chosenTileIndices => List<int>.unmodifiable(_chosenTileIndices);
  String get submittedTyping => _submittedTyping;
  bool get typingMode => _typingMode;
  bool get conjugationChoicesShown => _conjugationChoicesShown;
  bool get responseOptionsShown => _responseOptionsShown;
  bool get transcriptRevealed => _transcriptRevealed;
  FuriganaPreference get furiganaMode => _furiganaOverride;
  bool get quietMode => _quietMode;
  SpeechSpeed get speechSpeed => _settings.settings.speechSpeed;
  bool get isSpeaking => _isSpeaking;
  bool get audioConfirmedPlayed => _audioConfirmedPlayed;
  SpeechPlaybackResult? get lastPlaybackResult => _lastPlaybackResult;

  /// True when the active [ListenDrill] could not play audio or quiet mode is on.
  bool get listenAudioUnavailable =>
      currentItem is ListenDrill &&
      (_quietMode ||
          _lastPlaybackResult == SpeechPlaybackResult.unavailable ||
          _lastPlaybackResult == SpeechPlaybackResult.failed);

  bool get dualSlot1Correct {
    final item = currentItem;
    if (item is! DualSlotDrill || _selectedSlot1 == null) return false;
    return _selectedSlot1 == item.slot1CorrectIndex;
  }

  bool get dualSlot2Correct {
    final item = currentItem;
    if (item is! DualSlotDrill || _selectedSlot2 == null) return false;
    return _selectedSlot2 == item.slot2CorrectIndex;
  }

  double get progressFraction =>
      _queue.isEmpty ? 1.0 : (_index / _queue.length).clamp(0.0, 1.0);

  SessionSummary buildSummary() {
    final allFirst = _plan.items
        .map((item) => _firstOutcomes[item.id])
        .whereType<DrillOutcome>()
        .toList(growable: false);
    final scored = allFirst
        .where((outcome) => outcome.countsForMastery)
        .toList(growable: false);
    return SessionSummary(
      kind: _plan.kind,
      title: _plan.title,
      outcomes: scored,
      requeuedCount: _requeuedIds.length,
      unscoredCount: allFirst.length - scored.length,
    );
  }

  void _prepareCurrentItem() {
    _revealed = false;
    _currentCorrect = false;
    _matchedAlternativeOrder = false;
    _lastOutcomeCountedForMastery = true;
    final item = currentItem;
    _currentTurnIsRequeued =
        item != null && _firstOutcomes.containsKey(item.id);
    _usedHint = false;
    _hadBuildReset = false;
    _selectedOptionIndex = null;
    _selectedErrorSegmentIndex = null;
    _selectedSlot1 = null;
    _selectedSlot2 = null;
    _chosenTileIndices.clear();
    _submittedTyping = '';
    _audioConfirmedPlayed = false;
    _lastPlaybackResult = null;
    _transcriptRevealed = false;
    _itemStartedAt = _clock();
    // In conjugation sprints, let the learner think first before revealing choices.
    _conjugationChoicesShown =
        _plan.kind != SessionKind.conjugationSprint ||
        item is! ConjugationDrill;
    // For response-style listen drills, prompt the learner to speak aloud first.
    _responseOptionsShown =
        item is! ListenDrill || !item.isResponsePrompt || _quietMode;
  }

  void markFuriganaPeeked() {
    if (!_revealed) {
      _usedHint = true;
    }
  }

  void cycleFuriganaMode() {
    _furiganaOverride = switch (_furiganaOverride) {
      FuriganaPreference.hiddenInDrill => FuriganaPreference.always,
      FuriganaPreference.always => FuriganaPreference.off,
      FuriganaPreference.off => FuriganaPreference.hiddenInDrill,
    };
    _notify();
  }

  Future<void> toggleQuietMode() async {
    _quietMode = !_quietMode;
    if (_quietMode) {
      await _speechScope.stop();
      _isSpeaking = false;
      if (currentItem is ListenDrill) {
        _transcriptRevealed = true;
        _responseOptionsShown = true;
      }
    }
    await _settings.update(_settings.settings.copyWith(quietMode: _quietMode));
    _notify();
  }

  void toggleTypingMode() {
    _typingMode = !_typingMode;
    _notify();
  }

  void revealConjugationChoices() {
    if (_conjugationChoicesShown) return;
    _conjugationChoicesShown = true;
    _notify();
  }

  void revealResponseOptions() {
    if (_responseOptionsShown) return;
    _responseOptionsShown = true;
    _notify();
  }

  void revealListenTranscript() {
    if (_transcriptRevealed) return;
    _transcriptRevealed = true;
    _responseOptionsShown = true;
    _notify();
  }

  Future<void> toggleSpeechSpeed() async {
    final nextSpeed = speechSpeed == SpeechSpeed.normal
        ? SpeechSpeed.slow
        : SpeechSpeed.normal;
    await _settings.update(_settings.settings.copyWith(speechSpeed: nextSpeed));
    _notify();
  }

  Future<void> speakCurrent() async {
    final item = currentItem;
    if (item == null) return;
    if (_quietMode) {
      _lastPlaybackResult = SpeechPlaybackResult.unavailable;
      _notify();
      return;
    }
    await _speechScope.play(
      item.ttsText,
      rate: speechSpeed.ttsRate,
      isCancelled: () => _quietMode || _disposed,
      onStateChanged: (speaking, result) {
        _isSpeaking = speaking;
        if (result != null) {
          _lastPlaybackResult = result;
          if (result == SpeechPlaybackResult.played) {
            _audioConfirmedPlayed = true;
          }
        }
        _notify();
      },
    );
  }

  /// Answer a multiple-choice item (ParticleDrill, ConjugationDrill, ListenDrill, ErrorDebugDrill step 2).
  Future<void> selectOption(int index) async {
    final item = currentItem;
    if (item == null || _revealed) return;
    _selectedOptionIndex = index;
    final correct = switch (item) {
      final ParticleDrill d => index == d.correctIndex,
      final ConjugationDrill d => index == d.correctIndex,
      final ListenDrill d => index == d.correctIndex,
      final ErrorDebugDrill d =>
        _selectedErrorSegmentIndex == d.errorIndex &&
            index == d.correctCorrectionIndex,
      BuildSentenceDrill _ || DualSlotDrill _ => false,
    };
    await _finalizeCurrent(correct: correct, hesitated: false);
  }

  /// Select slot 1 in [DualSlotDrill].
  void selectDualSlot1(int index) {
    if (_revealed || currentItem is! DualSlotDrill) return;
    _selectedSlot1 = index;
    _notify();
  }

  /// Select slot 2 in [DualSlotDrill].
  void selectDualSlot2(int index) {
    if (_revealed || currentItem is! DualSlotDrill) return;
    _selectedSlot2 = index;
    _notify();
  }

  /// Submit both slots for [DualSlotDrill].
  Future<void> submitDualSlot() async {
    final item = currentItem;
    if (item is! DualSlotDrill || _revealed) return;
    if (_selectedSlot1 == null || _selectedSlot2 == null) return;
    final correct =
        _selectedSlot1 == item.slot1CorrectIndex &&
        _selectedSlot2 == item.slot2CorrectIndex;
    await _finalizeCurrent(correct: correct, hesitated: false);
  }

  /// Submit keyboard-typed answer for [ConjugationDrill].
  Future<void> submitConjugationTyping(String input) async {
    final item = currentItem;
    if (item is! ConjugationDrill || _revealed) return;
    final trimmed = input.trim();
    if (trimmed.isEmpty) return;
    _submittedTyping = trimmed;
    final correct = KanaNormalizer.matchesAny(trimmed, item.acceptedInputs);
    await _finalizeCurrent(correct: correct, hesitated: false);
  }

  /// Step 1 of [ErrorDebugDrill]: learner taps the segment they believe is wrong.
  Future<void> selectErrorSegment(int index) async {
    final item = currentItem;
    if (item is! ErrorDebugDrill || _revealed) return;
    _selectedErrorSegmentIndex = index;
    if (index != item.errorIndex) {
      // Tapped a valid segment instead of the real bug -> immediate feedback.
      await _finalizeCurrent(correct: false, hesitated: false);
      return;
    }
    _notify();
  }

  /// Add a tile in [BuildSentenceDrill].
  void tapBankTile(int tileIndex) {
    if (_revealed || _chosenTileIndices.contains(tileIndex)) return;
    _chosenTileIndices.add(tileIndex);
    _notify();
  }

  /// Remove a chosen tile at [position] in [BuildSentenceDrill].
  void tapChosenTile(int position) {
    if (_revealed || position < 0 || position >= _chosenTileIndices.length) {
      return;
    }
    _chosenTileIndices.removeAt(position);
    _hadBuildReset = true;
    _notify();
  }

  void clearChosenTiles() {
    if (_revealed || _chosenTileIndices.isEmpty) return;
    _chosenTileIndices.clear();
    _hadBuildReset = true;
    _notify();
  }

  /// Validate assembled sentence in [BuildSentenceDrill], accepting curated
  /// natural Japanese alternative orders in addition to the canonical order.
  Future<void> submitBuildSentence() async {
    final item = currentItem;
    if (item is! BuildSentenceDrill || _revealed) return;
    if (_chosenTileIndices.isEmpty) return;
    final chosenText = _chosenTileIndices
        .map((i) => item.tiles[i])
        .toList(growable: false);

    final matchesCanonical = _matchesTileOrder(chosenText, item.correctOrder);
    var matchesAlternative = false;
    if (!matchesCanonical) {
      for (final alt in item.acceptableOrders) {
        if (_matchesTileOrder(chosenText, alt)) {
          matchesAlternative = true;
          break;
        }
      }
    }
    _matchedAlternativeOrder = matchesAlternative;
    await _finalizeCurrent(
      correct: matchesCanonical || matchesAlternative,
      hesitated: _hadBuildReset,
    );
  }

  bool _matchesTileOrder(List<String> chosen, List<String> expected) {
    if (chosen.length == expected.length &&
        List<int>.generate(
          chosen.length,
          (i) => i,
        ).every((i) => chosen[i] == expected[i])) {
      return true;
    }
    return KanaNormalizer.normalize(chosen.join()) ==
        KanaNormalizer.normalize(expected.join());
  }

  Future<void> _finalizeCurrent({
    required bool correct,
    required bool hesitated,
  }) async {
    final item = currentItem;
    if (item == null || _revealed) return;

    final now = _clock();
    final elapsedMs = now.difference(_itemStartedAt).inMilliseconds;
    _revealed = true;
    _currentCorrect = correct;

    // P0-1: A listening drill whose audio never played (or ran in quiet mode /
    // text fallback) must never penalize or inflate SRS mastery.
    final countsForMastery =
        item is! ListenDrill ||
        (_audioConfirmedPlayed && !_quietMode && !_transcriptRevealed);
    _lastOutcomeCountedForMastery = countsForMastery;

    // P1-5: Distinguish genuine hesitation from real-life interruptions (>60s)
    // and give typing/sentence-building a fair reaction window.
    final hesitationThresholdMs =
        item is BuildSentenceDrill || (item is ConjugationDrill && _typingMode)
        ? 35000
        : 22000;
    final timedHesitation =
        elapsedMs <= 60000 && elapsedMs > hesitationThresholdMs;

    // Only the first attempt in this session updates SRS & stats.
    if (!_firstOutcomes.containsKey(item.id)) {
      final outcome = DrillOutcome(
        itemId: item.id,
        unitId: item.unitId,
        grammarPointId: item.grammarPointId,
        correct: correct,
        hesitated: hesitated || timedHesitation,
        usedHint: _usedHint,
        durationMs: elapsedMs,
        conjugationBucket: item.conjugationBucket,
        pitfallTag: item.pitfallTag,
        countsForMastery: countsForMastery,
        // P0-2: Free conjugation sprints never pollute active course units.
        trackUnitProgress: _plan.kind != SessionKind.conjugationSprint,
      );
      _firstOutcomes[item.id] = outcome;

      final nextProgress = MasteryScheduler.applyOutcome(
        progress: _progressRepo.progress,
        outcome: outcome,
        now: now,
        pitfallAliases: _pitfallAliases,
      );
      await _progressRepo.saveProgress(nextProgress);

      if (!correct &&
          countsForMastery &&
          _plan.allowRequeue &&
          _requeuedIds.add(item.id)) {
        _queue.add(item);
      }
    }

    _notify();
  }

  /// Advances to the next item. Returns true if the session is now complete.
  bool next() {
    if (!_revealed) return false;
    _index++;
    if (!isFinished) {
      _prepareCurrentItem();
    }
    _notify();
    return isFinished;
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_speechScope.dispose());
    super.dispose();
  }
}
