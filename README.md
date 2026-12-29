<div align="center">

<h1>
  <img src="android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png" alt="CornerCut Logo" width="42" align="absmiddle" />&nbsp;
  CornerCut
</h1>

**Pure timing. Zero noise.**

An offline-first, precision 3×3 Rubik's Cube speedcubing timer for Android — built like a digital chronometer with official WCA TNoodle scrambles, a smoked-obsidian glass interface, and zero clutter.

<br />

[![Platform](https://img.shields.io/badge/Platform-Android-0E2A22?style=flat-square&logo=android&logoColor=00E5A0&labelColor=14161B)](android/)
[![Framework](https://img.shields.io/badge/Flutter-Dart%203.11%2B-0E2A22?style=flat-square&logo=flutter&logoColor=00E5A0&labelColor=14161B)](pubspec.yaml)
[![Puzzle](https://img.shields.io/badge/Puzzle-3%C3%973%20Only-1C1F26?style=flat-square&labelColor=14161B&color=00E5A0)](#current-status)
[![Scrambles](https://img.shields.io/badge/Scrambles-TNoodle%200.20.0-1C1F26?style=flat-square&labelColor=14161B&color=00E5A0)](#scrambles--2d-cube-net)
[![Release](https://img.shields.io/badge/Status-Pre--release%20%7C%20Unsigned-26200D?style=flat-square&labelColor=14161B&color=F5C518)](#current-status)
[![License](https://img.shields.io/badge/License-GPL--3.0-1C1F26?style=flat-square&labelColor=14161B&color=8B929E)](LICENSE)

<br />

[Status](#current-status) · [Features](#features) · [Tech Stack](#tech-stack) · [Architecture](#project-structure) · [Build From Source](#build-from-source) · [Roadmap](#roadmap) · [License](#license)

<br />

<img src="docs/assets/feature-graphic.png" alt="CornerCut — Precision 3x3 Speedcubing Chronometer" width="100%" />

</div>

---

## Current Status

> **Pre-release · Unsigned Build**
>
> CornerCut is **not signed yet** and has **not been published** to Google Play or GitHub Releases. Until the first stable signed release is available, you can **compile and install it yourself from source** using the steps in [Build From Source](#build-from-source).

| Area | Today | Planned |
| --- | --- | --- |
| **Supported puzzles** | **3×3 (`333`) only** | Additional WCA events in later releases |
| **Storage** | **100% local on-device** (SQLite via Drift) | **Hybrid local + online** (local remains source of truth) |
| **Competition** | Solo timing, records, and progression | **1v1 non-live (async) duels** first, followed by **live 1v1 duels** |
| **Release signing** | Debug-key signed release builds only | Proper signed stable release |

---

## Features

### Sacred Full-Screen Timer
- **Zero-pad touch timing:** Touch and hold anywhere (300 ms arming threshold), release to start, and tap anywhere (pointer down) to stop. No Start button, no pad constraints.
- **Multi-finger & gesture safety:** Tracks every active pointer and starts only when the last finger lifts. System-edge and Back gestures are ignored while arming, and Back is blocked while the clock is running.
- **WCA-style inspection (toggleable, on by default):** 15-second countdown with 8 s and 12 s alerts (haptic + visual), automatic `+2` past 15 s, and `DNF` past 17 s. Pressing Back during inspection cancels back to idle while keeping the current scramble.
- **Pure running state:** All scrambles, cube nets, reticles, hints, and stats vanish instantaneously (`0 ms`) while solving. Lifecycle handling cancels to idle if backgrounded before running, and prompts Keep / Discard if backgrounded mid-solve.
- **Inline results & PB celebrations:** Final time, PB badges (`New best`, `PB Ao5`, `PB Ao12`), signed delta vs previous `Ao5`, `+2` / `DNF` toggles, solve comments, and Delete with Undo all live directly on the timer screen alongside a live `AO5 / AO12 / BEST / MEAN / SOLVES` dock.
- **Bidirectional swipe navigation:** Swipe left from idle (outside Android's right system-edge Back zone) to open History; swipe right on History (when opened from Timer) to slide straight back with the same scramble.

### Scrambles & 2D Cube Net
- Powered by official **TNoodle-lib** (`org.worldcubeassociation.tnoodle:lib-scrambles:0.20.0`) on Android via a Kotlin `MethodChannel` (`com.manmit.cornercut/scramble`), running off the main thread with a lookahead queue.
- Never falls back to weak random-move strings: touch-to-start is blocked while loading and surfaces a clean retry state on error.
- Pure-Dart **2D cube net simulator** rendered beside the scramble; tap the net anytime to enlarge it in a floating modal, or tap overflowing sequences to view the full scramble.
- **Custom scramble editor:** Enter and validate your own 3×3 scramble with a live 2D net preview before timing.

### Home Launchpad
- Editorial greeting header (`GOOD MORNING` / `GOOD AFTERNOON` / `GOOD EVENING`), display name, live date and PB chase prompt, glowing mint-ringed avatar, and amber streak pill.
- **`DAILY FOCUS` card:** Living, liquid electric-mint wave progress tube (`today / 25`) with drifting micro-bubbles, sweeping shimmer sheen, calibrated ticks, and full reduced-motion support.
- Dominant emerald glass **`Start solving`** hero card and Quick Access bento (`History`, `Bests`, and coral `Duels · SOON` teaser).

### Dedicated History Explorer
- Frosted telemetry strip (`AO5`, `AO12`, `BEST`, `MEAN`, `SOLVES`) and a glowing **`TREND · LAST 30`** sparkline with layered PB markers.
- Search by comment or scramble, semantic filter chips (`All`, `PB`, `+2`, `DNF`, `Notes`), and a **`< X` / `> X`** time-cutoff filter dialog with quick presets.
- Switch between day-grouped **3-column grid** and **list** views, and toggle **Newest / Fastest** sorting.
- **Multi-select & bulk delete:** Long-press any solve (or tap the checklist button) to select multiple solves and delete them at once with Undo.
- **Floating `SolveDetailSheet`:** View solve time, `PERSONAL BEST` badge, right-aligned date and time, scramble with copy button, 2D cube net, editable note, `OK` / `+2` / `DNF` toggles, and Delete with Undo.

### Dedicated Bests & Records
- **Personal Record Ladder:** Glowing `BEST SINGLE` hero card (opens `SolveDetailSheet`), `BEST AO5` with inline struck dropped-solve breakdown, and `BEST MO3` / `AO12` / `AO50` / `AO100` cards. Every average card opens a glass window dialog whose individual solves can be inspected.
- **Sub-X Barriers:** Clean milestone chips from `Sub-30` to `Sub-8`, distinguishing Single vs `Ao5` breakthroughs.
- **Time Distribution Histogram:** Auto-scaled 5-bucket pace chart (p90 tail-clamped so single outliers never compress your distribution).
- **PB Single Progression:** Tappable ledger of every PB breakthrough with signed improvement deltas and dates.
- **Consistency & Volume:** Standard deviation (`σ`), longest streak, best day, total time solving, and `OK / +2 / DNF` clean-rate bar.

### Profile
- Social-style local profile with customizable cover banner, overlapping glowing-ring avatar, display name, `@username`, streak and total solve counts, quick 2×2 `STATS` snapshot, upcoming `WCA STATS · SOON` card, and persisted `Inspection` toggle.

### Design System & Engineering
- **Smoked-obsidian glass UI:** Custom `GlassPanel`, `AmbientBackdrop`, and `glassInputDecoration` primitives featuring translucent gradients, double-beveled specular hairline rims, selective `BackdropFilter` blur on hero/modal surfaces only (keeping dense grids fast), and zero pure black (`#000000`) or pure white (`#FFFFFF`).
- **Custom vector iconography:** 28 bespoke 24×24 duotone/monoline `CornerCutIcon` `CustomPainter` glyphs — zero Material `Icons.*` usages remain in `lib/`, allowing `MaterialIcons-Regular.otf` to tree-shake by **99.9%** (down to 1,420 bytes).
- **Root-overlay `CornerCutToast`:** Slide/fade/scale floating notifications with a live draining countdown bar, swipe-down dismiss, and deterministic auto-dismiss even with an `Undo` action.
- **Tiered PB celebrations:** Non-blocking animations for PB Single, PB Ao5, and PB Ao12 honoring system reduced-motion settings.
- **Adaptive Android launcher icon:** Supersampled chamfered 3×3 CornerCut emblem with API 26+ adaptive icon layers.
- **Exact arithmetic:** Raw solve times are stored in integer milliseconds; `Ao5` / `Ao12` / `Ao50` / `Ao100` / `Mo3` and means are computed in integer centiseconds with half-up rounding, truncating singles to hundredths before `+2`, counting `DNF` as worst, and rounding values over 10 minutes to whole seconds.

---

## Tech Stack

| Layer | Choice |
| --- | --- |
| **Platform** | Android (`minSdk` from Flutter, `targetSdk 36`, `applicationId: com.manmit.cornercut`) |
| **Framework** | Flutter (Dart SDK `^3.11.0`) |
| **UI & Typography** | `material_ui`, `lottie`, custom `GlassPanel` & `CornerCutIcon`, bundled `Nunito` + `JetBrains Mono` (OFL 1.1) |
| **State Management** | `flutter_riverpod` |
| **Local Database** | `drift` + `drift_flutter` (SQLite, `schemaVersion = 3`, UTC millisecond timestamps) |
| **Scrambler** | `org.worldcubeassociation.tnoodle:lib-scrambles:0.20.0` (Android Kotlin `MethodChannel`) |
| **Utilities** | `wakelock_plus`, `image_picker`, `path_provider`, `path`, `intl`, `uuid` |

---

## Project Structure

```text
cornercut/
├── android/                          # Android app (com.manmit.cornercut), TNoodle channel, adaptive icons
├── assets/
│   ├── fonts/                        # Bundled Nunito & JetBrains Mono fonts + OFL licenses
│   └── lottie/                       # Curated dark-theme animations (streak, PB, empty state)
├── docs/
│   └── assets/feature-graphic.png    # Repository banner
├── lib/
│   ├── main.dart                     # Bootstrap, portrait lock, ProviderScope
│   ├── app.dart                      # CornerCutApp theme & route transitions
│   ├── core/
│   │   ├── theme/                    # Design tokens, color palette, typography, ThemeData
│   │   ├── utils/                    # Time formatter, StatsCalculator, haptics/semantics
│   │   └── widgets/                  # GlassPanel, AmbientBackdrop, CornerCutIcon, CornerCutToast, ChunkyButton
│   ├── data/
│   │   ├── database/                 # Drift AppDatabase (v3), generated code, table schemas
│   │   ├── models/                   # Solve, Profile, AppSettings
│   │   └── repositories/             # SolveRepository, ProfileRepository, SettingsRepository
│   └── features/
│       ├── home/                     # Editorial launchpad, liquid Daily Focus tube, Quick Access
│       ├── timer/                    # State machine, TNoodle queue, CubeNetState, Timer & Scramble UI, PB overlays
│       ├── history/                  # Sparkline, search, filters, grid/list, multi-select, swipe-back
│       ├── bests/                    # Record ladder, Sub-X barriers, histogram, PB progression, consistency
│       └── profile/                  # Social-style Profile, EditProfileDialog, SolveDetailSheet
├── test/                             # Unit, repository, widget, and 360 dp @ 2.0x responsiveness tests
├── IMPORT-EXPORT-PLAN.md             # Research & plan for csTimer, CubeDesk, Twisty Timer & CornerCut JSON v1
├── PRD.md                            # Product requirements & long-term vision
├── SPEC.md                           # Phase 1 functional specification
└── UI-FLOW.md                        # Screen flow reference
```

---

## Build From Source

### Prerequisites
- Flutter SDK supporting Dart `^3.11.0`
- Android Studio / Android SDK (JDK 17)
- A physical Android phone (recommended for touch-timer feel) or an Android emulator

### 1. Clone and install dependencies
```bash
git clone https://github.com/manmit-s/chronospin.git
cd chronospin
flutter pub get
```

### 2. Run in development mode
```bash
flutter run
```

### 3. Build and install a release APK (unsigned / debug-key signed)
Release builds enable R8 minification and resource shrinking (`build/app/outputs/flutter-apk/app-release.apk`), currently signed with the local debug keystore until the first signed stable release:

```bash
flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

### 4. Regenerate Drift code (only after editing database tables)
```bash
dart run build_runner build --delete-conflicting-outputs
```

### 5. Run analyzer and tests
```bash
flutter analyze
flutter test
```

> **Note:** Local solve history is stored in `cornercut_db` on device under `com.manmit.cornercut`. Reinstalling an updated build with `adb install -r` keeps your solves and profile intact.

---

## Engineering Conventions

See [AGENTS.md](AGENTS.md) for repository rules:
- Import only `package:material_ui/material_ui.dart` for Material widgets, icons, and theme types — never import `package:flutter/material.dart`.
- Never suppress warnings with `// ignore:` or `// ignore_for_file:`. Keep `flutter analyze` completely clean.
- Keep timer state transitions, scramble validation, cube net simulation, and statistics calculations in pure Dart with unit tests.

---

## Roadmap

CornerCut is intentionally evolving step by step without sacrificing offline timer accuracy:

| Stage | Status | Focus |
| --- | --- | --- |
| **1. Offline 3×3 Core** | **Complete (Pre-release)** | Timer, WCA TNoodle scrambles, 2D net, Home, History, Bests, Profile, dark glass UI |
| **2. Data Portability** | **Planned** ([IMPORT-EXPORT-PLAN.md](IMPORT-EXPORT-PLAN.md)) | Import from csTimer (JSON/CSV), CubeDesk (JSON), Twisty Timer (TXT/CSV); export CornerCut JSON v1, csTimer JSON, CSV |
| **3. Hybrid Local + Online** | **Upcoming** | Accounts, cloud sync, conflict-safe backup while keeping the local database as the source of truth for timing |
| **4. 1v1 Non-Live Duels** | **Next social milestone** | Asynchronous same-scramble 1v1 duels with reveal after both finish, Follow relationships, and safety controls |
| **5. Live 1v1 Duels & More** | **Later** | Real-time 1v1 duels, WCA ID stat linking, additional puzzles beyond 3×3, first signed stable release |

See [PRD.md](PRD.md) for the broader product vision and trust/safety requirements before social features ship.

---

## License & Disclaimer

CornerCut is open-source software licensed under the **GNU General Public License v3.0 (GPL-3.0)** — see [LICENSE](LICENSE).

Third-party dependency and font notices are documented in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

CornerCut is **not affiliated with, sponsored by, or endorsed by the World Cube Association (WCA)**. Times recorded on a mobile device are unofficial.
