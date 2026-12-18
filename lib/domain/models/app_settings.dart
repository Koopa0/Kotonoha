// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

/// Theme brightness preference persisted by the learner.
enum AppThemePreference {
  system,
  light,
  dark;

  static AppThemePreference fromWire(String? raw) => switch (raw) {
    'light' => AppThemePreference.light,
    'dark' => AppThemePreference.dark,
    _ => AppThemePreference.system,
  };

  String get labelZh => switch (this) {
    AppThemePreference.system => '跟隨系統',
    AppThemePreference.light => '淺色',
    AppThemePreference.dark => '深色',
  };
}

/// Curated Japanese craft color palette presets (each supports light & dark).
enum PalettePreset {
  celadon,
  aizome,
  akane;

  static PalettePreset fromWire(String? raw) => switch (raw) {
    'aizome' => PalettePreset.aizome,
    'akane' => PalettePreset.akane,
    _ => PalettePreset.celadon,
  };

  String get labelZh => switch (this) {
    PalettePreset.celadon => '青磁和紙',
    PalettePreset.aizome => '藍染和紙',
    PalettePreset.akane => '朱紙暖墨',
  };

  String get subtitleZh => switch (this) {
    PalettePreset.celadon => '雨後青綠與冷和紙',
    PalettePreset.aizome => '深靛藍與冷月白',
    PalettePreset.akane => '暖米宣紙與克制朱墨',
  };
}

/// Furigana display behavior during drills.
enum FuriganaPreference {
  hiddenInDrill,
  always,
  off;

  static FuriganaPreference fromWire(String? raw) => switch (raw) {
    'hiddenInDrill' => FuriganaPreference.hiddenInDrill,
    'off' => FuriganaPreference.off,
    _ => FuriganaPreference.always,
  };

  String get labelZh => switch (this) {
    FuriganaPreference.always => '全程顯示（推薦）',
    FuriganaPreference.hiddenInDrill => '點漢字才顯示',
    FuriganaPreference.off => '隱藏振假名',
  };
}

/// TTS playback speed preset.
enum SpeechSpeed {
  normal,
  slow;

  static SpeechSpeed fromWire(String? raw) => switch (raw) {
    'slow' => SpeechSpeed.slow,
    _ => SpeechSpeed.normal,
  };

  double get ttsRate => switch (this) {
    SpeechSpeed.normal => 0.48,
    SpeechSpeed.slow => 0.34,
  };

  String get labelZh => switch (this) {
    SpeechSpeed.normal => '常速',
    SpeechSpeed.slow => '慢速',
  };
}

/// Immutable user preferences.
class AppSettings {
  const AppSettings({
    this.theme = AppThemePreference.system,
    this.palette = PalettePreset.celadon,
    this.furigana = FuriganaPreference.always,
    this.speechSpeed = SpeechSpeed.normal,
    this.preferTypingForConjugation = false,
    this.quietMode = false,
    this.dailyGoal = 5,
  });

  factory AppSettings.fromJson(Map<String, Object?> json) {
    final rawGoal = json['dailyGoal'];
    final goal =
        rawGoal is int && (rawGoal == 3 || rawGoal == 5 || rawGoal == 10)
        ? rawGoal
        : 5;
    return AppSettings(
      theme: AppThemePreference.fromWire(json['theme'] as String?),
      palette: PalettePreset.fromWire(json['palette'] as String?),
      furigana: FuriganaPreference.fromWire(json['furigana'] as String?),
      speechSpeed: SpeechSpeed.fromWire(json['speechSpeed'] as String?),
      preferTypingForConjugation:
          json['preferTypingForConjugation'] as bool? ?? false,
      quietMode: json['quietMode'] as bool? ?? false,
      dailyGoal: goal,
    );
  }

  final AppThemePreference theme;
  final PalettePreset palette;
  final FuriganaPreference furigana;
  final SpeechSpeed speechSpeed;
  final bool preferTypingForConjugation;

  /// When true, suppresses auto-TTS and omits listening drills from sessions.
  final bool quietMode;

  /// Gentle daily question goal (3, 5, or 10).
  final int dailyGoal;

  AppSettings copyWith({
    AppThemePreference? theme,
    PalettePreset? palette,
    FuriganaPreference? furigana,
    SpeechSpeed? speechSpeed,
    bool? preferTypingForConjugation,
    bool? quietMode,
    int? dailyGoal,
  }) {
    return AppSettings(
      theme: theme ?? this.theme,
      palette: palette ?? this.palette,
      furigana: furigana ?? this.furigana,
      speechSpeed: speechSpeed ?? this.speechSpeed,
      preferTypingForConjugation:
          preferTypingForConjugation ?? this.preferTypingForConjugation,
      quietMode: quietMode ?? this.quietMode,
      dailyGoal: dailyGoal ?? this.dailyGoal,
    );
  }

  Map<String, Object?> toJson() => {
    'theme': theme.name,
    'palette': palette.name,
    'furigana': furigana.name,
    'speechSpeed': speechSpeed.name,
    'preferTypingForConjugation': preferTypingForConjugation,
    'quietMode': quietMode,
    'dailyGoal': dailyGoal,
  };
}
