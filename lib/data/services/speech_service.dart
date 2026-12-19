// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter_tts/flutter_tts.dart';

/// Outcome of one playback attempt. A completed [SpeechService.speak] future
/// is not evidence — only [played] means Japanese audio finished.
enum SpeechPlaybackResult {
  /// The utterance ran to completion.
  played,

  /// Engine, language, or voice pack is not ready. Nothing was spoken.
  unavailable,

  /// The engine rejected or threw. Nothing trustworthy was spoken.
  failed,

  /// Stopped by a newer play, [SpeechService.stop], or leaving the route.
  interrupted,
}

/// Speaks Japanese text aloud. Abstract so tests (and unsupported platforms)
/// can swap in a no-op implementation.
///
/// [speak] stays fire-and-forget for existing screens. Listen-first evidence
/// must go through [play] and treat anything other than
/// [SpeechPlaybackResult.played] as "not heard".
abstract class SpeechService {
  Future<void> speak(String text);

  /// Result-aware playback. Callers must not treat a completed future as
  /// success — inspect the returned [SpeechPlaybackResult].
  Future<SpeechPlaybackResult> play(String text);

  /// Generation of the most recently started [play]. Used to scope [stop]
  /// so a leaving route cannot cancel a newer page's utterance.
  int get generation;

  /// Stops any in-flight utterance. In-flight [play] calls resolve
  /// [SpeechPlaybackResult.interrupted] without waiting for the engine's
  /// speak future (iOS/macOS may never settle that future after cancel).
  ///
  /// If [generation] is provided, only that play is cancelled. A stale
  /// cleanup from an old route is ignored once a newer play has started.
  Future<void> stop({int? generation});

  /// Updates the TTS playback speed (0.34 slow .. 0.50 normal).
  Future<void> setRate(double rate);
}

/// Platform TTS operations the production service interprets. Tests inject
/// failures here — that is still the production [FlutterTtsSpeechService]
/// path, not [SilentSpeechService].
abstract class TtsClient {
  Future<Object?> speak(String text);
  Future<void> stop();
  Future<void> setSpeechRate(double rate) async {}

  /// Returns `false` if the target language voice is provably absent at
  /// playback time (used on Web where `speechSynthesis` voices load lazily).
  Future<bool> ensureLanguageReady() async => true;
}

/// Default implementation backed by the platform's TTS engine (Google TTS on
/// Android, AVSpeechSynthesizer on iOS/macOS, SpeechSynthesis on web), set to Japanese.
class FlutterTtsSpeechService implements SpeechService {
  FlutterTtsSpeechService({required this.client, required this.ready});

  /// Maps Kotonoha's native `0.48` normal / `0.34` slow scale onto Web Speech
  /// (`SpeechSynthesisUtterance.rate`, where `1.0` is normal pace).
  static double scaleRateForPlatform(double rate, {required bool isWeb}) {
    if (!isWeb) return rate;
    final scaled = (rate / 0.48).clamp(0.5, 1.6);
    return (scaled * 100).round() / 100;
  }

  /// Checks whether a `flutter_tts.getVoices` payload contains any `ja*` voice.
  static bool containsJapaneseVoice(Object? voices) {
    if (voices is! List) return false;
    for (final entry in voices) {
      if (entry is Map) {
        final locale = entry['locale'] ?? entry['lang'];
        if (locale is String && locale.toLowerCase().startsWith('ja')) {
          return true;
        }
      }
    }
    return false;
  }

  final TtsClient client;
  final bool ready;
  int _token = 0;
  Completer<SpeechPlaybackResult>? _pending;

  static Future<FlutterTtsSpeechService> create() async {
    final tts = FlutterTts();
    var ready = false;
    try {
      // On iOS, opt into playback audio category so the hardware mute switch
      // does not silence listening drills.
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        try {
          await tts.setSharedInstance(true);
          await tts.setIosAudioCategory(IosTextToSpeechAudioCategory.playback, [
            IosTextToSpeechAudioCategoryOptions.mixWithOthers,
          ], IosTextToSpeechAudioMode.spokenAudio);
        } catch (_) {
          // Ignore on simulators or engines that disallow audio-session overrides.
        }
      }
      // On Android, prefer Google's engine — it has the best ja-JP voice.
      try {
        final engines = (await tts.getEngines) as List?;
        if (engines != null && engines.contains('com.google.android.tts')) {
          await tts.setEngine('com.google.android.tts');
        }
      } catch (_) {
        // getEngines/setEngine unsupported on this platform — ignore.
      }
      final language = await tts.setLanguage('ja-JP');
      await tts.setSpeechRate(scaleRateForPlatform(0.48, isWeb: kIsWeb));
      await tts.setPitch(1.0);
      // On Web, flutter_tts_web leaves its completion completer unresolved on
      // onError/cancel; keep awaitSpeakCompletion off so play() never hangs.
      if (!kIsWeb) {
        try {
          await tts.awaitSpeakCompletion(true);
        } catch (_) {
          // Some engines do not support completion awaiting.
        }
        ready = _acceptedLanguage(language);
      } else {
        // On Web, flutter_tts_web unconditionally returns 1 from setLanguage
        // even with zero Japanese voices installed. Inspect real voices; if the
        // browser hasn't loaded any voices yet, stay optimistically ready and
        // re-verify in FlutterTtsClient.ensureLanguageReady() before speaking.
        try {
          final voices = await tts.getVoices;
          if (voices is List && voices.isNotEmpty) {
            ready = containsJapaneseVoice(voices);
          } else {
            ready = true;
          }
        } catch (_) {
          ready = false;
        }
      }
    } catch (_) {
      ready = false;
    }
    return FlutterTtsSpeechService(client: FlutterTtsClient(tts), ready: ready);
  }

  @override
  Future<void> speak(String text) async {
    await play(text);
  }

  @override
  Future<SpeechPlaybackResult> play(String text) async {
    if (text.isEmpty) return SpeechPlaybackResult.failed;
    if (!ready) return SpeechPlaybackResult.unavailable;

    _settlePending(SpeechPlaybackResult.interrupted);
    final token = ++_token;
    final pending = Completer<SpeechPlaybackResult>();
    _pending = pending;

    try {
      await client.stop();
    } catch (_) {}
    if (token != _token) {
      _settle(pending, SpeechPlaybackResult.interrupted);
      return pending.future;
    }

    final languageOk = await client.ensureLanguageReady();
    if (token != _token) {
      _settle(pending, SpeechPlaybackResult.interrupted);
      return pending.future;
    }
    if (!languageOk) {
      _settle(pending, SpeechPlaybackResult.unavailable);
      return pending.future;
    }

    unawaited(_driveSpeak(token, text, pending));
    return pending.future;
  }

  Future<void> _driveSpeak(
    int token,
    String text,
    Completer<SpeechPlaybackResult> pending,
  ) async {
    try {
      final result = await client.speak(text);
      if (token != _token) {
        _settle(pending, SpeechPlaybackResult.interrupted);
        return;
      }
      _settle(
        pending,
        _acceptedSpeak(result)
            ? SpeechPlaybackResult.played
            : SpeechPlaybackResult.failed,
      );
    } catch (_) {
      if (token != _token) {
        _settle(pending, SpeechPlaybackResult.interrupted);
        return;
      }
      _settle(pending, SpeechPlaybackResult.failed);
    }
  }

  @override
  int get generation => _token;

  @override
  Future<void> stop({int? generation}) async {
    if (generation != null && generation != _token) return;
    _token++;
    _settlePending(SpeechPlaybackResult.interrupted);
    try {
      await client.stop();
    } catch (_) {}
  }

  @override
  Future<void> setRate(double rate) async {
    if (!ready) return;
    try {
      await client.setSpeechRate(rate);
    } catch (_) {}
  }

  void _settlePending(SpeechPlaybackResult result) {
    final pending = _pending;
    _pending = null;
    if (pending != null && !pending.isCompleted) {
      pending.complete(result);
    }
  }

  void _settle(
    Completer<SpeechPlaybackResult> pending,
    SpeechPlaybackResult result,
  ) {
    if (!pending.isCompleted) {
      pending.complete(result);
    }
    if (identical(_pending, pending)) {
      _pending = null;
    }
  }

  static bool _acceptedSpeak(Object? result) {
    if (result == null) return true;
    if (result == 1 || result == true) return true;
    return false;
  }

  static bool _acceptedLanguage(Object? result) {
    if (result == null) return true;
    if (result == 1 || result == true) return true;
    if (result == 0 || result == false) return false;
    if (result is String && result.toLowerCase().startsWith('ja')) {
      return true;
    }
    return false;
  }
}

/// flutter_tts adapter. UI must not import flutter_tts directly.
class FlutterTtsClient implements TtsClient {
  FlutterTtsClient(this._tts, {this._isWeb = kIsWeb}) {
    if (_isWeb) {
      // On Web, awaitSpeakCompletion(true) can hang forever on utterance
      // errors; instead, resolve each utterance explicitly from Web Speech
      // completion, error, and cancel callbacks.
      _tts.setCompletionHandler(() => _finishWebPlayback(1));
      _tts.setErrorHandler((_) => _finishWebPlayback(0));
      _tts.setCancelHandler(() => _finishWebPlayback(0));
    }
  }

  final FlutterTts _tts;
  final bool _isWeb;
  Completer<Object?>? _webPlayback;
  int _webSpeakId = 0;

  void _finishWebPlayback(Object? outcome, {int? speakId}) {
    if (speakId != null && speakId != _webSpeakId) return;
    final pending = _webPlayback;
    _webPlayback = null;
    if (pending != null && !pending.isCompleted) {
      pending.complete(outcome);
    }
  }

  @override
  Future<bool> ensureLanguageReady() async {
    if (!_isWeb) return true;
    try {
      final voices = await _tts.getVoices;
      return FlutterTtsSpeechService.containsJapaneseVoice(voices);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Object?> speak(String text) async {
    if (!_isWeb) {
      return _tts.speak(text);
    }
    _finishWebPlayback(0);
    final speakId = ++_webSpeakId;
    // Browser speechSynthesis voices often load asynchronously after page
    // init; re-bind ja-JP right before speaking so a Japanese voice is used.
    try {
      await _tts.setLanguage('ja-JP');
    } catch (_) {}
    if (speakId != _webSpeakId) return 0;

    final playback = Completer<Object?>();
    _webPlayback = playback;
    try {
      final immediate = await _tts.speak(text);
      if (speakId != _webSpeakId) {
        _finishWebPlayback(0, speakId: speakId);
        return 0;
      }
      if (immediate == 0 || immediate == false) {
        _finishWebPlayback(0, speakId: speakId);
        return 0;
      }
      return await playback.future.timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          if (identical(_webPlayback, playback)) {
            _webPlayback = null;
          }
          return 0;
        },
      );
    } catch (_) {
      _finishWebPlayback(0, speakId: speakId);
      return 0;
    }
  }

  @override
  Future<void> stop() async {
    if (_isWeb) {
      _webSpeakId++;
      _finishWebPlayback(0);
    }
    await _tts.stop();
  }

  @override
  Future<void> setSpeechRate(double rate) => _tts.setSpeechRate(
    FlutterTtsSpeechService.scaleRateForPlatform(rate, isWeb: _isWeb),
  );
}

/// A no-op speech service for tests and environments without TTS.
///
/// [speak] still completes so existing screens keep working. [play] reports
/// [SpeechPlaybackResult.unavailable] — widget greens here are not audio
/// evidence.
class SilentSpeechService implements SpeechService {
  const SilentSpeechService();

  @override
  Future<void> speak(String text) async {}

  @override
  Future<SpeechPlaybackResult> play(String text) async =>
      SpeechPlaybackResult.unavailable;

  @override
  int get generation => 0;

  @override
  Future<void> stop({int? generation}) async {}

  @override
  Future<void> setRate(double rate) async {}
}
