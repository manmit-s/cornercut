# CornerCut

CornerCut is an offline-first 3x3 Rubik's cube timer for Android, built with Flutter. It focuses on accurate timing, WCA-style random-state scrambles, and a distraction-free solving flow.

## Features

### Timer
- **Full-screen touch area:** Hold anywhere to arm the timer (300 ms threshold), release to start, and tap anywhere (on finger down) to stop. No pads or Start button.
- **Multi-finger handling:** Tracks active pointers and starts only when the last finger lifts. System-edge and back gestures are ignored before stopping.
- **Inspection (optional, on by default):** Countdown with 8 s and 12 s alerts (vibration and text), `+2` after 15 s, and `DNF` after 17 s.
- **Focus and lifecycle:** Hides distractions while solving, keeps the screen awake via `wakelock_plus`, blocks back gestures while running, cancels to idle if backgrounded before running, and prompts to keep or discard after stopping if backgrounded during a solve.

### Scrambles
- Uses **TNoodle-lib** (`org.worldcubeassociation.tnoodle:lib-scrambles:0.20.0`) on Android through a Kotlin `MethodChannel` (`com.manmit.cornercut/scramble`).
- Generates 3x3 scrambles off the main thread with a lookahead queue.
- Blocks touch-to-start while loading and displays a retry control on error rather than falling back to random-move scrambles.

### Statistics and Home
- Stores raw solve times in milliseconds and computes `Ao5` and `Ao12` using integer centisecond arithmetic (truncating singles to hundredths before `+2`, dropping best and worst, rounding half-up, counting `DNF` as worst, and returning `DNF` when two or more DNFs are in a window).
- Rounds singles and averages over 10 minutes half-up to whole seconds.
- Displays your active daily streak (local calendar days with at least one non-deleted solve), current `Ao5` with dropped-time breakdown, best single, and the five most recent solves.

### Result Screen
- Shows the final time, a `New best` indicator when applicable, the signed difference from your previous `Ao5`, the scramble, and current `Ao5` / `Ao12`.
- Lets you toggle `OK`, `+2`, or `DNF` (preselecting any inspection penalty), start the next solve, return home, or delete the solve with a 5-second undo window on Home.

### Profile and History
- Editable local display name (default: `Cuber`) and optional avatar image stored on device.
- Displays your streak, best single, best `Ao5`, best `Ao12`, and day-grouped solve history (newest first).
- Tapping any solve opens a detail bottom sheet to inspect metadata, change penalties, or delete.
- Includes a persisted `Inspection` toggle.

### Always-Dark Design
- Built with `material_ui` using CornerCut's dark palette, chunky pressed-ledge buttons, and bundled `Nunito` and `JetBrains Mono` fonts (tabular figures for times).
- Works entirely offline in airplane mode; all data is stored locally on device.

## Tech Stack

- **Platform:** Android (Dart SDK `^3.11.0`, Flutter)
- **UI:** `material_ui`, `lottie`
- **State management:** `flutter_riverpod`
- **Local database:** `drift` / `drift_flutter` (SQLite)
- **Scrambler:** `org.worldcubeassociation.tnoodle:lib-scrambles:0.20.0` (Kotlin `MethodChannel`)
- **Utilities:** `wakelock_plus`, `image_picker`, `path_provider`, `path`, `intl`, `uuid`
- **Typography:** Bundled `Nunito` and `JetBrains Mono` (SIL Open Font License 1.1)

## Project Structure

```text
lib/
├── main.dart                     # App bootstrap, portrait lock, ProviderScope
├── app.dart                      # CornerCut MaterialApp, theme, route transitions
├── core/
│   ├── theme/                    # Color, typography, and component theme tokens
│   ├── utils/                    # Time formatting, stats calculator, haptics/semantics
│   └── widgets/                  # Shared widgets (e.g. ChunkyButton)
├── data/
│   ├── database/                 # Drift database, generated code, table definitions
│   ├── models/                   # Domain models (Solve, Profile, AppSettings)
│   └── repositories/             # Solve, profile, and settings repositories
└── features/
    ├── home/                     # Home screen and derived home stats providers
    ├── timer/                    # Timer state machine, scramble queue, Timer & Result screens
    └── profile/                  # Profile screen, edit dialog, solve detail bottom sheet
```

## Getting Started

### Prerequisites
- Flutter SDK supporting Dart `^3.11.0`
- Android Studio / Android SDK and an Android device or emulator

### Setup

1. Clone the repository:
   ```bash
   git clone https://github.com/manmit-s/cornercut.git
   cd cornercut
   ```

2. Install dependencies:
   ```bash
   flutter pub get
   ```

3. Run on a connected Android device or emulator:
   ```bash
   flutter run
   ```

4. Build a release APK (R8 minification and resource shrinking enabled):
   ```bash
   flutter build apk --release
   ```

If you modify Drift table definitions, regenerate the database code:
```bash
dart run build_runner build --delete-conflicting-outputs
```

## Development

Run static analysis and the test suite:

```bash
flutter analyze
flutter test
```

Repository conventions (see `AGENTS.md`, `SPEC.md`, and `UI-FLOW.md`):
- Use `package:material_ui/material_ui.dart` for Material widgets, icons, and theme types (do not import `package:flutter/material.dart`).
- Keep `flutter analyze` clean without `// ignore:` or `// ignore_for_file:` suppressions.
- Keep timer and statistics logic pure Dart with no widget imports.

## Roadmap

| Phase | Scope |
|---|---|
| 1. Core (current) | Home, 3x3 timer, result flow, local profile, history, inspection setting |
| 2. Accounts | Sign-in, cloud sync, progress graphs |
| 3. Community | Following, scramble of the day, leaderboards, moderation tools |
| 4. Engagement | Asynchronous races, yearly recap, WCA account linking |
| 5. Later | Real-time duels, more events, Bluetooth timers, iOS |

See `PRD.md` for full roadmap details.

## License

CornerCut is licensed under the **GNU General Public License v3.0 (GPL-3.0)** — see [LICENSE](LICENSE).

Third-party libraries and font licenses are listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). CornerCut is not affiliated with or endorsed by the World Cube Association, and recorded times are unofficial.
