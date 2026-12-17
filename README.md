<h1><img src="assets/icon/app_icon.png" width="36" height="36" alt=""> 言の葉 · Kotonoha</h1>

English | [繁體中文](README.zh-TW.md) | [日本語](README.JP.md)

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat&logo=flutter&logoColor=white)](https://flutter.dev)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue?style=flat)](LICENSE)

An offline-first Japanese active-learning app for Traditional Chinese learners, aligned with *Minna no Nihongo* and core JLPT N5–N4 grammar across **29 units (J1–J4)**, **127 grammar points**, **358 curated drills**, and a **149-entry conjugation lexicon**.

## Study Flow & Features

- **Study First, Zero Exam Pressure.** Every unit begins with swipeable **Lesson Learn Cards** covering core sentence patterns, intuitive nuance notes, two furigana-annotated examples with audio, common-mistake warnings for Mandarin speakers, and an embedded **Interactive Conjugation Lab** on conjugation units—followed by a gentle **5-question warm-up**.
- **29 Units Across J1–J4 (Zero Hard Locks).**
  - **J1 (N5 L01–L05)**: Noun sentences, `こ・そ・あ` demonstratives, time expressions, `ます` form, movement particles.
  - **J2 (N5 L06–L10)**: Transitive `を`, action location `で`, giving/receiving, `い`/`な` adjectives, preferences, abilities, and existence (`います`/`あります`).
  - **J3 (N5 L11–L20)**: Counters, comparisons, desires (`たい`/`ほしい`), `て`-form, `ない`-form, dictionary form, `た`-form, and plain style.
  - **J4 (N5 L21–L25 + N4 Core)**: Quotation (`と思う`/`と言う`), noun modification, conditionals (`と`/`たら`/`ば`/`なら`), potential, volitional, passive, causative, auxiliary verbs, and keigo.
  - Mark any lesson as *Unstudied / Studying / Completed* freely to shape your daily review scope, or use the **Course Search** bar to jump directly to any unit, grammar card, or live verb conjugation table.
- **5 Active-Output Drill Modes.** Particle distinction, live verb/adjective conjugation (toggleable between one-hand tap and Japanese keyboard typing), word-tile sentence building, tap-to-fix error debugging, and listening comprehension with on-device Japanese TTS (`1.0x` / `0.75x`).
- **Material 3 Craft Themes & Readable Furigana.** Three Japanese craft palettes (**Celadon**, **Kyoto Aizome**, **Akane Vermilion**) in both Light and Dark modes, baseline-aligned furigana (`Always` / `Tap to reveal` / `Off`), and stem-vs-inflection color highlighting.
- **100% Offline & Local Backup.** No account, no telemetry, no ads. Progress lives on-device with single-file JSON export/import protected by SHA-256 verification.

## Screenshots

The interface is written in Traditional Chinese and Japanese, captured on Android (Pixel 7):

<p align="center">
  <a href="screenshots/01-today.png"><img src="screenshots/01-today.png" width="220" alt="Today: calm study-first home screen"></a>
  <a href="screenshots/02-learn.png"><img src="screenshots/02-learn.png" width="220" alt="Lesson Learn Card: grammar nuance, furigana examples, and common pitfalls"></a>
  <a href="screenshots/03-drill.png"><img src="screenshots/03-drill.png" width="220" alt="Active Drill: particle, conjugation, sentence builder, and error debugging"></a>
  <a href="screenshots/04-course.png"><img src="screenshots/04-course.png" width="220" alt="Course Roadmap: J1–J4 units and live SearchAnchor"></a>
</p>

## Development & Verification

Requires Flutter `>=3.50.0` (Dart `>=3.14.0`):

```bash
flutter pub get
bash tool/check_license_headers.sh
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --fatal-warnings
flutter test
flutter build apk --release
```

## License

[MIT](LICENSE). Klee One font: [SIL Open Font License 1.1](assets/fonts/OFL.txt).
