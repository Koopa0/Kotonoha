# Architecture

How Kotonoha is layered, where each kind of code belongs, and how dependencies
flow. Every dependency rule below is enforced automatically by
[`test/architecture/layer_guards_test.dart`](test/architecture/layer_guards_test.dart).

## Layers

```
UI (Views + ChangeNotifier ViewModels + MD3/KotonohaPalette)
  ├── Domain Use Cases (SRS scheduler, session composers, weakness analyzer, backup codec)
  ├── Domain Conjugation Engine (pure Dart verb/adjective morphology + furigana parser)
  ├── Repositories (CurriculumRepository, StudyProgressRepository, SettingsRepository)
  └── Services (SpeechService, PreferencesService, SnapshotFilePort, ExternalLinkService)
```

| Layer | Directory | Owns |
| --- | --- | --- |
| Domain Models | `lib/domain/models/` | Immutable curriculum, sealed `DrillItem`, conjugation, settings, and progress value types. Zero Flutter or `dart:ui` imports. |
| Conjugation Engine | `lib/domain/conjugation/` | Deterministic Godan/Ichidan/Suru/Kuru/Adj inflection, distractor generation, furigana ruby parser, kana input normalizer. Pure Dart. |
| Use Cases | `lib/domain/use_cases/` | Grammar/conjugation SRS scheduler, daily 12-item composer, conjugation sprint composer, weakness analyzer, SHA-256 backup codec. Pure Dart. |
| Services | `lib/data/services/` | Platform wrappers (`SharedPreferences`, `flutter_tts`, `file_picker`/Android SAF, `url_launcher`, `AssetBundle`). Never import repositories. |
| Repositories | `lib/data/repositories/` | Single truth owners (`CurriculumRepository`, `StudyProgressRepository`, `SettingsRepository`). Never import sibling repositories or use cases. |
| Design System | `lib/ui/theme/`, `lib/ui/widgets/` | Material 3 light/dark `ThemeData`, `ThemeExtension<KotonohaPalette>`, `FuriganaText`, `InflectionHighlightText`, `TapToFixSentence`, `TileSentenceBuilder`. |
| Feature UI | `lib/ui/{shell,today,course,drill,sprint,mastery}/` | Lean Views + `ChangeNotifier` ViewModels. ViewModels never import Flutter widgets or Navigator. |

## Key Engineering Decisions

- **Single progress owner (`StudyProgressRepository`)**: Unifies unit scope, grammar/conjugation SRS, mistake notebook, and daily activity into one atomic snapshot with single-file SHA-256 JSON export/restore.
- **Data-driven curriculum (`assets/curriculum/`)**: All 4 books (J1–J4, 29 units), the canonical `pitfalls.json` diagnostic registry (with legacy alias folding), and the 149-entry conjugation lexicon live in schema-validated JSON assets checked by `test/curriculum/curriculum_integrity_test.dart`.
- **Hybrid Material 3 + Editorial Skin**: Uses `useMaterial3: true` for accessibility, bottom navigation, modal sheets, and 5-tier dark-mode surfaces while applying custom light/dark washi & celadon semantics via `KotonohaPalette`.
- **Hand-written immutable models**: Avoids code-generation build friction while keeping honest JSON decoding (corrupt rows are skipped cleanly rather than crashing).
