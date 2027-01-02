<div align="center">

<h1>
  <img src="android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png" alt="CornerCut Logo" width="42" align="absmiddle" />&nbsp;
  CornerCut
</h1>

**Pure timing. Zero noise.**

An offline-first, multi-event WCA speedcubing timer for Android — built like a digital chronometer with official WCA TNoodle scrambles, a smoked-obsidian glass interface, living motion design, and zero clutter.

<br />

[![Platform](https://img.shields.io/badge/Platform-Android-0E2A22?style=flat-square&logo=android&logoColor=00E5A0&labelColor=14161B)](android/)
[![Framework](https://img.shields.io/badge/Flutter-Dart%203.11%2B-0E2A22?style=flat-square&logo=flutter&logoColor=00E5A0&labelColor=14161B)](pubspec.yaml)
[![Puzzles](https://img.shields.io/badge/Puzzles-16%20WCA%20Events-1C1F26?style=flat-square&labelColor=14161B&color=00E5A0)](#current-status)
[![Scrambles](https://img.shields.io/badge/Scrambles-TNoodle%200.20.0-1C1F26?style=flat-square&labelColor=14161B&color=00E5A0)](#scrambles--puzzle-diagrams)
[![Release](https://img.shields.io/badge/Release-v1.0.1-0E2A22?style=flat-square&labelColor=14161B&color=00E5A0)](https://github.com/manmit-s/cornercut/releases/latest)
[![Website](https://img.shields.io/badge/Web-GitHub%20Pages-1C1F26?style=flat-square&labelColor=14161B&color=00E5A0)](https://manmit-s.github.io/cornercut/)
[![License](https://img.shields.io/badge/License-GPL--3.0-1C1F26?style=flat-square&labelColor=14161B&color=8B929E)](LICENSE)

<br />

[Status](#current-status) · [Features](#features) · [Website & Privacy](#website--privacy-policy) · [Import & Export](#import--export) · [Tech Stack](#tech-stack) · [Architecture](#project-structure) · [Build From Source](#build-from-source) · [Roadmap](#roadmap) · [License](#license)

<br />

<img src="docs/assets/feature-graphic.png" alt="CornerCut — Precision Speedcubing Chronometer" width="100%" />

</div>

---

## Current Status

> **v1.0.1 · Signed Release & CI/CD**
>
> Download the latest signed APK from [**GitHub Releases**](https://github.com/manmit-s/cornercut/releases/latest) or the [**CornerCut Website**](https://manmit-s.github.io/cornercut/). You can also review our [**Privacy Policy**](https://manmit-s.github.io/cornercut/privacy/) or compile from source below.

| Area | Today | Planned |
| --- | --- | --- |
| **Supported puzzles** | **16 official WCA events** (`3×3`, `2×2`, `4×4`, `5×5`, `3×3 OH`, `Pyraminx`, `Skewb`, `Megaminx`, `Square-1`, `Clock`, `6×6`, `7×7`, `3BLD`, `4BLD`, `5BLD`, `FMC`) | FMC move-count entry & further stats polish |
| **Algorithm library** | **119 verified CFOP cases · 444 built-in algs** (**PLL 21/79**, **OLL 57/209**, **F2L 41/156**) with procedural diagrams & custom algs | **ZBLL** (`SOON`) |
| **Data portability** | **Multi-event Import & Export** (CornerCut JSON, csTimer, CubeDesk, Twisty Timer, CSV) | Automatic cloud backup & sync |
| **Storage** | **100% local on-device** (SQLite via Drift, schema `v8`) | **Hybrid local + online** (local remains source of truth) |
| **Updates & Onboarding** | **Static `docs/meta.json` checker**, announcement sheet & editorial first-time setup | Expanded release tooling & Play Store rollout |
| **Competition** | Solo timing, records, and progression | **1v1 non-live (async) duels** first, followed by **live 1v1 duels** |
| **Distribution** | **Signed APK** via GitHub Actions Releases + **GitHub Pages** site & Privacy Policy | Google Play Store listing |

---

## Features

### Sacred Full-Screen Timer
- **Zero-pad touch timing:** Touch and hold anywhere (300 ms arming threshold), release to start, and tap anywhere (pointer down) to stop. No Start button, no pad constraints.
- **Multi-event switching:** Prominent **`Event Type - #×#`** frosted pill opens the `EventPickerSheet` with 13 primary WCA events plus expandable **More events** (`4BLD`, `5BLD`, `FMC`).
- **Multi-finger & gesture safety:** Tracks every active pointer and starts only when the last finger lifts. System-edge and Back gestures are ignored while arming, and Back is blocked while the clock is running.
- **WCA-style inspection (toggleable, on by default):** 15-second countdown with 8 s and 12 s alerts (haptic + visual), automatic `+2` past 15 s, and `DNF` past 17 s. Pressing Back during inspection cancels back to idle while keeping the current scramble.
- **Pure running state:** Smooth chrome fade-in/out transitions into a completely distraction-free clock while solving. Lifecycle handling cancels to idle if backgrounded before running, and prompts Keep / Discard if backgrounded mid-solve.
- **Inline glass results & PB celebrations:** Final time, PB badges (`New best`, `PB Ao5`, `PB Ao12`), signed delta vs previous `Ao5`, frosted `+2` / `DNF` / comment / delete action pills with Undo, and a live `AO5 / AO12 / BEST / MEAN / SOLVES` dock.
- **Bidirectional swipe navigation:** Swipe left from idle (outside Android's right system-edge Back zone) to open History; swipe right on History (when opened from Timer) to slide straight back with the same scramble.

### Scrambles & Puzzle Diagrams
- Powered by official **TNoodle-lib** (`org.worldcubeassociation.tnoodle:lib-scrambles:0.20.0`) on Android via a generalized Kotlin `MethodChannel` (`com.manmit.cornercut/scramble`) with `nextScramble` and `validateAndDrawScramble`, running off the main thread with per-event lookahead queues.
- Never falls back to weak random-move strings: touch-to-start is blocked while loading and surfaces a clean retry state on error.
- Pure-Dart **2D cube net simulator** (with per-sticker flip/wave refresh animation) for 3×3-based events (`3×3`, `3×3 OH`, `3BLD`, `FMC`) and TNoodle **SVG scramble diagrams** (`flutter_svg`) for every other WCA puzzle.
- Adaptive layout tiers for long sequences, including formatted 7-line **Megaminx** scrambles, plus tap-to-enlarge modals for both scramble text and diagrams.
- **Custom scramble editor:** Enter and validate your own scramble with a live diagram preview before timing.

### Launch Splash & Motion System
- **Cold-launch splash:** Dark Void native launch background (no white flash) into a 3-second **`"You Are"`** + animated 3D Rubik's Cube performing the **`R U R' U'`** ("Sexy Move") sequence.
- **Living Home motion:** 3D self-solving cube and periodic metallic sheen sweep on the `Start solving` hero card, animated amber streak flame, and a once-per-day full-screen **Streak Ignition** splash (deferred until Home is visible and persisted in Drift).
- **Subtle UI polish:** Liquid electric-mint `DAILY FOCUS` tube with a one-shot 100% goal rim glow sweep, staggered Profile entrance, Bests gleam accents, smooth History state transitions, and full reduced-motion support (`MediaQuery.disableAnimationsOf`).

### Navigation Shell & Floating Bottom Dock
- Persistent floating frosted glass dock: **`Home` | `History` | `Bests` | `Learn`**, backed by a declarative item list so future destinations can be added cleanly.
- Swipeable `PageView` backed by keep-alive wrappers and per-tab `TickerMode` so scroll position, filters, and search queries persist while hidden animations pause.
- Smooth 7-stop gradient veil underneath the dock with a single `sigma: 22` `BackdropFilter` inside the pill for crisp legibility at 120 Hz.
- Embedded `History`, `Bests`, and `Learn` tabs omit Back buttons; `TimerScreen` opens full-screen above the dock from Home's `Start solving` card (and `History` pushed from `Timer` keeps its Back button, swipe-back, and has no dock).
- Root-overlay `CornerCutToast` automatically clears the dock via `BottomDockScope`.

### Learn CFOP Algorithms
- Dedicated **`Learn`** tab featuring **PLL (21 cases · 79 algs)**, **OLL (57 cases · 209 algs)**, **F2L (41 cases · 156 algs)** — **119 cases / 444 mathematically verified built-in algorithms total** — plus a frosted **`ZBLL · SOON`** teaser card.
- **Procedural diagrams (zero image asset bloat):** Top-down **PLL** diagrams with curved permutation arrows, top-down **OLL** yellow orientation masks (`U=yellow, D=white, F=green, R=orange`), and isometric 3D **F2L** diagrams targeting the `FR` slot with `UB`/`UL` hidden edge color tabs.
- **Independent verification:** Every case defines its expected state independently of its algorithms; unit tests verify all 444 built-in sequences at each case's diagram angle and check for duplicates across rotations/specs.
- **Custom algorithms & progress:** Track `Not started` / `Learning` / `Mastered`, add personal notes, choose from 3–4 style-tagged built-in alternatives per case, copy-on-edit built-ins without losing defaults, add/edit/delete custom algorithms with Undo, and get live syntax errors plus non-blocking amber mismatch warnings when a custom sequence doesn't solve the case.
- **Fast lazy browsing:** Shape/group filter chips, search by name/number/moves, and `SliverList.builder`-backed grids for 120 Hz scrolling.

### Home Launchpad
- Editorial greeting header (`GOOD MORNING` / `GOOD AFTERNOON` / `GOOD EVENING`), display name, configurable **`Ready to chase <event>`** PB prompt (`focus_event`), glowing mint-ringed avatar (`Profile`), and animated amber **unified streak** pill (tappable to replay the streak splash).
- **`DAILY FOCUS` card:** Living, liquid electric-mint wave progress tube (`today / 25`) with drifting micro-bubbles, sweeping shimmer sheen, and calibrated ticks.
- Dominant emerald glass **`Start solving`** hero card and coral **`Duels · SOON`** Arena teaser.

### Dedicated History Explorer
- Clean header with compact **puzzle selector pill** and Start Timer action (no Back button as a dock tab; keeps the frosted Back button and swipe-back when pushed from `Timer`).
- Frosted telemetry strip (`AO5`, `AO12`, `BEST`, `MEAN`, `SOLVES`) and a glowing **`TREND · LAST 30`** sparkline with layered PB markers.
- Search by comment or scramble, semantic filter chips (`All`, `PB`, `+2`, `DNF`, `Notes`), and a **`< X` / `> X`** time-cutoff filter dialog with input validation and quick presets.
- **Multi-select & bulk delete:** Long-press any solve to select multiple solves and delete them at once with Undo.
- Glass empty state featuring an animated scrambling cube, plus a floating **`SolveDetailSheet`** with `PERSONAL BEST` badge, right-aligned date and time, scramble with copy button, 2D net / SVG diagram, editable note, `OK` / `+2` / `DNF` toggles, and Delete with Undo.

### Dedicated Bests & Records
- **Personal Record Ladder (per event):** Glowing `BEST SINGLE` hero card (opens `SolveDetailSheet`), `BEST AO5` with inline struck dropped-solve breakdown, and `BEST MO3` / `AO12` / `AO50` / `AO100` cards (`Ao50` trims 3 and `Ao100` trims 5 from each end under the common timer convention; `Ao5`/`Ao12` trim 1). Every average card opens a glass window dialog whose individual solves can be inspected.
- **Sub-X Barriers:** Per-event milestone chips across all 15 timed WCA events (hidden for `FMC` until move-count entry is supported), distinguishing Single vs `Ao5` breakthroughs.
- **Time Distribution Histogram:** Auto-scaled 5-bucket pace chart (p90 tail-clamped so outliers never compress your distribution).
- **PB Single Progression:** Tappable ledger of every PB breakthrough with signed improvement deltas and dates.
- **Consistency & Volume:** Standard deviation (`σ`), longest streak, best day, total time solving, and `OK / +2 / DNF` clean-rate bar.

### Profile & Settings
- Social-style local profile with customizable cover banner, overlapping avatar, display name, `@username`, compact event selector pill, unified streak and total solve counts, quick 2×2 `STATS` snapshot, and upcoming `WCA STATS · SOON` card.
- **Shareable Profile Card:** Export a **`1080×1350` PNG** card with optional cover banner, display name, toggleable `@handle`, chosen event's PB Single / `Ao5` / `Ao12`, streak, total solves, CornerCut mark, and `manmit-s.github.io/cornercut` footer.
- Centralized **`SETTINGS`** section featuring:
  - Persisted **`Inspection`** toggle
  - Configurable **`PB to chase`** event selector (`focus_event`)
  - **`Import solves`** and **`Export solves`** dialogs

### Design System & Engineering
- **Smoked-obsidian glass UI:** Custom `GlassPanel`, `GlassIconButton`, `GlassActionButton`, `AmbientBackdrop`, and `glassInputDecoration` primitives featuring translucent gradients, double-beveled specular hairline rims, selective `BackdropFilter` blur on hero/modal surfaces only (keeping dense grids fast), and zero pure black (`#000000`) or pure white (`#FFFFFF`).
- **Custom vector iconography:** **37 bespoke** 24×24 duotone/monoline `CornerCutIcon` `CustomPainter` glyphs — zero Material `Icons.*` usages remain in `lib/`.
- **Root-overlay `CornerCutToast`:** Slide/fade/scale floating notifications with a live draining countdown bar, swipe-down dismiss, and deterministic auto-dismiss even with an `Undo` action.
- **Adaptive Android launcher icon:** Supersampled chamfered 3×3 CornerCut emblem with API 26+ adaptive icon layers.
- **Exact arithmetic & 15k-solve performance:** Raw solve times are stored in integer milliseconds; averages and means use zero-allocation `Int32List` loops with integer centisecond half-up rounding, truncating singles to hundredths before `+2`, counting `DNF` as worst, and rounding values over 10 minutes to whole seconds. History day sections flatten into a single lazy `SliverList.builder`, and `activeStatsSummaryProvider` caches summaries so 15,000+ solves scroll smoothly at 120 Hz.

---

## Website & Privacy Policy

A standalone **Next.js** static site lives in [`website/`](website/) and deploys automatically to **GitHub Pages** via [`.github/workflows/deploy-pages.yml`](.github/workflows/deploy-pages.yml):

- **Landing page:** `https://manmit-s.github.io/cornercut/` — smoked-obsidian glass UI matching the app, self-hosted `Nunito` + `JetBrains Mono` fonts, optimized WebP store shots from [`docs/assets/`](docs/assets/), and a live **Install Latest APK** button sourced from GitHub Releases.
- **Privacy Policy:** `https://manmit-s.github.io/cornercut/privacy/` — plain-English, Play Store-ready disclosure covering local SQLite storage, zero tracking, and the read-only `docs/meta.json` check.
- **Static manifest:** `docs/meta.json` is served at both `raw.githubusercontent.com` and `/cornercut/meta.json` so updating announcements never overwrites the site.

```bash
cd website
npm ci
npm run dev     # local preview at http://localhost:3000/
npm run build   # static export to website/out/
```

---

## Import & Export

Centralized inside **`Profile → SETTINGS`**, with per-puzzle selection and **`Select all` / `Deselect all`** toggles for both importing and exporting.

| Direction | Formats | Highlights |
| --- | --- | --- |
| **Import** | **CornerCut JSON**, **csTimer JSON**, **csTimer CSV**, **CubeDesk JSON**, **Twisty Timer** (7-column backup & 3/4-column `"For other timers"` `.txt` export) | Background isolate parsing, automatic format detection, cross-event deduplication (ID-less penalty-mismatch protection keeps local penalties by default with an opt-in override), and atomic batch insert |
| **Export** | **CornerCut JSON v2** (recommended: solves + optional Learn progress, custom algs, and name/`@handle`; v1 compatible), **csTimer JSON** (per-event sessions with `stat`/`date` metadata for `cstimer.net` & CubeDesk), **CSV Spreadsheet** | Prompt-free Android backups saved to **`Downloads/CornerCut/backups/`** via `MediaStore.Downloads` with sanitized timestamped filenames (`cornercut_<scope>_YYYYMMDD_HHmmss.<ext>`); Android Auto Backup & device-to-device transfer are disabled to match the privacy policy |

---

## Tech Stack

| Layer | Choice |
| --- | --- |
| **Platform** | Android (`minSdk` from Flutter, `targetSdk 36`, `applicationId: com.manmit.cornercut`) |
| **Framework** | Flutter (Dart SDK `^3.11.0`) |
| **UI & Typography** | `material_ui`, `lottie`, `flutter_svg`, custom `GlassPanel` & `CornerCutIcon`, bundled `Nunito` + `JetBrains Mono` (OFL 1.1) |
| **State Management** | `flutter_riverpod` |
| **Local Database** | `drift` + `drift_flutter` (SQLite, **`schemaVersion = 8`**, UTC ms timestamps, composite event index, `alg_case_progress`, `custom_algs`, onboarding & `meta.json` cache fields) |
| **Android Channels** | `com.manmit.cornercut/scramble` (TNoodle `0.20.0`), `com.manmit.cornercut/storage` (`MediaStore.Downloads` backups & HTTPS `openUrl`) |
| **CI/CD & Web** | GitHub Actions (`ci.yml`, `release.yml`, `deploy-pages.yml`), Next.js static export (`website/`) on GitHub Pages |
| **Utilities** | `wakelock_plus`, `image_picker`, `file_picker`, `share_plus`, `path_provider`, `path`, `intl`, `uuid` |

---

## Project Structure

```text
cornercut/
├── .github/workflows/                # ci.yml (lint/test), release.yml (signed APK), deploy-pages.yml (website & meta.json)
├── android/                          # Android app (com.manmit.cornercut), TNoodle, MediaStore & release signing config
├── assets/
│   ├── fonts/                        # Bundled Nunito & JetBrains Mono fonts + OFL licenses
│   └── lottie/                       # Curated dark-theme animations (streak, PB, empty state)
├── docs/
│   ├── meta.json                     # Static update & announcement manifest
│   ├── assets/                       # Feature graphic & high-res store shots
│   └── archive/                      # Historical Phase 1 SPEC & Import/Export plan
├── website/                          # Standalone Next.js static site & Privacy Policy (GitHub Pages)
├── lib/
│   ├── main.dart                     # Bootstrap, portrait lock, LaunchSplashGate, OnboardingGate, ProviderScope
│   ├── app.dart                      # CornerCutApp theme & route transitions
│   ├── core/
│   │   ├── models/                   # WcaEvent catalog (16 events) & scramble formatting
│   │   ├── theme/                    # Design tokens, color palette, typography, ThemeData
│   │   ├── utils/                    # Time formatter, StatsCalculator, haptics/semantics
│   │   └── widgets/                  # GlassPanel, EventPickerSheet, CornerCutIcon (37 glyphs), Toast, StreakFlame
│   ├── data/
│   │   ├── database/                 # Drift AppDatabase (v8), generated code, idempotent migrations
│   │   ├── models/                   # Solve, Profile, AppSettings, AlgProgress, CustomAlg
│   │   └── repositories/             # SolveRepository, ProfileRepository, SettingsRepository, AlgRepository
│   └── features/
│       ├── launch/                   # 3s "You Are" + R U R' U' cold-launch splash overlay
│       ├── onboarding/               # Editorial first-time setup with living cube & cubing quotes
│       ├── updates/                  # Static meta.json fetcher, bell icon & announcements sheet
│       ├── shell/                    # AppShell (Home | History | Bests | Learn glass dock)
│       ├── home/                     # Editorial launchpad, liquid Daily Focus tube, 3D cube, streak splash
│       ├── timer/                    # State machine, per-event TNoodle queues, 2D net & SVG diagrams, PB overlays
│       ├── history/                  # Lazy SliverList, sparkline, search, filters, multi-select, swipe-back
│       ├── bests/                    # Record ladder, Sub-X barriers, histogram, PB progression, consistency
│       ├── learn/                    # Verified PLL (21/79), OLL (57/209), F2L (41/156) browsers, diagrams, custom algs, ZBLL teaser
│       ├── profile/                  # Profile, Settings, EditProfileDialog, ShareProfileCardSheet, SolveDetailSheet
│       └── data_transfer/            # Multi-event importers, exporters, MediaStore save service, dialogs
├── test/                             # Unit, migration, repository, widget, and 360 dp @ 2.0x tests
├── PRD.md                            # Product requirements & long-term vision
└── UI-FLOW.md                        # Current screen flow & visual design reference
```

---

## Build From Source

### Prerequisites
- Flutter SDK supporting Dart `^3.11.0`
- Android Studio / Android SDK (JDK 21 recommended for AGP 9.3)
- A physical Android phone (recommended for touch-timer feel) or an Android emulator

### 1. Clone and install dependencies
```bash
git clone https://github.com/manmit-s/cornercut.git
cd cornercut
flutter pub get
```

### 2. Run in development mode
```bash
flutter run
```

### 3. Build and install a release APK
Release builds enable R8 minification and resource shrinking (`build/app/outputs/flutter-apk/app-release.apk`). When `android/key.properties` is present, Gradle signs with your release keystore; otherwise it falls back to debug keys so open-source builds compile out of the box:

```bash
flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

> **Note:** Upgrading from a debug-signed build to a release-signed APK requires exporting your solves first (`Profile → Settings → Export solves`), uninstalling the debug-signed app, installing the signed APK, and importing your backup.

### 4. Regenerate Drift code (only after editing database tables)
```bash
dart run build_runner build --delete-conflicting-outputs
```

### 5. Run analyzer and tests
```bash
flutter analyze
flutter test
```

> **Note:** Local solve history is stored in `cornercut_db` on device under `com.manmit.cornercut`. Reinstalling an updated build with `adb install -r` keeps your solves, settings, and profile intact.

---

## Engineering Conventions

See [AGENTS.md](AGENTS.md) for repository rules:
- Import only `package:material_ui/material_ui.dart` for Material widgets, icons, and theme types — never import `package:flutter/material.dart`.
- Never suppress warnings with `// ignore:` or `// ignore_for_file:`. Keep `flutter analyze` completely clean.
- Keep timer state transitions, scramble validation, cube net simulation, statistics calculations, and import/export parsers in pure Dart with unit tests.

---

## Roadmap

CornerCut is intentionally evolving step by step without sacrificing offline timer accuracy:

| Stage | Status | Focus |
| --- | --- | --- |
| **1. Offline Multi-Event Core** | **Complete (`v1.0.0`)** | 16 WCA events, TNoodle scrambles & SVG diagrams, launch splash & motion system, Home, History, Bests, Profile, dark glass UI |
| **2. Data Portability** | **Complete (`v1.0.0` / `v1.0.1`)** | Multi-event Import & Export ([docs/archive/IMPORT-EXPORT-PLAN.md](docs/archive/IMPORT-EXPORT-PLAN.md)) for CornerCut JSON v2 (solves + optional Learn & profile text, v1 compatible), csTimer, CubeDesk, Twisty Timer & CSV with sanitized `Downloads/CornerCut/backups/` saves and penalty-mismatch dedup |
| **3. Learn CFOP & 120 Hz Perf** | **Complete (`v1.0.0` / `v1.0.1`)** | Floating 4-tab dock (`sigma: 22` pill frost + gradient veil), lazy History slivers, zero-alloc stats, and **119 verified PLL / OLL / F2L cases (444 built-in algs)** with custom algs & procedural diagrams |
| **4. Release, Updates & Web** | **Complete (`v1.0.0` / `v1.0.1`)** | Signed release CI/CD (`release.yml`), editorial onboarding, static `docs/meta.json` announcements, Next.js GitHub Pages site & Privacy Policy |
| **5. Accuracy & Polish** | **Complete (`v1.0.1`)** | Common timer convention `Ao50`/`Ao100` trim (3/5 per end, not a WCA rule), per-event `Sub-X` barriers (hidden for `FMC`), shareable `1080×1350` profile card PNG, ID-less penalty-mismatch dedup (local kept by default), Android Auto Backup & D2D transfer disabled *(open issue: Android 12 / 60 Hz dock lag profiling)* |
| **6. Hybrid Local + Online** | **Upcoming** | Accounts, cloud sync, conflict-safe backup while keeping the local database as the source of truth for timing |
| **7. 1v1 Non-Live Duels** | **Next social milestone** | Asynchronous same-scramble 1v1 duels with reveal after both finish, Follow relationships, and safety controls |
| **8. Live 1v1 Duels & Expansion** | **Later** | Real-time 1v1 duels, WCA ID stat linking, ZBLL expansion, Google Play Store launch |

See [PRD.md](PRD.md) for the broader product vision and trust/safety requirements before social features ship.

---

## License & Disclaimer

CornerCut is open-source software licensed under the **GNU General Public License v3.0 (GPL-3.0)** — see [LICENSE](LICENSE).

Third-party dependency and font notices are documented in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

CornerCut is **not affiliated with, sponsored by, or endorsed by the World Cube Association (WCA)**. Times recorded on a mobile device are unofficial.
