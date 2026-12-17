// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/domain/models/drill_item.dart';

/// Learning scope state controlled by the learner per lesson unit.
enum UnitStatus {
  unstudied,
  studying,
  completed;

  static UnitStatus fromWire(String? raw) => switch (raw) {
    'studying' => UnitStatus.studying,
    'completed' => UnitStatus.completed,
    _ => UnitStatus.unstudied,
  };

  String get wire => name;

  bool get isInReviewScope =>
      this == UnitStatus.studying || this == UnitStatus.completed;
}

/// Grammar category used for weakness diagnostics.
enum GrammarCategory {
  particle,
  conjugation,
  sentence,
  expression,
  keigo;

  static GrammarCategory fromWire(String? raw) => switch (raw) {
    'particle' => GrammarCategory.particle,
    'conjugation' => GrammarCategory.conjugation,
    'expression' => GrammarCategory.expression,
    'keigo' => GrammarCategory.keigo,
    _ => GrammarCategory.sentence,
  };

  String get labelZh => switch (this) {
    GrammarCategory.particle => '助詞辨析',
    GrammarCategory.conjugation => '形態活用',
    GrammarCategory.sentence => '句型語序',
    GrammarCategory.expression => '語氣與接續',
    GrammarCategory.keigo => '敬語與授受',
  };
}

/// Top-level NotebookLM book (J1–J4).
class Book {
  const Book({
    required this.id,
    required this.order,
    required this.title,
    required this.subtitle,
    required this.levelTag,
    required this.notebookId,
    required this.notebookUrl,
    required this.unitIds,
  });

  factory Book.fromJson(Map<String, Object?> json) {
    final rawUnits = json['unitIds'] as List<Object?>? ?? const [];
    return Book(
      id: json['id']! as String,
      order: json['order']! as String,
      title: json['title']! as String,
      subtitle: json['subtitle']! as String,
      levelTag: json['levelTag']! as String,
      notebookId: json['notebookId']! as String,
      notebookUrl: json['notebookUrl']! as String,
      unitIds: List<String>.unmodifiable(rawUnits.cast<String>()),
    );
  }

  final String id;
  final String order;
  final String title;
  final String subtitle;
  final String levelTag;
  final String notebookId;
  final String notebookUrl;
  final List<String> unitIds;
}

/// Trackable grammar point inside a lesson unit with rich teaching notes.
class GrammarPoint {
  const GrammarPoint({
    required this.id,
    required this.unitId,
    required this.pattern,
    required this.meaningZh,
    required this.formula,
    required this.category,
    this.nuanceZh = '',
    this.tipZh = '',
    this.examples = const [],
  });

  factory GrammarPoint.fromJson(
    Map<String, Object?> json, {
    required String unitId,
  }) {
    final rawExamples = (json['examples'] as List<Object?>? ?? const [])
        .cast<Map<String, Object?>>();
    return GrammarPoint(
      id: json['id']! as String,
      unitId: unitId,
      pattern: json['pattern']! as String,
      meaningZh: json['meaningZh']! as String,
      formula: json['formula']! as String,
      category: GrammarCategory.fromWire(json['category'] as String?),
      nuanceZh: json['nuanceZh'] as String? ?? '',
      tipZh: json['tipZh'] as String? ?? '',
      examples: List<SkeletonExample>.unmodifiable(
        rawExamples.map(SkeletonExample.fromJson),
      ),
    );
  }

  final String id;
  final String unitId;
  final String pattern;
  final String meaningZh;
  final String formula;
  final GrammarCategory category;
  final String nuanceZh;
  final String tipZh;
  final List<SkeletonExample> examples;
}

/// One concise example inside a unit's skeleton reference card.
class SkeletonExample {
  const SkeletonExample({required this.jp, required this.zh, this.noteZh = ''});

  factory SkeletonExample.fromJson(Map<String, Object?> json) {
    return SkeletonExample(
      jp: json['jp']! as String,
      zh: json['zh']! as String,
      noteZh: json['noteZh'] as String? ?? '',
    );
  }

  /// Japanese sentence with inline `漢字[かな]` furigana markup.
  final String jp;
  final String zh;
  final String noteZh;
}

/// Common Taiwan-Mandarin interference mistake and correction.
class PitfallNote {
  const PitfallNote({
    required this.wrong,
    required this.right,
    required this.reasonZh,
  });

  factory PitfallNote.fromJson(Map<String, Object?> json) {
    return PitfallNote(
      wrong: json['wrong']! as String,
      right: json['right']! as String,
      reasonZh: json['reasonZh']! as String,
    );
  }

  final String wrong;
  final String right;
  final String reasonZh;
}

/// Concise 1-page grammar skeleton card (never duplicates full NotebookLM prose).
class SkeletonCard {
  const SkeletonCard({
    required this.summaryZh,
    required this.formulas,
    required this.examples,
    required this.pitfalls,
  });

  factory SkeletonCard.fromJson(Map<String, Object?> json) {
    final formulas = (json['formulas'] as List<Object?>? ?? const [])
        .cast<String>();
    final examples = (json['examples'] as List<Object?>? ?? const [])
        .cast<Map<String, Object?>>()
        .map(SkeletonExample.fromJson)
        .toList(growable: false);
    final pitfalls = (json['pitfalls'] as List<Object?>? ?? const [])
        .cast<Map<String, Object?>>()
        .map(PitfallNote.fromJson)
        .toList(growable: false);
    return SkeletonCard(
      summaryZh: json['summaryZh']! as String,
      formulas: List<String>.unmodifiable(formulas),
      examples: List<SkeletonExample>.unmodifiable(examples),
      pitfalls: List<PitfallNote>.unmodifiable(pitfalls),
    );
  }

  final String summaryZh;
  final List<String> formulas;
  final List<SkeletonExample> examples;
  final List<PitfallNote> pitfalls;
}

/// One lesson unit aligned 1:1 with NotebookLM J1–J4 (29 units total).
class LessonUnit {
  const LessonUnit({
    required this.id,
    required this.bookId,
    required this.order,
    required this.code,
    required this.titleJp,
    required this.titleZh,
    required this.coreQuestionZh,
    required this.notebookUrl,
    required this.grammarPoints,
    required this.skeleton,
    required this.drills,
    required this.unlockedForms,
  });

  factory LessonUnit.fromJson(Map<String, Object?> json) {
    final id = json['id']! as String;
    final rawPoints = (json['grammarPoints'] as List<Object?>? ?? const [])
        .cast<Map<String, Object?>>();
    final rawDrills = (json['drills'] as List<Object?>? ?? const [])
        .cast<Map<String, Object?>>();
    final rawForms = (json['unlockedForms'] as List<Object?>? ?? const [])
        .cast<String>();
    return LessonUnit(
      id: id,
      bookId: json['bookId']! as String,
      order: json['order']! as int,
      code: json['code']! as String,
      titleJp: json['titleJp']! as String,
      titleZh: json['titleZh']! as String,
      coreQuestionZh: json['coreQuestionZh']! as String,
      notebookUrl: json['notebookUrl']! as String,
      grammarPoints: List<GrammarPoint>.unmodifiable(
        rawPoints.map((p) => GrammarPoint.fromJson(p, unitId: id)),
      ),
      skeleton: SkeletonCard.fromJson(
        json['skeleton']! as Map<String, Object?>,
      ),
      drills: List<DrillItem>.unmodifiable(
        rawDrills.map((d) => DrillItem.fromJson(d, unitId: id)),
      ),
      unlockedForms: List<String>.unmodifiable(rawForms),
    );
  }

  final String id;
  final String bookId;
  final int order;
  final String code;
  final String titleJp;
  final String titleZh;
  final String coreQuestionZh;
  final String notebookUrl;
  final List<GrammarPoint> grammarPoints;
  final SkeletonCard skeleton;
  final List<DrillItem> drills;
  final List<String> unlockedForms;
}
