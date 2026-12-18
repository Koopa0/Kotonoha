// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/data/services/speech_service.dart';

/// Tracks one widget or ViewModel's active TTS playback lifecycle so leaving a
/// route never cancels a newer page's utterance and overlapping plays never
/// clobber each other's UI state.
class SpeechPlaybackScope(final SpeechService _speech) {
  int _requestId = 0;
  int? _ownedGeneration;
  bool _disposed = false;
  void Function(bool isSpeaking, SpeechPlaybackResult? result)? _activeCallback;

  /// Plays [text] at [rate], notifying [onStateChanged] only if this call is
  /// still the latest non-disposed request. Returns `null` when superseded,
  /// cancelled, or disposed before playback settled.
  Future<SpeechPlaybackResult?> play(
    String text, {
    required double rate,
    bool Function()? isCancelled,
    void Function(bool isSpeaking, SpeechPlaybackResult? result)?
    onStateChanged,
  }) async {
    if (_disposed) return null;
    final requestId = ++_requestId;
    _activeCallback = onStateChanged;
    onStateChanged?.call(true, null);

    await _speech.setRate(rate);
    if (_disposed || requestId != _requestId) {
      return null;
    }
    if (isCancelled?.call() ?? false) {
      _activeCallback = null;
      onStateChanged?.call(false, null);
      return null;
    }

    final before = _speech.generation;
    final future = _speech.play(text);
    final after = _speech.generation;
    if (after != before) {
      _ownedGeneration = after;
    }

    final result = await future;
    if (_disposed || requestId != _requestId) {
      return null;
    }
    _activeCallback = null;
    onStateChanged?.call(false, result);
    return result;
  }

  /// Stops only the utterance started by this scope (if still active).
  Future<void> stop() async {
    _requestId++;
    final callback = _activeCallback;
    _activeCallback = null;
    final generation = _ownedGeneration;
    _ownedGeneration = null;
    if (!_disposed) {
      callback?.call(false, null);
    }
    if (generation == null) return;
    await _speech.stop(generation: generation);
  }

  /// Marks this scope disposed and cancels only its own active utterance.
  Future<void> dispose() {
    _disposed = true;
    return stop();
  }
}
