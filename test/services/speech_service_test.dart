// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kotonoha/data/services/speech_playback_scope.dart';
import 'package:kotonoha/data/services/speech_service.dart';

import '../helpers/fake_tts_client.dart';

void main() {
  test(
    'SilentSpeechService.play is unavailable — not audio evidence',
    () async {
      const silent = SilentSpeechService();
      expect(await silent.play('えき'), SpeechPlaybackResult.unavailable);
      await silent.speak('えき');
      await silent.stop();
    },
  );

  test(
    'unready production service reports unavailable and never speaks',
    () async {
      final client = FakeTtsClient();
      final speech = FlutterTtsSpeechService(client: client, ready: false);
      expect(await speech.play('えきはどこ'), SpeechPlaybackResult.unavailable);
      expect(client.spoken, isEmpty);
    },
  );

  test('empty text is failed, not played', () async {
    final client = FakeTtsClient();
    final speech = FlutterTtsSpeechService(client: client, ready: true);
    expect(await speech.play(''), SpeechPlaybackResult.failed);
    expect(client.spoken, isEmpty);
  });

  test('platform 1 / true is played', () async {
    final ones = FakeTtsClient();
    expect(
      await FlutterTtsSpeechService(client: ones, ready: true).play('えき'),
      SpeechPlaybackResult.played,
    );
    expect(ones.spoken, ['えき']);

    final truthy = FakeTtsClient(speakResult: true);
    expect(
      await FlutterTtsSpeechService(client: truthy, ready: true).play('ここ'),
      SpeechPlaybackResult.played,
    );
  });

  test('platform 0 / false is failed — production failure injection', () async {
    final zero = FakeTtsClient(speakResult: 0);
    expect(
      await FlutterTtsSpeechService(client: zero, ready: true).play('えき'),
      SpeechPlaybackResult.failed,
    );
    expect(zero.spoken, ['えき']);

    final falsy = FakeTtsClient(speakResult: false);
    expect(
      await FlutterTtsSpeechService(client: falsy, ready: true).play('えき'),
      SpeechPlaybackResult.failed,
    );
  });

  test('engine throw is failed', () async {
    final client = FakeTtsClient(speakError: Exception('no voice'));
    expect(
      await FlutterTtsSpeechService(client: client, ready: true).play('えき'),
      SpeechPlaybackResult.failed,
    );
  });

  test('stop interrupts an in-flight production play', () async {
    final held = Completer<Object?>();
    final client = FakeTtsClient(holdSpeak: held);
    final speech = FlutterTtsSpeechService(client: client, ready: true);

    final pending = speech.play('もういちどいってください');
    await Future<void>.delayed(Duration.zero);
    expect(client.spoken, ['もういちどいってください']);

    await speech.stop();
    expect(await pending, SpeechPlaybackResult.interrupted);
    expect(client.stopCount, greaterThanOrEqualTo(1));
    expect(held.isCompleted, isFalse, reason: 'stop must not settle speak');

    held.complete(1);
    await Future<void>.delayed(Duration.zero);
    expect(await pending, SpeechPlaybackResult.interrupted);
  });

  test('late speak completion cannot rewrite a newer play', () async {
    final firstHold = Completer<Object?>();
    final client = FakeTtsClient(holdSpeak: firstHold);
    final speech = FlutterTtsSpeechService(client: client, ready: true);

    final first = speech.play('えき');
    await Future<void>.delayed(Duration.zero);
    await speech.stop();
    expect(await first, SpeechPlaybackResult.interrupted);

    final secondHold = Completer<Object?>();
    client.holdSpeak = secondHold;
    final second = speech.play('きっぷ');
    await Future<void>.delayed(Duration.zero);
    firstHold.complete(1);
    await Future<void>.delayed(Duration.zero);
    expect(secondHold.isCompleted, isFalse);
    secondHold.complete(1);
    expect(await second, SpeechPlaybackResult.played);
  });

  test('a newer play interrupts the previous one', () async {
    final held = Completer<Object?>();
    final client = FakeTtsClient(holdSpeak: held);
    final speech = FlutterTtsSpeechService(client: client, ready: true);

    final first = speech.play('えき');
    await Future<void>.delayed(Duration.zero);
    client.holdSpeak = null;
    client.speakResult = 1;
    final second = speech.play('きっぷ');
    expect(await first, SpeechPlaybackResult.interrupted);
    expect(await second, SpeechPlaybackResult.played);
    expect(client.spoken, ['えき', 'きっぷ']);
  });

  test('speak still completes when play fails', () async {
    final client = FakeTtsClient(speakResult: 0);
    final speech = FlutterTtsSpeechService(client: client, ready: true);
    await speech.speak('えき');
    expect(client.spoken, ['えき']);
  });

  test('stale generation stop does not cancel a newer play', () async {
    final firstHold = Completer<Object?>();
    final client = FakeTtsClient(holdSpeak: firstHold);
    final speech = FlutterTtsSpeechService(client: client, ready: true);

    final first = speech.play('はる');
    await Future<void>.delayed(Duration.zero);
    final stale = speech.generation;
    expect(stale, isNonZero);

    final secondHold = Completer<Object?>();
    client.holdSpeak = secondHold;
    final second = speech.play('そらがあおい');
    await Future<void>.delayed(Duration.zero);
    final stopsBeforeStale = client.stopCount;

    await speech.stop(generation: stale);
    expect(client.stopCount, stopsBeforeStale);
    expect(secondHold.isCompleted, isFalse);
    expect(firstHold.isCompleted, isFalse);

    firstHold.complete(1);
    await Future<void>.delayed(Duration.zero);
    expect(await first, SpeechPlaybackResult.interrupted);

    secondHold.complete(1);
    expect(await second, SpeechPlaybackResult.played);
    expect(client.spoken, ['はる', 'そらがあおい']);
  });

  test('scaleRateForPlatform and containsJapaneseVoice handle Web safely', () {
    expect(
      FlutterTtsSpeechService.scaleRateForPlatform(0.48, isWeb: false),
      0.48,
    );
    expect(
      FlutterTtsSpeechService.scaleRateForPlatform(0.48, isWeb: true),
      1.0,
    );
    expect(
      FlutterTtsSpeechService.scaleRateForPlatform(0.34, isWeb: true),
      0.71,
    );
    expect(
      FlutterTtsSpeechService.containsJapaneseVoice([
        {'name': 'Samantha', 'locale': 'en-US'},
      ]),
      isFalse,
    );
    expect(
      FlutterTtsSpeechService.containsJapaneseVoice([
        {'name': 'Kyoko', 'locale': 'ja-JP'},
      ]),
      isTrue,
    );
  });

  test(
    'SpeechPlaybackScope ignores unstarted plays and stale completions',
    () async {
      final firstHold = Completer<Object?>();
      final client = FakeTtsClient(holdSpeak: firstHold);
      final speech = FlutterTtsSpeechService(client: client, ready: true);
      final scopeA = SpeechPlaybackScope(speech);
      final scopeB = SpeechPlaybackScope(speech);

      final statesA = <(bool, SpeechPlaybackResult?)>[];
      final playA = scopeA.play(
        'こんにちは',
        rate: 0.48,
        onStateChanged: (speaking, res) => statesA.add((speaking, res)),
      );
      await Future<void>.delayed(Duration.zero);

      // Empty play inside scopeB does not advance generation, so disposing
      // scopeB must NOT cancel scopeA's active utterance.
      final stopsBeforeB = client.stopCount;
      final emptyB = await scopeB.play('', rate: 0.48);
      expect(emptyB, SpeechPlaybackResult.failed);
      await scopeB.dispose();
      expect(client.stopCount, stopsBeforeB);
      expect(firstHold.isCompleted, isFalse);

      // Overlapping play in scopeA must suppress the earlier play's interrupted callback.
      final secondHold = Completer<Object?>();
      client.holdSpeak = secondHold;
      final playA2 = scopeA.play(
        'ありがとう',
        rate: 0.48,
        onStateChanged: (speaking, res) => statesA.add((speaking, res)),
      );
      await Future<void>.delayed(Duration.zero);
      firstHold.complete(1);
      expect(await playA, isNull);
      secondHold.complete(1);
      expect(await playA2, SpeechPlaybackResult.played);
      expect(statesA.last, (false, SpeechPlaybackResult.played));

      await scopeA.dispose();
    },
  );

  test(
    'SpeechPlaybackScope resets isSpeaking when cancelled during setRate',
    () async {
      final client = FakeTtsClient();
      final speech = FlutterTtsSpeechService(client: client, ready: true);
      final scope = SpeechPlaybackScope(speech);

      final states = <(bool, SpeechPlaybackResult?)>[];
      var cancelled = false;
      final res = await scope.play(
        'はじめまして',
        rate: 0.48,
        isCancelled: () => cancelled,
        onStateChanged: (speaking, r) {
          states.add((speaking, r));
          // Simulate quiet-mode toggle firing synchronously right before setRate finishes.
          cancelled = true;
        },
      );
      expect(res, isNull);
      expect(states, [(true, null), (false, null)]);
      expect(client.spoken, isEmpty);

      // Explicit stop() while active also resets isSpeaking back to false.
      final held = Completer<Object?>();
      client.holdSpeak = held;
      states.clear();
      final inFlight = scope.play(
        'さようなら',
        rate: 0.48,
        onStateChanged: (speaking, r) => states.add((speaking, r)),
      );
      await Future<void>.delayed(Duration.zero);
      await scope.stop();
      expect(await inFlight, isNull);
      expect(states.last, (false, null));
      held.complete(1);

      await scope.dispose();
    },
  );
}
