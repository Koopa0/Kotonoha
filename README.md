<h1><img src="assets/icon/app_icon.png" width="36" height="36" alt=""> 言の葉 · Kotonoha</h1>

English | [繁體中文](README.zh-TW.md) | [日本語](README.JP.md)

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat&logo=flutter&logoColor=white)](https://flutter.dev)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue?style=flat)](LICENSE)

Kotonoha is an offline-first Japanese active-learning app for Traditional Chinese learners, aligned with *Minna no Nihongo* and core JLPT N5–N4 grammar across **29 units (J1–J4)**, **127 grammar points**, **375 drills**, **149 conjugation lexicon entries**, and **112 canonical pitfall tags**.

No accounts, no telemetry, no ads. Runs on **Android**, **iOS**, **macOS**, and **Web (Wasm)**.

## Screenshots

### Desktop & Web Studio

<p align="center">
  <a href="screenshots/05-desktop-today.png"><img src="screenshots/05-desktop-today.png" width="840" alt="Desktop Today Studio: 4-pillar sidebar, single-focus lesson card, and quick practice"></a>
</p>

| Course Master-Detail (`/#/course/L14`) | Practice Hub & Offline Labs |
| :---: | :---: |
| <a href="screenshots/06-desktop-course.png"><img src="screenshots/06-desktop-course.png" width="415" alt="Desktop Course Master-Detail: J3 unit list with live L14 grammar inspector"></a> | <a href="screenshots/07-desktop-practice.png"><img src="screenshots/07-desktop-practice.png" width="415" alt="Desktop Practice Hub: output modes, 6 cross-unit contrast packs, and offline visual labs"></a> |

### Mobile

| Today | Lesson Card | Active Drill | Course Roadmap |
| :---: | :---: | :---: | :---: |
| <a href="screenshots/01-today.png"><img src="screenshots/01-today.png" width="205" alt="Today: calm study-first home screen"></a> | <a href="screenshots/02-learn.png"><img src="screenshots/02-learn.png" width="205" alt="Lesson Card: grammar nuance, furigana examples, and common pitfalls"></a> | <a href="screenshots/03-drill.png"><img src="screenshots/03-drill.png" width="205" alt="Active Drill: particle, conjugation, sentence builder, and error debugging"></a> | <a href="screenshots/04-course.png"><img src="screenshots/04-course.png" width="205" alt="Course Roadmap: J1–J4 units and offline search"></a> |

*UI is written in Traditional Chinese and Japanese. See [screenshots/README.md](screenshots/README.md) for framing and recapture notes.*

## Key Features

- **Example-first Lesson Cards**: Every unit opens on borderless washi cards with auto-saved reading position, furigana audio, vertical ink callouts, collapsible nuance notes, and an embedded interactive **Conjugation Lab + Sound-Change Matrix**, flowing into a 5-question warm-up or 3-question micro-practice.
- **Two-zone drill stage (6 modes + Quiet Mode)**: Prompts float above; options, typing, and feedback sit in the lower thumb zone. Covers particle distinction, contextual dual-slot (particle + verb form), conjugation (tap, Japanese keyboard, or Romaji preview), word-tile sentence building, tap-to-fix debugging, and speak-before-reveal listening (`Normal` / `Slow` speeds) with **Quiet Mode** skipping unscored audio items.
- **29 unlocked units & offline reverse lookup**: Jump freely across J1–J4, open **Practice** for **6 cross-unit contrast packs** (`は・が・も・の`, `と・ば・たら・なら`, passive/causative, etc.), or press `⌘K` / `Ctrl+K` to reverse-lookup inflected forms (`食べなかった`, `待たされました`, or Romaji).
- **Accessible craft themes**: **Celadon**, **Aizome Indigo**, and **Akane Vermilion** in Light and Dark modes tuned for WCAG AA text contrast, baseline-aligned furigana (`Always` / `Tap to reveal` / `Off`), reduced-motion support (`disableAnimationsOf`), and semantic screen-reader labels.
- **Offline tools & durable backup**: Interactive **に・で・へ・と Spatial Lab** and **Clock/Calendar Sound-Change Lab**, Web hash routing (`/#/course/L14`), global Settings (`⌘,` / `Ctrl+,`), `SelectionArea` copy support, and single-file JSON export/import verified by SHA-256.

<details>
<summary><strong>Curriculum coverage (J1–J4 · 29 units)</strong></summary>

| Stage | Scope | Topics |
| --- | --- | --- |
| **J1** | N5 L01–L05 | Noun sentences, `こ・そ・あ` demonstratives, time expressions, `ます` form, movement particles |
| **J2** | N5 L06–L10 | Transitive `を`, action location `で`, giving/receiving, `い`/`な` adjectives, preferences, abilities, existence (`います`/`あります`) |
| **J3** | N5 L11–L20 | Counters, comparisons, desires (`たい`/`ほしい`), `て`-form, `ない`-form, dictionary form, `た`-form, plain style |
| **J4** | N5 L21–L25 + N4 Core | Quotation (`と思う`/`と言う`), noun modification, conditionals (`と`/`たら`/`ば`/`なら`), potential, volitional, passive, causative, auxiliary verbs, keigo |

</details>

## Quickstart

### Prerequisites

- Flutter `>=3.50.0` (Dart `>=3.14.0`)
- JDK 17 or 21 (for Android Gradle 9.9.4)
- Android SDK, Xcode (iOS / macOS), or a modern browser (Web)

### Verify

```bash
flutter pub get
bash tool/check_license_headers.sh
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --fatal-warnings
flutter test
KOTONOHA_RUN_OS_PARTIAL=1 bash tool/run_os_partial_probe.sh
bash tool/check_test_report_gate.sh
```

### Build

```bash
flutter build apk --release
flutter build web --wasm --web-content-hash --release
flutter build macos --release
```

## Architecture

Kotonoha follows a strict layered architecture — Material 3 UI Views and `ChangeNotifier` ViewModels, a pure-Dart conjugation engine and SRS use cases, single-truth repositories (`SerialJsonStore` coalescing writes + corrupt-JSON quarantine), and thin platform services — enforced by [`test/architecture/layer_guards_test.dart`](test/architecture/layer_guards_test.dart).

See [ARCHITECTURE.md](ARCHITECTURE.md) for layer boundaries, `assets/curriculum/pitfalls.json`, and engineering decisions.

## Known Constraints

- **Web TTS & Wasm caching**: `web/_headers` configures `COOP: same-origin` / `COEP: credentialless` for `skwasm` and immutable caching for hashed bundles. No custom Service Worker or bundled local CanvasKit is enabled, and `KleeOne` fonts remain unsubsetted (`~16.8 MiB` total).
- **Upstream plugin flags**: `flutter_tts 4.2.5` (latest on pub.dev) does not yet ship a macOS Swift Package Manager manifest and still applies legacy `kotlin-android`, so `android.builtInKotlin=false` remains required; `android.newDsl=false` tracks Flutter's AGP 9 migration (`flutter/flutter#180137`).
- **macOS universal binary**: Release builds stay universal (`arm64` + `x86_64`) to match default `macos-15` CI runners.

## License

[MIT](LICENSE). Klee One font: [SIL Open Font License 1.1](assets/fonts/OFL.txt).
