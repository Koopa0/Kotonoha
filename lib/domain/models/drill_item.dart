// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/domain/models/conjugation.dart';

/// Parsed furigana segment: plain text ([reading] == null) or kanji with ruby.
class FuriganaSpan {
  const FuriganaSpan({required this.surface, this.reading});

  final String surface;
  final String? reading;

  bool get hasReading => reading != null && reading!.isNotEmpty;
}

/// The six active-output drill types.
enum DrillKind {
  particle,
  conjugation,
  buildSentence,
  errorDebug,
  listen,
  dualSlot;

  String get labelZh => switch (this) {
    DrillKind.particle => '助詞辨析',
    DrillKind.conjugation => '即時活用',
    DrillKind.buildSentence => '語序組句',
    DrillKind.errorDebug => '誤用除錯',
    DrillKind.listen => '聽句辨意',
    DrillKind.dualSlot => '語境雙洞',
  };
}

/// Option displayed for a conjugation drill with stem/inflection highlighting.
class ConjugationOption {
  const ConjugationOption({
    required this.written,
    required this.reading,
    required this.stem,
    required this.inflection,
  });

  factory ConjugationOption.fromJson(Map<String, Object?> json) {
    return ConjugationOption(
      written: json['written']! as String,
      reading: json['reading']! as String,
      stem: json['stem'] as String? ?? '',
      inflection: json['inflection'] as String? ?? (json['written']! as String),
    );
  }

  final String written;
  final String reading;
  final String stem;
  final String inflection;
}

/// Sealed union of all drill items supported by the unified drill stage.
sealed class DrillItem {
  const DrillItem({
    required this.id,
    required this.unitId,
    required this.grammarPointId,
    required this.promptZh,
    required this.explanationZh,
    required this.ttsText,
    this.pitfallTag,
  });

  factory DrillItem.fromJson(
    Map<String, Object?> json, {
    required String unitId,
  }) {
    final kind = json['kind']! as String;
    return switch (kind) {
      'particle' => ParticleDrill.fromJson(json, unitId: unitId),
      'conjugation' => ConjugationDrill.fromJson(json, unitId: unitId),
      'build_sentence' => BuildSentenceDrill.fromJson(json, unitId: unitId),
      'error_debug' => ErrorDebugDrill.fromJson(json, unitId: unitId),
      'listen' => ListenDrill.fromJson(json, unitId: unitId),
      'dual_slot' => DualSlotDrill.fromJson(json, unitId: unitId),
      _ => throw FormatException('Unknown drill kind: $kind'),
    };
  }

  final String id;
  final String unitId;
  final String grammarPointId;
  final String promptZh;
  final String explanationZh;
  final String ttsText;
  final String? pitfallTag;

  DrillKind get kind;

  /// Canonical full Japanese sentence (may include `漢字[かな]` markup).
  String get revealSentence;

  /// Optional bucket key for conjugation matrix diagnostics.
  String? get conjugationBucket => null;
}

/// Fill in the exact particle or grammar slot in a sentence.
final class ParticleDrill extends DrillItem {
  const ParticleDrill({
    required super.id,
    required super.unitId,
    required super.grammarPointId,
    required super.promptZh,
    required super.explanationZh,
    required super.ttsText,
    required this.sentenceTemplate,
    required this.options,
    required this.correctIndex,
    required this.fullSentence,
    super.pitfallTag,
  });

  factory ParticleDrill.fromJson(
    Map<String, Object?> json, {
    required String unitId,
  }) {
    final options = (json['options']! as List<Object?>).cast<String>();
    return ParticleDrill(
      id: json['id']! as String,
      unitId: unitId,
      grammarPointId: json['grammarPointId']! as String,
      promptZh: json['promptZh']! as String,
      explanationZh: json['explanationZh']! as String,
      ttsText: json['ttsText']! as String,
      pitfallTag: json['pitfallTag'] as String?,
      sentenceTemplate: json['sentenceTemplate']! as String,
      options: List<String>.unmodifiable(options),
      correctIndex: json['correctIndex']! as int,
      fullSentence: json['fullSentence']! as String,
    );
  }

  /// Sentence containing `___` where the chosen particle belongs.
  final String sentenceTemplate;
  final List<String> options;
  final int correctIndex;
  final String fullSentence;

  @override
  DrillKind get kind => DrillKind.particle;

  @override
  String get revealSentence => fullSentence;
}

/// Transform a verb or adjective into a target conjugation form.
final class ConjugationDrill extends DrillItem {
  const ConjugationDrill({
    required super.id,
    required super.unitId,
    required super.grammarPointId,
    required super.promptZh,
    required super.explanationZh,
    required super.ttsText,
    required this.baseWritten,
    required this.baseReading,
    required this.meaningZh,
    required this.wordClass,
    required this.targetForm,
    required this.options,
    required this.correctIndex,
    required this.acceptedInputs,
    super.pitfallTag,
  });

  factory ConjugationDrill.fromJson(
    Map<String, Object?> json, {
    required String unitId,
  }) {
    final rawOptions = (json['options']! as List<Object?>)
        .cast<Map<String, Object?>>();
    final rawAccepted = (json['acceptedInputs']! as List<Object?>)
        .cast<String>();
    return ConjugationDrill(
      id: json['id']! as String,
      unitId: unitId,
      grammarPointId: json['grammarPointId']! as String,
      promptZh: json['promptZh']! as String,
      explanationZh: json['explanationZh']! as String,
      ttsText: json['ttsText']! as String,
      pitfallTag: json['pitfallTag'] as String?,
      baseWritten: json['baseWritten']! as String,
      baseReading: json['baseReading']! as String,
      meaningZh: json['meaningZh']! as String,
      wordClass: WordClass.fromWire(json['wordClass']! as String),
      targetForm: ConjugationForm.fromWire(json['targetForm']! as String),
      options: List<ConjugationOption>.unmodifiable(
        rawOptions.map(ConjugationOption.fromJson),
      ),
      correctIndex: json['correctIndex']! as int,
      acceptedInputs: List<String>.unmodifiable(rawAccepted),
    );
  }

  final String baseWritten;
  final String baseReading;
  final String meaningZh;
  final WordClass wordClass;
  final ConjugationForm targetForm;
  final List<ConjugationOption> options;
  final int correctIndex;
  final List<String> acceptedInputs;

  ConjugationOption get correctOption => options[correctIndex];

  @override
  DrillKind get kind => DrillKind.conjugation;

  @override
  String get revealSentence =>
      '${correctOption.written}（${correctOption.reading}）';

  @override
  String get conjugationBucket => '${wordClass.name}:${targetForm.name}';
}

/// Assemble Japanese word/clause tiles in SOV order from a Traditional Chinese prompt.
final class BuildSentenceDrill extends DrillItem {
  const BuildSentenceDrill({
    required super.id,
    required super.unitId,
    required super.grammarPointId,
    required super.promptZh,
    required super.explanationZh,
    required super.ttsText,
    required this.tiles,
    required this.correctOrder,
    required this.fullSentence,
    this.acceptableOrders = const [],
    super.pitfallTag,
  });

  factory BuildSentenceDrill.fromJson(
    Map<String, Object?> json, {
    required String unitId,
  }) {
    final tiles = (json['tiles']! as List<Object?>).cast<String>();
    final correctOrder = (json['correctOrder']! as List<Object?>)
        .cast<String>();
    final rawAlts = json['acceptableOrders'] as List<Object?>? ?? const [];
    final acceptableOrders = rawAlts
        .map(
          (e) =>
              List<String>.unmodifiable((e! as List<Object?>).cast<String>()),
        )
        .toList(growable: false);
    return BuildSentenceDrill(
      id: json['id']! as String,
      unitId: unitId,
      grammarPointId: json['grammarPointId']! as String,
      promptZh: json['promptZh']! as String,
      explanationZh: json['explanationZh']! as String,
      ttsText: json['ttsText']! as String,
      pitfallTag: json['pitfallTag'] as String?,
      tiles: List<String>.unmodifiable(tiles),
      correctOrder: List<String>.unmodifiable(correctOrder),
      acceptableOrders: List<List<String>>.unmodifiable(acceptableOrders),
      fullSentence: json['fullSentence']! as String,
    );
  }

  /// Shuffled tile bank (may include a distractor tile).
  final List<String> tiles;

  /// Canonical ordered tiles forming the textbook-recommended sentence.
  final List<String> correctOrder;

  /// Curated natural Japanese alternative orders also accepted as correct.
  final List<List<String>> acceptableOrders;
  final String fullSentence;

  @override
  DrillKind get kind => DrillKind.buildSentence;

  @override
  String get revealSentence => fullSentence;
}

/// Tap the buggy segment inside a common Taiwan-learner mistake, then pick the fix.
final class ErrorDebugDrill extends DrillItem {
  const ErrorDebugDrill({
    required super.id,
    required super.unitId,
    required super.grammarPointId,
    required super.promptZh,
    required super.explanationZh,
    required super.ttsText,
    required this.segments,
    required this.errorIndex,
    required this.corrections,
    required this.correctCorrectionIndex,
    required this.correctedSentence,
    super.pitfallTag,
  });

  factory ErrorDebugDrill.fromJson(
    Map<String, Object?> json, {
    required String unitId,
  }) {
    final segments = (json['segments']! as List<Object?>).cast<String>();
    final corrections = (json['corrections']! as List<Object?>).cast<String>();
    return ErrorDebugDrill(
      id: json['id']! as String,
      unitId: unitId,
      grammarPointId: json['grammarPointId']! as String,
      promptZh: json['promptZh']! as String,
      explanationZh: json['explanationZh']! as String,
      ttsText: json['ttsText']! as String,
      pitfallTag: json['pitfallTag'] as String?,
      segments: List<String>.unmodifiable(segments),
      errorIndex: json['errorIndex']! as int,
      corrections: List<String>.unmodifiable(corrections),
      correctCorrectionIndex: json['correctCorrectionIndex']! as int,
      correctedSentence: json['correctedSentence']! as String,
    );
  }

  /// Sentence split into tappable chunks.
  final List<String> segments;
  final int errorIndex;
  final List<String> corrections;
  final int correctCorrectionIndex;
  final String correctedSentence;

  @override
  DrillKind get kind => DrillKind.errorDebug;

  @override
  String get revealSentence => correctedSentence;
}

/// Listen-first sentence comprehension or natural situational reply.
final class ListenDrill extends DrillItem {
  const ListenDrill({
    required super.id,
    required super.unitId,
    required super.grammarPointId,
    required super.promptZh,
    required super.explanationZh,
    required super.ttsText,
    required this.transcript,
    required this.options,
    required this.correctIndex,
    this.isResponsePrompt = false,
    super.pitfallTag,
  });

  factory ListenDrill.fromJson(
    Map<String, Object?> json, {
    required String unitId,
  }) {
    final options = (json['options']! as List<Object?>).cast<String>();
    return ListenDrill(
      id: json['id']! as String,
      unitId: unitId,
      grammarPointId: json['grammarPointId']! as String,
      promptZh: json['promptZh']! as String,
      explanationZh: json['explanationZh']! as String,
      ttsText: json['ttsText']! as String,
      pitfallTag: json['pitfallTag'] as String?,
      transcript: json['transcript']! as String,
      options: List<String>.unmodifiable(options),
      correctIndex: json['correctIndex']! as int,
      isResponsePrompt: json['isResponsePrompt'] as bool? ?? false,
    );
  }

  final String transcript;
  final List<String> options;
  final int correctIndex;
  final bool isResponsePrompt;

  @override
  DrillKind get kind => DrillKind.listen;

  @override
  String get revealSentence => transcript;
}

/// Contextual dual-slot drill testing particle + verb/form choice simultaneously.
final class DualSlotDrill extends DrillItem {
  const DualSlotDrill({
    required super.id,
    required super.unitId,
    required super.grammarPointId,
    required super.promptZh,
    required super.explanationZh,
    required super.ttsText,
    required this.sentenceTemplate,
    required this.slot1LabelZh,
    required this.slot1Options,
    required this.slot1CorrectIndex,
    required this.slot2LabelZh,
    required this.slot2Options,
    required this.slot2CorrectIndex,
    required this.fullSentence,
    super.pitfallTag,
  });

  factory DualSlotDrill.fromJson(
    Map<String, Object?> json, {
    required String unitId,
  }) {
    final s1 = (json['slot1Options']! as List<Object?>).cast<String>();
    final s2 = (json['slot2Options']! as List<Object?>).cast<String>();
    return DualSlotDrill(
      id: json['id']! as String,
      unitId: unitId,
      grammarPointId: json['grammarPointId']! as String,
      promptZh: json['promptZh']! as String,
      explanationZh: json['explanationZh']! as String,
      ttsText: json['ttsText']! as String,
      pitfallTag: json['pitfallTag'] as String?,
      sentenceTemplate: json['sentenceTemplate']! as String,
      slot1LabelZh: json['slot1LabelZh'] as String? ?? '第一格（助詞）',
      slot1Options: List<String>.unmodifiable(s1),
      slot1CorrectIndex: json['slot1CorrectIndex']! as int,
      slot2LabelZh: json['slot2LabelZh'] as String? ?? '第二格（動詞形態）',
      slot2Options: List<String>.unmodifiable(s2),
      slot2CorrectIndex: json['slot2CorrectIndex']! as int,
      fullSentence: json['fullSentence']! as String,
    );
  }

  /// Sentence containing two `___` placeholders (slot 1 and slot 2).
  final String sentenceTemplate;
  final String slot1LabelZh;
  final List<String> slot1Options;
  final int slot1CorrectIndex;
  final String slot2LabelZh;
  final List<String> slot2Options;
  final int slot2CorrectIndex;
  final String fullSentence;

  @override
  DrillKind get kind => DrillKind.dualSlot;

  @override
  String get revealSentence => fullSentence;
}
