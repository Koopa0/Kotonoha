<h1><img src="assets/icon/app_icon.png" width="36" height="36" alt=""> 言の葉 · Kotonoha</h1>

English | [繁體中文](README.zh-TW.md) | [日本語](README.JP.md)

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat&logo=flutter&logoColor=white)](https://flutter.dev)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue?style=flat)](LICENSE)

An offline-first Japanese active-learning app for Traditional Chinese learners, aligned with *Minna no Nihongo* and core JLPT N5–N4 grammar across **29 units (J1–J4)**, **127 grammar points**, **375 drills**, and a **149-entry conjugation lexicon**.

| Today (Mobile) | Lesson Card | Active Drill | Course Roadmap |
| :---: | :---: | :---: | :---: |
| <a href="screenshots/01-today.png"><img src="screenshots/01-today.png" width="205" alt="Today: calm study-first home screen"></a> | <a href="screenshots/02-learn.png"><img src="screenshots/02-learn.png" width="205" alt="Lesson Card: grammar nuance, furigana examples, and common pitfalls"></a> | <a href="screenshots/03-drill.png"><img src="screenshots/03-drill.png" width="205" alt="Active Drill: particle, conjugation, sentence builder, and error debugging"></a> | <a href="screenshots/04-course.png"><img src="screenshots/04-course.png" width="205" alt="Course Roadmap: J1–J4 units and offline search"></a> |

| Desktop & Web Studio — Today | Course Master-Detail (`/#/course/L14`) | Practice Hub & Offline Labs |
| :---: | :---: | :---: |
| <a href="screenshots/05-desktop-today.png"><img src="screenshots/05-desktop-today.png" width="280" alt="Desktop Today Studio: 4-pillar sidebar, single-focus lesson card, and quick practice"></a> | <a href="screenshots/06-desktop-course.png"><img src="screenshots/06-desktop-course.png" width="280" alt="Desktop Course Master-Detail: J3 unit list with live L14 grammar inspector"></a> | <a href="screenshots/07-desktop-practice.png"><img src="screenshots/07-desktop-practice.png" width="280" alt="Desktop Practice Hub: output modes, 6 cross-unit contrast packs, and offline visual labs"></a> |

*UI is written in Traditional Chinese and Japanese. See [screenshots/README.md](screenshots/README.md) for capture details.*

## Key Features

- **Editorial book-page learning, zero exam pressure** — Every unit opens with borderless, example-first **Lesson Cards** (auto-saving your reading position) on warm washi paper, featuring furigana audio, vertical ink callouts, collapsible nuance notes, and an interactive **Conjugation Lab + Sound-Change Matrix**, followed by a 5-question warm-up or 1-minute 3-question micro-practice.
- **Two-zone one-handed drill stage (6 modes + Quiet Mode)** — Prompts float cleanly in the upper visual stage while choices, typing, and feedback sit in the lower thumb zone. Covers particle distinction, contextual dual-slot (particle + verb form), live conjugation (tap, Japanese keyboard, or Romaji preview), word-tile sentence building, tap-to-fix debugging, and speak-before-reveal listening (`1.0x` / `0.75x`) with a **Commute Quiet Mode**.
- **29 unlocked units + Practice Hub contrast packs** — Jump freely across J1–J4, open the **Practice** tab for **6 cross-unit contrast packs** (`は/が/も/の`, `と/ば/たら/なら`, passive/causative, etc.), or search via `⌘K` / Course search with **offline reverse deconjugation** (`食べなかった`, `待たされました`, or Romaji).
- **Warm Japanese craft themes** — **Celadon**, **Aizome Indigo**, and **Akane Vermilion** in Light and Dark modes with soft komorebi warmth, zero guilt-inducing notification badges, baseline-aligned furigana (`Always` / `Tap to reveal` / `Off`), and stem-vs-inflection highlighting.
- **4-pillar offline workspace across Mobile, macOS & Web (Wasm)** — Clean **Today / Course / Practice / Progress** navigation with global Settings (`⌘,`), `⌘K` offline search & reverse deconjugation, Web hash URLs (`/#/course/L14`), interactive **に/で/へ/と Spatial Lab** & **Clock/Calendar Sound-Change Lab**, and `SelectionArea` copy support. No account, no telemetry, no ads; progress stays on-device with single-file JSON export/import verified by SHA-256.

<details>
<summary><strong>Curriculum coverage (J1–J4 · 29 units)</strong></summary>

| Stage | Scope | Topics |
| --- | --- | --- |
| **J1** | N5 L01–L05 | Noun sentences, `こ・そ・あ` demonstratives, time expressions, `ます` form, movement particles |
| **J2** | N5 L06–L10 | Transitive `を`, action location `で`, giving/receiving, `い`/`な` adjectives, preferences, abilities, existence (`います`/`あります`) |
| **J3** | N5 L11–L20 | Counters, comparisons, desires (`たい`/`ほしい`), `て`-form, `ない`-form, dictionary form, `た`-form, plain style |
| **J4** | N5 L21–L25 + N4 Core | Quotation (`と思う`/`と言う`), noun modification, conditionals (`と`/`たら`/`ば`/`なら`), potential, volitional, passive, causative, auxiliary verbs, keigo |

</details>

## Architecture

Kotonoha uses a strict layered architecture—Material 3 UI Views & `ChangeNotifier` ViewModels, a pure-Dart conjugation engine and SRS use cases, single-truth repositories, and thin platform services—automatically enforced by [`test/architecture/layer_guards_test.dart`](test/architecture/layer_guards_test.dart).

See [ARCHITECTURE.md](ARCHITECTURE.md) for layer boundaries and engineering decisions.

## Getting Started

### Prerequisites

- Flutter `>=3.50.0` (Dart `>=3.14.0`)
- Android SDK, Xcode (for iOS / macOS), or a modern browser (for Web)

### Build & Verify

```bash
flutter pub get
bash tool/check_license_headers.sh
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --fatal-warnings
flutter test
flutter build apk --release
flutter build web --wasm --web-content-hash --release
flutter build macos --release
```

## License

[MIT](LICENSE). Klee One font: [SIL Open Font License 1.1](assets/fonts/OFL.txt).
