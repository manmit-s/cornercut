# Phase 1 Rewrite Plan — CornerCut (Android, Flutter)

> **Scope:** Phase 1 only (`SPEC.md` + `UI-FLOW.md`), Android-only, offline-first, full-screen touch timer (no pads). App name: **CornerCut** (package ID unchanged for now).
> **Status:** Updated for the CornerCut art direction and streak spec.

---

## 1. Existing Project Audit

### What Works (Partially or Structurally)
- **`lib/core/database/local_database.dart` & `lib/features/history/data/repositories/solves_repository.dart`**: Basic `sqflite` CRUD (`saveSolve`, `getSolves`, `deleteSolve`, `clearAll`) works for reading/writing solve rows locally, though it uses `sqflite` instead of Drift and lacks `Profile`, `Settings`, `updatedAt`, `deletedAt`, and UTC normalization.
- **`lib/features/history/domain/solve.dart`**: Defines `Penalty` (`none`, `plus2`, `dnf`), `Solve`, UUID generation, and `+2` adjustment (`effectiveTime`), though it stores `Duration` rather than integer `rawMs` and lacks `event`, `updatedAt`, and `deletedAt`.
- **`lib/features/history/presentation/providers/history_providers.dart` (`profileStatsProvider`)**: Sliding-window search for `BestAo5` and `BestAo12` exists and handles `> 1` DNF as invalid (`null`), though its averaging math and formatting have bugs (detailed below).
- **`lib/features/profile/presentation/providers/profile_providers.dart`**: `image_picker` gallery selection with a 2 MB size limit works at runtime, though the file path is only stored in memory (`StateNotifier<File?>`) and not persisted across restarts.
- **`lib/features/timer/presentation/widgets/scramble_net.dart`**: Clean `CustomPainter` (`_NetPainter`) that renders a 2D 3x3 cube net via `cuber` (not part of Phase 1 specs, see "Worth Keeping").
- **`android/` scaffolding (`android/app/build.gradle.kts`, `android/app/src/main/kotlin/com/example/chronospin/MainActivity.kt`)**: Standard Flutter Android Kotlin setup ready for a platform channel. *(Note: working tree currently has uncommitted Gradle/AGP version bumps in `android/settings.gradle.kts`, `android/gradle.properties`, `android/app/build.gradle.kts`, `android/gradle/wrapper/gradle-wrapper.properties`, `analysis_options.yaml`, and `pubspec.lock`.)*

### What Is Broken (Bugs & Spec Violations)
- **Startup & Out-of-Scope Dependencies (`lib/main.dart`, `pubspec.yaml`, `.env`)**:
  - `main.dart` loads `.env` and calls `Supabase.initialize(...)` at launch; `SPEC.md` §2 explicitly excludes login/cloud in Phase 1 and requires offline-first startup.
  - `pubspec.yaml` pulls in unused/out-of-scope packages (`supabase_flutter`, `flutter_dotenv`, `fl_chart`, `flutter_svg`, `google_fonts`, `sqflite`, `shared_preferences`, `cuber`).
  - Unused placeholder/legacy UI exists in `lib/features/algorithms/presentation/pages/algorithms_page.dart` and `lib/core/presentation/widgets/app_drawer.dart` (stubbed Donate/About TODOs, disabled Export/Import, drawer-based settings).
- **Broken Test Suite (`test/widget_test.dart`)**:
  - Still contains Flutter's default counter template (`find.text('0')`, tapping `Icons.add`), which does not match `ChronoSpinApp`. Zero unit tests exist for timer transitions, averages, formatting, or inspection penalties.
- **Timer State Machine & Gestures (`lib/features/timer/presentation/pages/timer_page.dart`, `lib/features/timer/presentation/providers/timer_providers.dart`, `lib/features/timer/presentation/widgets/timer_display.dart`)**:
  - **No `holding` state or 300 ms hold threshold:** `TimerState` omits `holding`. `_handleHoldStart()` jumps straight to `TimerState.ready` on `onLongPressDown` with zero hold delay.
  - **GestureDetector instead of raw `Listener`:** Uses `onLongPressDown`, `onLongPressUp`, and `onTap`, causing gesture-arena delays, no multi-finger release tracking (last finger lifted), no edge/back-button exclusion, and requiring a full tap (`down` + `up`) to stop instead of stopping immediately **on finger down**.
  - **Inaccurate inspection timer:** Uses `Timer.periodic(1s)` decrementing an `int` instead of a `Stopwatch`, making `15.00 s` / `15.01 s` / `17.01 s` boundaries impossible to measure. It defaults to `enabled: false` (SPEC requires `true`), auto-saves a `0 ms` DNF and resets to `idle` on `< -2`, cancels inspection if tapped, emits no 8 s / 12 s alerts, and shows `"HOLD TO START"` during `idle` even when inspection is enabled.
  - **Missing `wakelock_plus` & background handling:** Screen is not kept awake during inspection/solving, and there is no `AppLifecycleState` check to flag backgrounded solves.
  - **Wrong animations & back navigation:** Uses `AnimatedOpacity` (200 ms) during timer transitions (UI-FLOW requires instant transitions) and deprecated `PopScope.onPopInvoked` (silently resets instead of navigating Home before running and blocking while running). Also has a duplicate `_inspectionTicker?.cancel()` call in `dispose()`.
  - **No Result screen:** Stopping stays on `TimerPage` and requires another tap to reset.
- **Statistics & Formatting (`lib/features/history/presentation/providers/history_providers.dart`, `lib/features/history/presentation/pages/history_page.dart`, `lib/features/timer/presentation/widgets/timer_display.dart`)**:
  - **`sessionStatsProvider` mishandles DNF:** Computes `Ao5`/`Ao12` using `effectiveTime.inMilliseconds`, treating a `DNF` solve as `0 ms` (or its raw time) instead of worst/infinity, and never returns `"DNF"` for 2+ DNFs. Also returns a map missing `"Count"` when `history.isEmpty`, and uses `"-"` instead of `"--"`.
  - **Wrong rounding/truncation:** Uses floating-point division and `.floor()` on raw milliseconds instead of truncating each solve to integer centiseconds first and rounding averages to the nearest hundredth (`SPEC.md` §6).
  - **Missing `> 10 min` whole-second rounding:** Duplicated `_formatTime`/`_formatDuration` helpers across `timer_display.dart`, `history_page.dart`, `history_providers.dart`, and `profile_page.dart` never round times over 10 minutes to whole seconds.
  - **`HistoryPage` mismatches Phase 1:** Displays `DNF` solves as `"0.00"` in red, `clearSession()` deletes the entire `solves` table across all puzzles, and includes a `"Generate Demo Data"` button. Phase 1 places history inside `Profile` rather than a separate `HistoryPage`.
- **Scrambles (`lib/features/timer/presentation/providers/timer_providers.dart`)**:
  - Generates naive random-move strings checking only `move == lastMove` (allowing `R L R` redundancies and failing WCA random-state scrambles). `SPEC.md` §8 forbids random-move substitutes. Also has an unused `package:cuber/cuber.dart` import (`analysis_output_2.txt`).
- **Profile (`lib/features/profile/presentation/pages/profile_page.dart`, `lib/features/profile/presentation/providers/profile_providers.dart`)**:
  - Hardcodes `"SpeedCuber99"`, `"PRO MEMBER"`, `"🇺🇸"`, `"Synced 2m ago"` / `"Sync Now"`, and `NetworkImage('https://i.pravatar.cc/300')` (breaks in airplane mode).
  - Includes out-of-scope Phase 2+ widgets (`_PerformanceGraph`, `_ActivityHeatmap`), `print()` debug calls, and omits editable name, persisted avatar, day-grouped history, `Solve detail` bottom sheet, and the `Inspection` toggle.
- **Design Tokens & Screens (`lib/core/theme/app_theme.dart`)**:
  - Uses pure black / `#121212` / `#1E1E1E` with Cyan/Yellow/Monochrome accents and `GoogleFonts.outfitTextTheme` instead of `#101218` / `#1B1F2A` / `#2A3040` / `#FFB020` and bundled `IBM Plex Sans` with `FontFeature.tabularFigures()`.
  - `HomeScreen` and `ResultScreen` do not exist yet.

### Worth Keeping
- **Android Gradle / Kotlin project setup (`android/`)** as the host for the Phase 1 Android build and Kotlin scramble `MethodChannel` (after reviewing/cleaning up the uncommitted Gradle changes).
- **`Penalty` / `Solve` domain intent (`lib/features/history/domain/solve.dart`)** as conceptual reference when creating the Drift-backed `Solve` model (`rawMs`, UTC timestamps, `deletedAt`).
- **2 MB avatar check (`lib/features/profile/presentation/providers/profile_providers.dart`)** to reuse (without `print()`) when persisting avatars locally.
- **`ScrambleNet` (`lib/features/timer/presentation/widgets/scramble_net.dart`)** — optional to archive/keep outside Phase 1 UI if you plan to reintroduce a 2D scramble preview in a later phase, since it is excluded from Phase 1 `SPEC.md` and `UI-FLOW.md`.

---

## 2. Conflicts and Unclear Points in `PRD.md`, `SPEC.md`, and `UI-FLOW.md`

Per `SPEC.md` ("If something is not specified here, ask. Don't guess") and `UI-FLOW.md` ("SPEC decides behaviour; this file decides how it looks. If they conflict, ask"), please confirm the following before implementation:

1. **Scramble engine license decision (`PRD.md` §10 vs `SPEC.md` §8 & §11):**
   - `PRD.md` §10 leaves open-source (`GPL-3.0`, required if bundling `TNoodle-lib`) vs closed-source (`min2phase` MIT port or `cubing.js` MPL) undecided, while `SPEC.md` §8 says *"Confirm the licence decision (PRD section 10) before adding it"* and §11 requires a release build to generate scrambles on a real phone.
   - **Question:** Are we going with `GPL-3.0` + `TNoodle-lib` over a Kotlin `MethodChannel`, or a permissive/closed-source alternative such as an MIT-licensed `min2phase` port?
2. **Inspection countdown, `+2` / `DNF` threshold behavior, and cancellation (`SPEC.md` §5 vs `UI-FLOW.md` §3–4):**
   - `UI-FLOW.md` §4 shows `countdown` (`holding: countdown or 0.00`, `ready: countdown or 0.00`) and `"Past 15 s show '+2'; past 17 s show 'DNF'"`.
   - **Questions:**
     - When inspection is ON, should `holding` and `ready` keep displaying the inspection countdown (or `+2` / `DNF`), and show `0.00` only when inspection is OFF?
     - If inspection crosses `17.00 s` while still in `inspection` (or while `holding`/`ready`), does it stay on Timer showing `"DNF"` until the user starts & stops (or finishes holding) and then save as `DNF`, OR auto-abort straight to `Result` as `DNF` at `17.01 s`? (`SPEC.md` says *"Start after more than 15 s: +2. More than 17 s: DNF"*, which implies starting is still allowed and tagged `DNF`.)
     - If the user presses Back during `inspection` / `holding` / `ready`, should it go directly to `Home`, or first cancel inspection back to `idle`?
3. **Result screen save timing & penalty pre-selection (`SPEC.md` §5 vs `UI-FLOW.md` §3–4, §6):**
   - `SPEC.md` §5 ends at `stopped | result saved | idle`, while `UI-FLOW.md` §3–4 route `Timer --stop--> Result` with `OK / +2 / DNF`, `Delete solve` (`"Solve deleted · Undo"` for 5 s), `Next solve`, and `Done`.
   - **Questions:**
     - Should the solve be saved to Drift immediately upon `stopped` (transitioning to `Result`), so `OK / +2 / DNF` updates that row and `Delete solve` soft-deletes it with 5 s Undo? (Matches `UI-FLOW.md` §6 *"Couldn't save this solve. Try again."* cleanly.)
     - If inspection triggered `+2` or `DNF`, should that penalty start pre-selected on `Result` while still allowing manual override?
     - After tapping `Delete solve` on `Result`, should the app return to `Home` (or `Timer`) and show `"Solve deleted · Undo"` there?
4. **Inspection alerts & haptics (`SPEC.md` §5 vs `UI-FLOW.md` §4–5):**
   - `SPEC.md` §5 says `"Alerts at 8 s and 12 s (vibration or sound, plus text)"`; `UI-FLOW.md` §4 says `"show '8 seconds' / '12 seconds', with vibration"` and §5 says `"Vibrate once on ready, on start and on stop."`
   - **Question:** For Phase 1, should 8 s / 12 s alerts be **vibration + text** only (no sound files), and should `"8 seconds"` / `"12 seconds"` text stay visible until the next alert/state change or auto-hide after e.g. 1.5 s?
5. **DNF averages vs missing statistics (`SPEC.md` §4 & §6 vs `UI-FLOW.md` §4):**
   - `SPEC.md` §4 says *"Missing statistics show `--`"*, while §6 says *"Two or more DNFs: DNF"*.
   - **Question:** When `>= 5` (or `>= 12`) solves exist, and the current or *all* windows have `>= 2` DNFs, should `Current Ao5` / `Best Ao5` / `Best Ao12` display `DNF` (standard cubing behavior) or `--`?
   - Also, for `+2` solves in lists and the Home `(9.00) 10.00 ...` breakdown, should `+2` display as `14.34+` (WCA notation) or `14.34 (+2)`?
6. **Exact rounding & `> 10 min` formatting (`SPEC.md` §6 & §10):**
   - **Question:** For `Ao5`/`Ao12` rounding to the nearest hundredth in integer centiseconds, confirm standard half-up (`(sum + count ~/ 2) ~/ count`). And for times over 10 minutes (`"Over 10 minutes, round to whole seconds"`), confirm format is `m:ss` (e.g., `10:05`, no `.00`), and that `Ao5`/`Ao12` averages over 10 minutes also round to whole seconds.
7. **Backgrounding during a solve (`SPEC.md` §5):**
   - `SPEC.md` §5 says *"If the app is backgrounded during a solve, flag it and ask the user to keep or discard."*
   - **Question:** When `AppLifecycleState.paused`/`hidden` occurs while `running`, should the `Stopwatch` keep running until the user returns & stops (or be paused on background and prompt `"Keep"` / `"Discard"` immediately upon resuming)? Also, does this apply only to `running` (not `inspection`)?
8. **Scramble loading/refresh & `ScrambleNet` (`UI-FLOW.md` §4 & §6, `SPEC.md` §8):**
   - `UI-FLOW.md` §6 says `"Scramble loading: 'Getting scramble…' and disable Start."`
   - **Questions:**
     - Since `Timer` has no Start button, should a scramble loading state disable `"Start solving"` on `Home` and/or block touch-to-start on `Timer` until a scramble is ready?
     - Should the `Timer` screen allow manually refreshing/skipping the current scramble before inspection/start?
     - Confirm that the existing `ScrambleNet` 2D preview is intentionally omitted in Phase 1 (`UI-FLOW.md` §4 does not include it).
9. **Home & Result details (`UI-FLOW.md` §4):**
   - **Questions:**
     - On `Result`, are the displayed `Ao5` and `Ao12` the *current* averages including the solve just completed (showing `--` when `< 5` or `< 12` solves)?
     - On `Home`, should tapping one of the `Recent solves` (up to 5) open the `Solve detail` bottom sheet (same as `Profile`)?
     - What default `displayName` (e.g. `"Cuber"` or `"Guest"`) and default avatar placeholder should a brand-new local `Profile` use?
     - Confirm the `Solve detail` bottom sheet and day-grouped `history` on `Profile` from `UI-FLOW.md` §4 are approved additions to `SPEC.md` §4.
10. **App title & repository cleanup (`PRD.md` §10, `UI-FLOW.md` §4):**
    - `UI-FLOW.md` §4 titles Home `"Cube Timer"` while `PRD.md` §10 lists App name as an open decision and the repo is `chronospin`. Which title should appear on Home?
    - Confirm whether we should keep the non-Android platform folders (`ios/`, `linux/`, `macos/`, `web/`, `windows/`) untouched or delete them for this Android-only Phase 1 rewrite, and whether to keep or revert the currently uncommitted `android/` Gradle/AGP 9.3.1 edits before creating the rewrite branch.

---

## 3. Proposed Folder Structure & Numbered Task List

### Proposed Folder Structure
Strictly aligned with `SPEC.md` §3 (`lib/core`, `lib/features/{home,timer,profile}`, `lib/data`), placing the Result flow inside `lib/features/timer/` to keep the three feature roots exact:

```text
assets/
├── fonts/
│   ├── Nunito-*.ttf + OFL license
│   └── JetBrainsMono-*.ttf + OFL license
└── lottie/
    ├── streak_flame.json
    ├── new_best.json
    └── empty_state.json

lib/
├── main.dart                                  # WidgetsFlutterBinding, portrait lock, ProviderScope
├── app.dart                                   # MaterialApp ("CornerCut"), AppTheme, 150 ms reduced-motion fade route helper
├── core/
│   ├── theme/
│   │   └── app_theme.dart                     # All colour, typography (Nunito + JetBrains Mono tabular), 16px cards, 4px ledge buttons
│   ├── utils/
│   │   ├── time_formatter.dart                # Pure Dart: truncation to cs, >10m rounding, formatTime, +2/DNF, relative time
│   │   ├── stats_calculator.dart              # Pure Dart: integer cs Ao5/Ao12, Ao5 diff, streak days, best single/Ao5/Ao12
│   │   └── feedback_service.dart              # Vibration/haptic & SemanticsService announcements abstraction
│   └── widgets/
│       ├── chunky_button.dart                 # 16px rounded button with 4px pressed ledge
│       └── empty_state.dart                   # Reusable empty/error state view with Lottie & 48 dp+ targets
├── data/
│   ├── database/
│   │   ├── app_database.dart                  # Drift database + schemaVersion + migration setup
│   │   ├── app_database.g.dart                # Generated by drift_dev
│   │   └── tables/
│   │       ├── solves_table.dart              # id (UUID), event ('333'), rawMs, penalty, scramble, createdAt, updatedAt, deletedAt
│   │       ├── profiles_table.dart            # id, displayName, avatarPath
│   │       └── settings_table.dart            # id, inspectionEnabled (default true)
│   ├── models/
│   │   ├── solve.dart                         # Pure Dart domain model + Penalty enum
│   │   ├── profile.dart                       # Domain model
│   │   └── app_settings.dart                  # Domain model
│   └── repositories/
│       ├── solve_repository.dart              # Stream/query active solves, save, updatePenalty, softDelete, restore
│       ├── profile_repository.dart            # Watch/update displayName & copy avatar file to app support dir
│       └── settings_repository.dart           # Watch/update inspectionEnabled
└── features/
    ├── home/
    │   ├── home_providers.dart                # Derived best single, current Ao5 + dropped-index breakdown, last 5 solves
    │   └── home_screen.dart                   # Home screen + empty/loading states + pinned Start solving CTA
    ├── timer/
    │   ├── domain/
    │   │   ├── timer_state.dart               # Pure Dart enums, constants (300ms hold, 8s/12s/15s/17s), state snapshot & effects
    │   │   ├── timer_state_machine.dart       # Pure Dart state machine (no Flutter/widget imports)
    │   │   └── scramble_service.dart          # Abstract ScrambleService + FakeScrambleService + queued lookahead buffer
    │   ├── data/
    │   │   └── platform_scramble_service.dart # MethodChannel bridge to Android Kotlin scrambler
    │   ├── timer_providers.dart               # Riverpod controller: Stopwatch, Listener pointer tracking, WakelockPlus, lifecycle
    │   ├── timer_screen.dart                  # Full-screen Listener touch surface, edge exclusion, Back/background handling
    │   ├── result_screen.dart                 # Post-solve Result screen: time, scramble, OK/+2/DNF, Ao5/Ao12, delete+undo, Next/Done
    │   └── widgets/
    │       ├── scramble_banner.dart           # 2x5 move groups + loading ("Getting scramble…") & retry states
    │       └── timer_readout.dart             # Instant-color 96sp tabular digits, text hints, 8s/12s alerts
    └── profile/
        ├── profile_providers.dart             # Profile, bests (single/Ao5/Ao12), day-grouped history, Inspection setting
        ├── profile_screen.dart                # Profile header, PB cards, day-grouped history, Inspection switch
        └── widgets/
            ├── edit_profile_dialog.dart       # Edit display name & pick local avatar image
            └── solve_detail_sheet.dart        # Bottom sheet: time, date, scramble, penalty selector, delete

test/
├── features/timer/domain/
│   ├── timer_state_machine_test.dart          # Task 1: every transition, multi-finger, inspection on/off, thresholds
│   └── scramble_queue_test.dart               # Task 5: queued scramble prefetch & error/retry behavior
├── core/utils/
│   ├── time_formatter_test.dart               # Task 2: 12345ms +2 -> 14.34, >10m rounding, format strings
│   └── stats_calculator_test.dart             # Task 2: all SPEC §10 Ao5/Ao12 cases + best windows + breakdown
├── data/repositories/
│   └── solve_repository_test.dart             # Task 4: Drift in-memory CRUD, soft-delete/restore, persistence
└── features/
    ├── timer/timer_flow_widget_test.dart      # Tasks 6–7: full-screen Listener, Result penalties/delete-undo
    ├── home/home_screen_test.dart             # Task 8: empty, <5, >=5 states, "--" placeholders
    └── profile/profile_screen_test.dart       # Task 9: profile edit, grouped history, solve detail sheet, inspection toggle
```

### Numbered Task List (Small, Independently Reviewable PRs/Steps)

> **Prerequisite (before Task 1):** Create a new git branch (per `SPEC.md` §1.3) and resolve the open questions in Section 2 (especially the scrambler license decision).

1. **Timer state machine & unit tests (pure Dart, tests first)**
   - Write `test/features/timer/domain/timer_state_machine_test.dart` first covering every transition in `SPEC.md` §5:
     - Inspection ON: `idle -> inspection` (tap, non-retriggering), `inspection -> holding` (first finger down), `holding -> inspection` (last finger up `< 300 ms`), `holding -> ready` (`>= 300 ms`), `ready -> running` (last finger up), `running -> stopped` (any finger down, non-retriggering), `stopped -> idle` (result saved).
     - Inspection OFF: `idle -> holding` (finger down), `holding -> idle` (`< 300 ms`), `holding -> ready` (`>= 300 ms`), `ready -> running` (finger up), `running -> stopped` (finger down).
     - Multi-finger tracking (2+ pointers down; release only triggers when count reaches `0`), ignored system-edge/back-button gestures (except while `running`), continuous inspection elapsed checks (`8 s`, `12 s`, `<= 15.00 s` = `none`, `15.01 s` = `+2`, `17.01 s` = `DNF`), and backgrounding flag during `running`.
   - Implement `lib/features/timer/domain/timer_state.dart` and `lib/features/timer/domain/timer_state_machine.dart` with zero Flutter/widget imports.
2. **Time formatting & statistics calculator + unit tests (pure Dart, tests first)**
   - Write `time_formatter_test.dart` and `stats_calculator_test.dart` first covering all `SPEC.md` §10 test vectors (`Ao5` cases, `Ao12` 10–21 = `15.50`, `12345 ms` with `+2` = `14.34`, `> 10 min` whole-second rounding, best single/Ao5/Ao12 windows, bracketed dropped indices, streak calculation across local calendar days, and Ao5 difference).
   - Implement `lib/core/utils/time_formatter.dart` and `lib/core/utils/stats_calculator.dart` using integer centisecond arithmetic.
3. **Project cleanup, `pubspec.yaml`, bundled fonts, Lottie & theme tokens**
   - Remove obsolete Phase 1-excluded code/files (`supabase_flutter`, `flutter_dotenv`, `.env` asset, `fl_chart`, `sqflite`, `cuber`, `app_drawer.dart`, `algorithms_page.dart`, `history_page.dart`, old `widget_test.dart`) and update `pubspec.yaml` with `material_ui`, `lottie`, and the verified Phase 1 packages.
   - Bundle `Nunito`, `JetBrains Mono`, and their OFL licences from official sources in `assets/fonts/` (replacing `IBM Plex Sans`), plus local Lottie JSON assets in `assets/lottie/`.
   - Implement `lib/core/theme/app_theme.dart` with all `UI-FLOW.md` §2 tokens (`#171717`, `#1E1F22`, `#2B2D31`, `#58CC02`, `#FF7A45`, `#FBBF24`, `#FF6B6B`, `Nunito` + `JetBrains Mono` tabular figures, 16 px cards, 4 px ledge chunky buttons) and portrait lock + 150 ms reduced-motion fade route helper in `lib/app.dart` & `lib/main.dart`.
4. **Drift database, domain models & repositories + tests**
   - Define Drift tables (`solves_table.dart`, `profiles_table.dart`, `settings_table.dart`) and `AppDatabase` (`lib/data/database/app_database.dart`), generate `.g.dart` via `build_runner`, and build `Solve`, `Profile`, `AppSettings` models plus `SolveRepository`, `ProfileRepository`, and `SettingsRepository` (with UTC timestamps and soft-delete/undo support).
   - Add Drift in-memory database tests in `test/data/repositories/solve_repository_test.dart` verifying persistence, penalty updates, and soft-delete + restore.
5. **Scramble service interface, lookahead queue & Android platform channel**
   - Implement `ScrambleService`, `FakeScrambleService`, and an async prefetch queue wrapper (`lib/features/timer/domain/scramble_service.dart`) with unit tests (`scramble_queue_test.dart`) covering queued scrambles, failure propagation, and retry.
   - *(Once license is confirmed)* Implement the Kotlin background-thread scrambler on Android (`MainActivity.kt` / scrambler class + `MethodChannel`) and `PlatformScrambleService`, ensuring no random-move fallback on failure.
6. **Timer controller, full-screen `Listener` UI, wakelock & lifecycle**
   - Implement `FeedbackService` (haptics/vibration + screen-reader announcements) and `timer_providers.dart` wiring `TimerStateMachine`, `Stopwatch`, 60 fps display ticker, `WakelockPlus` during inspection/solving, and `WidgetsBindingObserver` for backgrounded-solve flagging.
   - Implement `TimerScreen`, `ScrambleBanner` (groups of 5, loading/retry states), and `TimerReadout` using raw `Listener` (`onPointerDown` / `onPointerUp` / `onPointerCancel`), system-edge/back exclusion, `PopScope` blocking while `running`, instant color switches, and Keep/Discard dialog if backgrounded.
   - Add widget tests using `FakeScrambleService` for hold/release/stop and non-retriggering touches.
7. **Result screen & solve persistence/undo flow**
   - Implement `ResultScreen` (`lib/features/timer/result_screen.dart`): `64 sp` `JetBrains Mono` time, `"New best"` Lottie badge, difference from previous Ao5, scramble, chunky `OK` / `+2` / `DNF` toggles, `Ao5` / `Ao12`, `"Next solve"` (56 dp chunky button), `"Delete solve"` (5 s `"Solve deleted · Undo"`), `"Done"` -> `Home`, and save-failure retry banner (`"Couldn't save this solve. Try again."`).
   - Add widget tests for penalty updates, delete + undo, Ao5 diff, and navigation.
8. **Home screen**
   - Implement `home_providers.dart` and `HomeScreen` (`lib/features/home/home_screen.dart`): `CornerCut` header + streak flame (Lottie + `#FF7A45`) + avatar button, `Current Ao5` hero + bracketed 5-solve breakdown (or `--` + `"N more solves for your first Ao5"`), `Best single`, `Recent solves` (up to 5, tapping opens detail sheet), empty state with Lottie (`"No solves yet. Your times will show up here."`), and pinned 56 dp chunky `"Start solving"` button. No bottom navigation.
   - Add widget tests covering empty, `< 5` solves, `>= 5` solves, and streak display states.
9. **Profile screen, Solve detail bottom sheet & Inspection setting**
   - Implement `profile_providers.dart`, `ProfileScreen`, `EditProfileDialog`, and `SolveDetailSheet`: editable avatar (copied to app support dir, 2 MB check) & display name (`"Cuber"` default), streak card, `Best single` / `Best Ao5` / `Best Ao12` cards, day-grouped history (newest first) + empty state with Lottie, `Solve detail` bottom sheet (time, date, scramble, penalty selector, delete + undo), and `Inspection` toggle persisted via `SettingsRepository`.
   - Add widget tests for profile editing, day grouping, bottom-sheet mutations, and inspection toggle persistence.
10. **Accessibility, responsiveness & real-phone verification**
    - Audit semantics labels, inspection/final-time announcements (not running ticks), reduced-motion 150 ms fades, and text scaling on 360 dp & large screen sizes (all screens scroll except Timer which scales to fit).
    - Run `flutter analyze` and `flutter test`, verify release build on a physical Android phone in airplane mode (restart persistence, touch hold/release/stop, scramble generation), and capture screenshots of all 4 screens (`Home`, `Timer`, `Result`, `Profile` + `Solve detail` sheet) for sign-off.

---

## 4. Packages to Add (Checked on pub.dev)

| Package | Version (`pubspec.yaml`) | Purpose in Phase 1 | Notes |
|---|---|---|---|
| `material_ui` | `^1.14.0` | Material 3 widgets & theme types | Required by `AGENTS.md` (no `package:flutter/material.dart`). |
| `flutter_riverpod` | `^3.5.0` | State management (`SPEC.md` §3) | Riverpod 3.x uses `NotifierProvider` / `AsyncNotifierProvider` (`StateProvider` / `StateNotifierProvider` moved to `legacy.dart`). |
| `drift` | `^2.35.4` | SQLite ORM & reactive streams (`SPEC.md` §3) | Replaces `sqflite`. |
| `drift_flutter` | `^0.3.1` | Flutter `driftDatabase()` connection helper | Bundles `sqlite3` `3.x` natively; separate `sqlite3_flutter_libs` is deprecated and not needed. |
| `wakelock_plus` | `^1.8.2` | Keep screen awake during inspection & solve (`SPEC.md` §3) | Requires Dart `>=3.11.0` / Flutter `>=3.41.0` (verified with Flutter 3.50.1). |
| `lottie` | *(check pub.dev)* | Streak flame, New best badge, empty-state animations | Respects reduced motion; never used during active solve timing. |
| `uuid` | `^4.7.0` | UUID v4 IDs for `Solve` & `Profile` (`SPEC.md` §7) | Already used in existing repo (`^4.4.0`). |
| `image_picker` | `^1.2.4` | Local gallery avatar selection (`SPEC.md` §4 & §7) | Uses Android Photo Picker. |
| `path_provider` | `^2.1.6` | App documents/support dir for persisted avatar & DB path | Prevents OS temp-cache deletion of avatar files. |
| `path` | `^1.9.1` | Cross-platform path joining for avatar storage | Standard utility. |
| `intl` | `^0.20.3` | Date/time formatting for day-grouped history & Solve detail | Offline-safe. |
| `vibration` *(optional)* | `^3.3.0` | Custom vibration patterns if Android `HapticFeedback` is too subtle | Evaluate on real phone first; `HapticFeedback` requires zero extra plugin/permissions. |
| **Dev:** `drift_dev` | `^2.35.3` | Codegen for Drift tables & queries | Matches `drift` `2.35.x`. |
| **Dev:** `build_runner` | `^2.17.2` | Runs `drift_dev` code generation | `dart run build_runner build`. |
| **Dev:** `flutter_lints` | `^6.0.0` | Static analysis rules (`analysis_options.yaml`) | Upgrade from `^3.0.0`. |
| **Dev:** `mocktail` | `^1.0.5` | Mocking repositories / `ScrambleService` in unit & widget tests | Pure Dart, no codegen needed. |

**Packages to remove from `pubspec.yaml`:** `supabase_flutter`, `flutter_dotenv`, `sqflite`, `shared_preferences`, `google_fonts` (replaced by bundled `Nunito` and `JetBrains Mono` TTF assets + OFL licences), `fl_chart`, `flutter_svg`, `cuber`, `cupertino_icons`. *(Note: `sqlite3`, `vibration`, and `mocktail` are not added unless a task specifically requires them.)*

**Scramble dependency (pending Question 1):** Once you confirm the license choice in `PRD.md` §10, we will either bundle `TNoodle-lib` (`org.worldcubeassociation.tnoodle:lib-scrambles`) in `android/app/build.gradle.kts` (`GPL-3.0`) or add an MIT/MPL scrambler.
