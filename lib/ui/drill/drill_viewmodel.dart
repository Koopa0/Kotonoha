// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:flutter/foundation.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/data/services/speech_service.dart';
import 'package:kotonoha/domain/conjugation/kana_normalizer.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/domain/models/drill_item.dart';
import 'package:kotonoha/domain/models/drill_session.dart';
import 'package:kotonoha/domain/use_cases/mastery_scheduler.dart';

/// Drives a complete practice session across all five [DrillItem] kinds.
///
/// Missed items are requeued once at the tail of the session so the learner
/// closes with a clean recall, while SRS records only the first-try outcome.
class DrillViewModel extends ChangeNotifier {
  DrillViewModel({
    required DrillSessionPlan plan,
    required StudyProgressRepository progress,
    required SettingsRepository settings,
    required SpeechService speech,
    DateTime Function()? clock,
  }) : _plan = plan,
       _progressRepo = progress,
       _settings = settings,
       _speechService = speech,
       _clock = clock ?? DateTime.now,
       _queue = List<DrillItem>.of(plan.items),
       _typingMode = settings.settings.preferTypingForConjugation,
       _furiganaOverride = settings.settings.furigana,
       _itemStartedAt = (clock ?? DateTime.now)() {
    _prepareCurrentItem();
  }

  final DrillSessionPlan _plan;
  final StudyProgressRepository _progressRepo;
  final SettingsRepository _settings;
  final SpeechService _speechService;
  final DateTime Function() _clock;

  final List<DrillItem> _queue;
  final Set<String> _requeuedIds = {};
  final Map<String, DrillOutcome> _firstOutcomes = {};

  int _index = 0;
  DateTime _itemStartedAt;
  bool _revealed = false;
  bool _currentCorrect = false;
  bool _currentTurnIsRequeued = false;
  bool _usedHint = false;
  bool _hadBuildReset = false;
  int? _selectedOptionIndex;
  int? _selectedErrorSegmentIndex;
  final List<int> _chosenTileIndices = [];
  String _submittedTyping = '';
  bool _typingMode;
  bool _conjugationChoicesShown = false;
  FuriganaPreference _furiganaOverride;
  bool _isSpeaking = false;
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

  int? get selectedOptionIndex => _selectedOptionIndex;
  int? get selectedErrorSegmentIndex => _selectedErrorSegmentIndex;
  List<int> get chosenTileIndices => List<int>.unmodifiable(_chosenTileIndices);
  String get submittedTyping => _submittedTyping;
  bool get typingMode => _typingMode;
  bool get conjugationChoicesShown => _conjugationChoicesShown;
  FuriganaPreference get furiganaMode => _furiganaOverride;
  SpeechSpeed get speechSpeed => _settings.settings.speechSpeed;
  bool get isSpeaking => _isSpeaking;

  double get progressFraction =>
      _queue.isEmpty ? 1.0 : (_index / _queue.length).clamp(0.0, 1.0);

  SessionSummary buildSummary() {
    final outcomes = _plan.items
        .map((item) => _firstOutcomes[item.id])
        .whereType<DrillOutcome>()
        .toList(growable: false);
    return SessionSummary(
      kind: _plan.kind,
      title: _plan.title,
      outcomes: outcomes,
      requeuedCount: _requeuedIds.length,
    );
  }

  void _prepareCurrentItem() {
    _revealed = false;
    _currentCorrect = false;
    final item = currentItem;
    _currentTurnIsRequeued =
        item != null && _firstOutcomes.containsKey(item.id);
    _usedHint = false;
    _hadBuildReset = false;
    _selectedOptionIndex = null;
    _selectedErrorSegmentIndex = null;
    _chosenTileIndices.clear();
    _submittedTyping = '';
    _itemStartedAt = _clock();
    // In conjugation sprints, let the learner think first before revealing choices.
    _conjugationChoicesShown =
        _plan.kind != SessionKind.conjugationSprint ||
        item is! ConjugationDrill;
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

  void toggleTypingMode() {
    _typingMode = !_typingMode;
    _notify();
  }

  void revealConjugationChoices() {
    if (_conjugationChoicesShown) return;
    _conjugationChoicesShown = true;
    _notify();
  }

  Future<void> toggleSpeechSpeed() async {
    final nextSpeed = speechSpeed == SpeechSpeed.normal
        ? SpeechSpeed.slow
        : SpeechSpeed.normal;
    await _settings.update(_settings.settings.copyWith(speechSpeed: nextSpeed));
    await _speechService.setRate(nextSpeed.ttsRate);
    _notify();
  }

  Future<void> speakCurrent() async {
    final item = currentItem;
    if (item == null) return;
    _isSpeaking = true;
    _notify();
    await _speechService.setRate(speechSpeed.ttsRate);
    await _speechService.play(item.ttsText);
    if (_disposed) return;
    _isSpeaking = false;
    _notify();
  }

  /// Answer a multiple-choice item (ParticleDrill, ConjugationDrill, ListenDrill).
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
      BuildSentenceDrill _ => false,
    };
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

  /// Validate assembled sentence in [BuildSentenceDrill].
  Future<void> submitBuildSentence() async {
    final item = currentItem;
    if (item is! BuildSentenceDrill || _revealed) return;
    if (_chosenTileIndices.isEmpty) return;
    final chosenText = _chosenTileIndices
        .map((i) => item.tiles[i])
        .toList(growable: false);
    final exactMatch =
        chosenText.length == item.correctOrder.length &&
        List<int>.generate(
          chosenText.length,
          (i) => i,
        ).every((i) => chosenText[i] == item.correctOrder[i]);
    final joinedMatch =
        KanaNormalizer.normalize(chosenText.join()) ==
        KanaNormalizer.normalize(item.correctOrder.join());
    await _finalizeCurrent(
      correct: exactMatch || joinedMatch,
      hesitated: _hadBuildReset,
    );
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

    // Only the first attempt in this session updates SRS & stats.
    if (!_firstOutcomes.containsKey(item.id)) {
      final outcome = DrillOutcome(
        itemId: item.id,
        unitId: item.unitId,
        grammarPointId: item.grammarPointId,
        correct: correct,
        hesitated: hesitated || elapsedMs > 18000,
        usedHint: _usedHint,
        durationMs: elapsedMs,
        conjugationBucket: item.conjugationBucket,
      );
      _firstOutcomes[item.id] = outcome;

      final nextProgress = MasteryScheduler.applyOutcome(
        progress: _progressRepo.progress,
        outcome: outcome,
        now: now,
      );
      await _progressRepo.saveProgress(nextProgress);

      if (!correct && _requeuedIds.add(item.id)) {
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
    super.dispose();
  }
}
