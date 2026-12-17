// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

/// Morphological inflection class for Japanese verbs and adjectives.
enum WordClass {
  godan,
  ichidan,
  suru,
  kuru,
  iAdjective,
  naAdjective;

  static WordClass fromWire(String raw) => switch (raw) {
    'godan' => WordClass.godan,
    'ichidan' => WordClass.ichidan,
    'suru' => WordClass.suru,
    'kuru' => WordClass.kuru,
    'iAdjective' => WordClass.iAdjective,
    'naAdjective' => WordClass.naAdjective,
    _ => throw FormatException('Unknown wordClass: $raw'),
  };

  bool get isVerb =>
      this == WordClass.godan ||
      this == WordClass.ichidan ||
      this == WordClass.suru ||
      this == WordClass.kuru;

  bool get isAdjective =>
      this == WordClass.iAdjective || this == WordClass.naAdjective;

  String get labelZh => switch (this) {
    WordClass.godan => '五段動詞 (I)',
    WordClass.ichidan => '一段動詞 (II)',
    WordClass.suru => 'サ變動詞 (III)',
    WordClass.kuru => 'カ變動詞 (III)',
    WordClass.iAdjective => 'い形容詞',
    WordClass.naAdjective => 'な形容詞',
  };

  String get shortLabelZh => switch (this) {
    WordClass.godan => '五段',
    WordClass.ichidan => '一段',
    WordClass.suru => 'サ變',
    WordClass.kuru => 'カ變',
    WordClass.iAdjective => 'い形',
    WordClass.naAdjective => 'な形',
  };
}

/// Conjugation forms aligned across J1–J4 (N5 L04 through N4-02).
enum ConjugationForm {
  masu,
  masen,
  mashita,
  masendeshita,
  te,
  nai,
  ta,
  nakatta,
  potential,
  volitional,
  imperative,
  baConditional,
  passive,
  causative,
  causativePassive;

  static ConjugationForm fromWire(String raw) => switch (raw) {
    'masu' => ConjugationForm.masu,
    'masen' => ConjugationForm.masen,
    'mashita' => ConjugationForm.mashita,
    'masendeshita' => ConjugationForm.masendeshita,
    'te' => ConjugationForm.te,
    'nai' => ConjugationForm.nai,
    'ta' => ConjugationForm.ta,
    'nakatta' => ConjugationForm.nakatta,
    'potential' => ConjugationForm.potential,
    'volitional' => ConjugationForm.volitional,
    'imperative' => ConjugationForm.imperative,
    'baConditional' => ConjugationForm.baConditional,
    'passive' => ConjugationForm.passive,
    'causative' => ConjugationForm.causative,
    'causativePassive' => ConjugationForm.causativePassive,
    _ => throw FormatException('Unknown conjugation form: $raw'),
  };

  String get labelZh => switch (this) {
    ConjugationForm.masu => 'ます形（現在肯定）',
    ConjugationForm.masen => 'ません形（現在否定）',
    ConjugationForm.mashita => 'ました形（過去肯定）',
    ConjugationForm.masendeshita => 'ませんでした形（過去否定）',
    ConjugationForm.te => 'て形（連接／請求）',
    ConjugationForm.nai => 'ない形（普通否定）',
    ConjugationForm.ta => 'た形（普通過去）',
    ConjugationForm.nakatta => 'なかった形（過去否定）',
    ConjugationForm.potential => '可能形（能夠）',
    ConjugationForm.volitional => '意向形（吧／打算）',
    ConjugationForm.imperative => '命令形',
    ConjugationForm.baConditional => 'ば條件形',
    ConjugationForm.passive => '受身形（被動）',
    ConjugationForm.causative => '使役形（讓／叫）',
    ConjugationForm.causativePassive => '使役受身形（被迫）',
  };

  String get shortLabelZh => switch (this) {
    ConjugationForm.masu => 'ます',
    ConjugationForm.masen => 'ません',
    ConjugationForm.mashita => 'ました',
    ConjugationForm.masendeshita => 'ませんでした',
    ConjugationForm.te => 'て形',
    ConjugationForm.nai => 'ない形',
    ConjugationForm.ta => 'た形',
    ConjugationForm.nakatta => 'なかった',
    ConjugationForm.potential => '可能',
    ConjugationForm.volitional => '意向',
    ConjugationForm.imperative => '命令',
    ConjugationForm.baConditional => 'ば條件',
    ConjugationForm.passive => '受身',
    ConjugationForm.causative => '使役',
    ConjugationForm.causativePassive => '使役受身',
  };

  /// Minimum unit order where this form is introduced in J1–J4.
  int get introducedAtOrder => switch (this) {
    ConjugationForm.masu ||
    ConjugationForm.masen ||
    ConjugationForm.mashita ||
    ConjugationForm.masendeshita => 4,
    ConjugationForm.te => 14,
    ConjugationForm.nai => 17,
    ConjugationForm.ta => 19,
    ConjugationForm.nakatta => 20,
    ConjugationForm.potential ||
    ConjugationForm.volitional ||
    ConjugationForm.imperative ||
    ConjugationForm.baConditional => 26,
    ConjugationForm.passive ||
    ConjugationForm.causative ||
    ConjugationForm.causativePassive => 27,
  };

  bool supportedBy(WordClass wordClass) {
    if (wordClass.isVerb) return true;
    return switch (this) {
      ConjugationForm.masu ||
      ConjugationForm.masen ||
      ConjugationForm.mashita ||
      ConjugationForm.masendeshita ||
      ConjugationForm.te ||
      ConjugationForm.nai ||
      ConjugationForm.ta ||
      ConjugationForm.nakatta ||
      ConjugationForm.baConditional => true,
      _ => false,
    };
  }
}

/// Curated N5–N4 verb or adjective entry for dynamic conjugation sprints.
class LexiconEntry {
  const LexiconEntry({
    required this.id,
    required this.written,
    required this.reading,
    required this.meaningZh,
    required this.wordClass,
    required this.unitId,
    required this.unitOrder,
    this.isIrregularIku = false,
    this.isIrregularAru = false,
    this.isIrregularIi = false,
    this.ruleNoteZh = '',
  });

  factory LexiconEntry.fromJson(Map<String, Object?> json) {
    return LexiconEntry(
      id: json['id']! as String,
      written: json['written']! as String,
      reading: json['reading']! as String,
      meaningZh: json['meaningZh']! as String,
      wordClass: WordClass.fromWire(json['wordClass']! as String),
      unitId: json['unitId']! as String,
      unitOrder: json['unitOrder']! as int,
      isIrregularIku: json['isIrregularIku'] as bool? ?? false,
      isIrregularAru: json['isIrregularAru'] as bool? ?? false,
      isIrregularIi: json['isIrregularIi'] as bool? ?? false,
      ruleNoteZh: json['ruleNoteZh'] as String? ?? '',
    );
  }

  final String id;
  final String written;
  final String reading;
  final String meaningZh;
  final WordClass wordClass;
  final String unitId;
  final int unitOrder;
  final bool isIrregularIku;
  final bool isIrregularAru;
  final bool isIrregularIi;
  final String ruleNoteZh;
}

/// Deterministic output of conjugating a [LexiconEntry] to a [ConjugationForm].
class ConjugationResult {
  const ConjugationResult({
    required this.entry,
    required this.form,
    required this.stemWritten,
    required this.inflectionWritten,
    required this.stemReading,
    required this.inflectionReading,
    required this.ruleExplanationZh,
  });

  final LexiconEntry entry;
  final ConjugationForm form;
  final String stemWritten;
  final String inflectionWritten;
  final String stemReading;
  final String inflectionReading;
  final String ruleExplanationZh;

  String get fullWritten => '$stemWritten$inflectionWritten';
  String get fullReading => '$stemReading$inflectionReading';
}
