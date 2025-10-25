### What this repo is

A Flutter application (mobile + desktop) named "confidant" — an AI Presentation Coach. Key runtime pieces:
- Entrypoint: `lib/main.dart` (boots `SplashScreen` → `ConfidantApp`)
- App wiring & routes: `lib/app/confidant_app.dart` (home `MainScreen`, navigation to `ScriptUploadScreen`, `HomeScreen`, `AnalyticsScreen`)
- UI pages: `lib/screens/*.dart` (e.g. `splash_screen.dart`, `home_screen.dart`, `script_upload_screen.dart`)

### Big-picture architecture (discoverable)
- Presentation layer: all UI is in `lib/screens/` and `lib/app/` using MaterialApp and custom theming.
- State management: `flutter_bloc` is used across screens (look for `import 'package:flutter_bloc/flutter_bloc.dart'` in `lib/screens/`).
- On-device ML: `assets/models/sentence_bert.tflite` is bundled and loaded via `tflite_flutter` in tests and likely in app code (see `test_basic_functionality.dart`, `simple_ai_test.dart`).
- Platform features: voice (`speech_to_text`), Bluetooth (`flutter_blue_plus`), and TTS (`flutter_tts`) are integrated — platform plugin registrants present in `windows/`, `macos/`, `linux/`.

### Developer workflows (commands & quick tips)
- Standard Flutter workflow applies. From project root (`confidant/`):

```powershell
# get deps
flutter pub get
# run on Windows desktop
flutter run -d windows
# build release for Android
flutter build apk --release
```

- Tests: there are quick test scripts at repo root (e.g. `simple_ai_test.dart`, `test_basic_functionality.dart`) but no test runner harness; run them via `flutter test` or execute individual Dart files for small ad-hoc checks. Example:

```powershell
flutter test test/widget_test.dart
dart run simple_ai_test.dart  # ad-hoc; use only for quick local checks
```

### Project-specific conventions and patterns
- UI-first structure: most logic is in widgets/screens; navigation uses `PageRouteBuilder` with custom transitions in `lib/app/confidant_app.dart` and `splash_screen.dart`.
- Asset-models: ML models live under `assets/models/` and are referenced directly (e.g. `assets/models/sentence_bert.tflite`) in tests; treat these as large binary assets that must be present for ML paths to work.
- Platform plugin expectations: the app expects platform plugins to be registered (see `windows/flutter/generated_plugin_registrant.cc`, `macos/Flutter/GeneratedPluginRegistrant.swift`) — avoid removing plugin entries.

### Integration points & external deps to watch
- tflite model loading: search for `sentence_bert.tflite` and `tflite_flutter` usage (tests reference it). Code changes affecting model I/O should preserve asset path and pubspec `assets:` entry.
- Microphone / speech: `speech_to_text` used; microphone permissions and platform wiring are required on mobile.
- Bluetooth: `flutter_blue_plus` appears in `test_haptic_audio.dart` and platform registrants; keep native platform setup in mind when altering Bluetooth flows.

### How to make small changes (examples)
- Adding a new screen: create `lib/screens/new_screen.dart`, add route/navigation via `ConfidantApp` or use `Navigator.push` with the existing `PageRouteBuilder` pattern to keep transitions consistent.
- Adding a new ML asset: place file under `assets/models/` and add the path to `pubspec.yaml` under `flutter: assets:`; update any tests that load the model.

### Files to inspect when debugging
- `lib/app/confidant_app.dart` — main navigation, theming, and UI layout patterns.
- `lib/screens/*` — individual pages and UI animations (transition patterns).
- `pubspec.yaml` — dependencies and assets (models & animations).
- `test_*.dart` & `simple_ai_test.dart` — examples of loading ML model and platform plugin usage.

### Constraints & non-obvious facts
- This repo is a Flutter app targeting multiple platforms; many tests and sample scripts assume the presence of desktop platform plugins. Running on a different target (e.g., web) may fail due to plugin platform implementations.
- There are no AGENT/CLAUDE/AGENTS convention files in the repo root — we create/update this file as the canonical guidance for coding agents.

If anything here is unclear or you want more detail (examples for modifying ML usage, bloc patterns, or test harnesses), tell me which area to expand and I will iterate.
# Copilot instructions for the Confidant codebase

Purpose: give coding agents the minimal, actionable context to be productive editing, testing, and extending this Flutter app.

Architecture (big picture)
- Feature-based layout: see `lib/features/` (ai, speech, audio, wearable, analytics). Each feature typically contains service classes (e.g. `*_service.dart`) and BLoC files (e.g. `*_bloc.dart`). Example: `lib/features/speech/speech_bloc.dart` (with `part` files for events/state).
- UI lives in `lib/screens/` and the app wiring in `lib/app/confidant_app.dart` and `lib/main.dart` (app entry point and theme).
- ML models and assets under `assets/models/` (e.g. `sentence_bert.tflite`, `vocab.txt`) and loaded by `lib/features/ai/model_loader.dart` / `ai_service.dart`.
- Data flow: microphone -> `speech_service` -> `speech_bloc` -> `ai_service`/`model_loader` -> `analytics` -> `audio_coach_service`/`wearable_service`.

Key files to inspect first
- `lib/main.dart` — app entry and theme.
- `lib/app/confidant_app.dart` — main screen/navigation structure.
- `IMPLEMENTATION_SUMMARY.md` — canonical high-level architecture and feature list.
- `pubspec.yaml` — dependencies (tflite, speech_to_text, flutter_bloc, flutter_tts, flutter_blue_plus, shared_preferences).
- Example BLoC usage: `lib/screens/script_upload_screen.dart` and `lib/screens/presentation_screen.dart` (they create and consume `SpeechBloc`).

Project conventions and patterns
- Feature-first: add new capabilities under `lib/features/<feature>/` with:
  - `<feature>_service.dart` for side-effects (IO, platform plugins)
  - `<feature>_bloc.dart` (+ `part` files) for state management
  - unit tests next to `test/` or at repo root (this project contains both `test/widget_test.dart` and several `test_*.dart` files at repo root).
- Naming: services end with `_service.dart`, blocs with `_bloc.dart`, screens with `_screen.dart`.
- BLoC details: blocs use `flutter_bloc` and are supplied to the widget tree via `BlocProvider(create: ...)`. Typical event dispatch: `context.read<SpeechBloc>().add(StartListening(...))` (see `presentation_screen.dart`).

Developer workflows (quick commands)
- Install deps: `flutter pub get` (project requires Flutter SDK; `environment.sdk` in `pubspec.yaml` points to ^3.7.0).
- Run app (device/emulator): `flutter run -d <device-id>` from repo root. Hot reload = `r`, hot restart = `R` in the running terminal.
- Run Android build (no macOS required): `flutter build apk --release` or use `android/gradlew.bat assembleRelease`.
- Run tests: `flutter test` (or `flutter test <path>` for a single test file). Many root-level test files exist (e.g. `test_basic_functionality.dart`), but canonical tests may be under `test/`.
- Linting/analysis: `flutter analyze` (project includes `analysis_options.yaml`).

Platform & integrations to be careful with
- On-device ML: `tflite_flutter` loads `assets/models/*.tflite`. Ensure assets are referenced in `pubspec.yaml` and model files are present.
- Microphone & speech: `speech_to_text` needs platform permissions. Look at Android `android/` and iOS `ios/Runner` manifests when debugging permission issues.
- Bluetooth/haptics: implemented with `flutter_blue_plus` and a `wearable_service` — requires testing on real devices.
- Text-to-Speech: `flutter_tts` used in `lib/features/audio/audio_coach_service.dart`.
- Persistent settings: `shared_preferences` used for small local state / analytics caching.

Editing guidance and quick patterns
- To add a feature: create `lib/features/<feature>/` with a `<feature>_service.dart` (platform + IO), `<feature>_bloc.dart` (events/state as `part` files), and screens under `lib/screens/` which consume the bloc via `BlocProvider`.
- For long-running or blocking ML tasks, use background/isolate-friendly patterns (this project emphasizes non-blocking UI in `IMPLEMENTATION_SUMMARY.md`).
- When changing model assets, update `pubspec.yaml` and run `flutter pub get` and a clean build: `flutter clean; flutter pub get`.

Examples to copy/paste
- Provide a Bloc to a screen (found in code):
  BlocProvider(create: (context) => SpeechBloc())

Where to look for tests and sim/dev helpers
- `test/widget_test.dart` for Flutter test setup.
- Root-level test files like `test_basic_functionality.dart` and `test_complete_app.dart` contain integration-style checks and imports of `lib/features/*` (use `flutter test <file>` to run individually).

What not to assume
- Do not assume cloud services: AI runs on-device (tflite) with fallbacks per `IMPLEMENTATION_SUMMARY.md`.
- Bluetooth and haptics only fully testable on physical devices.

If you need more detail
- Tell me which feature (speech, ai, wearable, audio, analytics) you want deeper pointers for and I will expand this file with call graphs, common functions, and example tests.

---
Please review these instructions and say which area you want expanded (architecture diagrams, call graph for a feature, or runnable test examples).
