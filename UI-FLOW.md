# UI-FLOW: CornerCut

Current screen architecture, navigation flows, visual tokens, and motion reference for CornerCut (Android, Flutter).

> For the original Phase 1 design draft, see [`docs/archive/SPEC.md`](docs/archive/SPEC.md).

## 1. Design Language
**Smoked-obsidian glass chronometer — always dark, calm under pressure, alive outside timing.**
- **Surface layering:** Translucent glass panels (`GlassPanel`, `GlassIconButton`, `GlassActionButton`) over `AmbientBackdrop`, with subtle double-beveled hairline rims and selective `BackdropFilter` blur on hero/modal surfaces only (keeping dense grids fast). Zero pure black (`#000000`) or pure white (`#FFFFFF`).
- **Timer purity:** The whole screen is the touch area. While solving, all scrambles, diagrams, stats, and hints fade out so only the clock remains.
- **Cubers' notation:** Dropped solves in an average sit in brackets, e.g. `(9.00) 10.00 10.01 10.01 (15.00)`. `+2` shows a trailing `+`, e.g. `14.34+`. Times over 10 minutes round half-up to whole seconds, e.g. `10:05`.
- **Custom iconography:** 37 bespoke 24×24 duotone/monoline `CornerCutIcon` `CustomPainter` glyphs (no Material `Icons.*` in `lib/`).

## 2. Design Tokens (`lib/core/theme/app_theme.dart`)

| Token | Hex | Role |
| --- | --- | --- |
| `bg` | `#0B0C0F` | Void scaffold background |
| `surface` | `#14161B` | Base panel |
| `surfaceRaised` | `#1C1F26` | Raised cards |
| `elevated` | `#252A33` | Interactive controls |
| `border` / `borderStrong` | `#252A33` / `#323845` | Structural 1 px hairline borders |
| `textPrimary` | `#F4F1EA` | Primary warm off-white ink |
| `textMuted` / `textTertiary` | `#8B929E` / `#7A8290` | Secondary labels & metadata |
| `primary` / `primaryLedge` | `#00E5A0` / `#00B87A` | Electric mint: go / ready / PB / win |
| `duel` (`holding`) / `duelLedge` | `#FF4D6A` / `#C7334D` | Hot coral: holding / DNF / delete / duels teaser |
| `streak` | `#FF8A3D` | Molten amber-orange: streak flame & momentum |
| `inspection` / `inspectionLedge` | `#F5C518` / `#C99E0D` | Clean amber: inspection countdown / `+2` |
| `mintWash` / `coralWash` / `amberWash` / `inspectWash` | `#0E2A22` / `#2B141A` / `#2A1D13` / `#26200D` | Subtle tinted washes |
| `onPrimary` / `onSemantic` | `#0B0C0F` | Dark ink on filled semantic surfaces |

**Fonts (bundled OFL 1.1):**
- **Nunito** for headings, labels, and body copy.
- **JetBrains Mono** (tabular figures) for times, deltas, and scrambles.

| Style | Font | Size (sp) / weight |
| --- | --- | --- |
| `timerStyle` | JetBrains Mono | 96 / 600 |
| `heroStatStyle` | JetBrains Mono | 44 / 600 |
| `statValueStyle` | JetBrains Mono | 22 / 600 |
| `scrambleStyle` | JetBrains Mono | 20 / 500, height 1.55 |
| `monoBodyStyle` | JetBrains Mono | 16 / 500 |
| `monoDeltaStyle` | JetBrains Mono | 13 / 600 |
| `titleStyle` | Nunito | 22 / 800 |
| `sectionLabelStyle` | Nunito | 12 / 700, uppercase |
| `bodyStyle` | Nunito | 15 / 700 |
| `labelStyle` | Nunito | 13 / 600 |

Spacing: `4, 8, 12, 16, 24, 32`, screen padding `20`. Radii: card `14`, button `12`, chip `8`, sheet `20`. Mechanical press ledge `3`. Minimum touch target `48 dp`; main button height `56 dp`. Portrait only. Persistent frosted bottom navigation dock (**`Home | History | Bests | Learn`**) inside `AppShell`.

## 3. Navigation Flow

```text
Cold launch
  └── LaunchSplashGate (3s "You Are" + R U R' U' 3D cube over Void bg)
        └── OnboardingGate (editorial first-time setup on fresh installs)
              └── AppShell (PageView + keep-alive + TickerMode + frosted dock: Home | History | Bests | Learn)
                    ├── [Tab] Home (bell icon -> Updates/Announcements sheet from docs/meta.json)
                    │     ├── Start solving ──> Timer (full-screen, dock hidden)
                    │     │                       ├── Event Type - #×# ──> EventPickerSheet
                    │     │                       ├── Scramble text / diagram ──> Enlarged modal / Custom scramble dialog
                    │     │                       ├── Left swipe (idle, outside right edge) ──> pushed History (Back + swipe-back, no dock)
                    │     │                       └── Inline results (+2, DNF, comment, delete + Undo)
                    │     ├── Arena: Duels · SOON (teaser)
                    │     └── Avatar ──> Profile (above dock)
                    │                      ├── Edit profile dialog
                    │                      ├── Compact EventPickerPill
                    │                      └── SETTINGS (Inspection, PB to chase, Import, Export)
                    ├── [Tab] History (embedded, no Back button) ──> SolveDetailSheet / Start timer
                    ├── [Tab] Bests (embedded, no Back button) ──> Average window dialog / SolveDetailSheet
                    └── [Tab] Learn (embedded, no Back button) ──> PLL (21 · 79 algs) / OLL (57 · 209 algs) / F2L (41 · 156 algs) browsers, ZBLL · SOON
```

Back navigation:
- **AppShell:** On `History` with multi-select active, Back exits selection first (switching tabs also exits selection so Back never acts on a hidden view). On `History` (normal) or `Bests`, Back switches to `Home`. On `Home`, Back exits the app.
- **Timer:** In `inspection` / `holding` / `ready`, Back cancels to `idle` and keeps the scramble. In `idle`, Back returns to the previous screen. While `running`, Back is blocked.
- **Pushed History / Bests / Profile:** Circular frosted `GlassIconButton` back arrow returns cleanly (dock hidden).

## 4. Screens

### Launch Splash (`lib/features/launch/launch_splash_overlay.dart`)
- Native dark Void launch background prevents any white flash.
- Plays once on cold launch while Drift streams warm underneath: `"You Are"` with an animated 3D Rubik's Cube executing **`R U R' U'`** ("Sexy Move") over ~3 seconds.

### Home (`lib/features/home/home_screen.dart`)
- **Editorial header:** Greeting (`GOOD MORNING` / `GOOD AFTERNOON` / `GOOD EVENING`), display name, and **`Ready to chase <event>`** prompt driven by `focus_event` in `SETTINGS`.
- **Avatar & streak pill:** Glowing mint-ringed avatar (opens `Profile`) and animated amber **unified streak** pill (any puzzle solve maintains the streak). A once-per-day full-screen **Streak Ignition** splash (`StreakSplashOverlay`) plays when the streak increments (deferred until Home is visible).
- **`DAILY FOCUS` card:** Living liquid electric-mint progress tube (`today / 25`) with micro-bubbles, calibrated ticks, and a one-shot rim glow sweep upon hitting 100%.
- **Hero CTA:** Emerald glass **`Start solving`** card with a looping 3D self-solving cube and periodic metallic sheen sweep.
- **Arena teaser:** Coral `Duels · SOON` banner (`History` and `Bests` live directly in the bottom dock).

### Timer (`lib/features/timer/timer_screen.dart`)
- **Top bar:** Back button, **`Event Type - #×#`** frosted pill (opens `EventPickerSheet` with 13 primary WCA events + expandable `More events` for `4BLD`, `5BLD`, `FMC`), and scramble actions (custom scramble editor, refresh).
- **Scramble banner:** TNoodle `0.20.0` scramble text (7-line formatted layout for Megaminx) paired with either the pure-Dart **2D cube net** (`3×3`, `3×3 OH`, `3BLD`, `FMC`; per-sticker flip wave on refresh) or a **TNoodle SVG diagram** (`flutter_svg`) for all other puzzles. Tap text or diagram to enlarge.
- **Center stage (full-screen touch area):**

| State | Centre | Colour | Hint |
| --- | --- | --- | --- |
| `idle` | `0.00` (or last solve time inline) | `textPrimary` | `Tap to inspect` (`Hold to start` when inspection off) + `Swipe left for history` |
| `inspection` | countdown (`15`..`0`, `+2`, `DNF`) | `inspection` | `Touch and hold` (`8 seconds` / `12 seconds` alerts) |
| `holding` | countdown (on) or `0.00` (off) | `holding` (`#FF4D6A`) | `Keep holding` |
| `ready` | countdown (on) or `0.00` (off) | `ready` (`#00E5A0`) | `Release` |
| `running` | running clock only | `textPrimary` | none (all chrome fades out) |

- **Inline results (no separate Result screen):** After stopping, displays PB badges (`New best`, `PB Ao5`, `PB Ao12`) with non-blocking celebration overlay, signed delta (`-1.00 vs prev Ao5`), frosted glass action pills (`+2`, `DNF`, comment, delete with Undo toast), save-failure retry banner (`"Couldn't save solve. Tap to retry."`), and live bottom stats dock (`AO5`, `AO12`, `BEST`, `MEAN`, `SOLVES`).

### History (`lib/features/history/history_screen.dart`)
- **Header:** Compact `EventPickerPill` and mint `Start timer` icon button (embedded tab with no Back button; keeps the circular frosted Back arrow and swipe-back when pushed from `Timer`).
- **Body:** Frosted telemetry strip (`AO5`, `AO12`, `BEST`, `MEAN`, `SOLVES`), glowing `TREND · LAST 30` sparkline with PB markers, search bar, filter chips (`All`, `PB`, `+2`, `DNF`, `Notes`), `< X` / `> X` time-cutoff filter dialog, and day-grouped 3-column solve grid.
- **Multi-select:** Long-press any solve to toggle multi-select mode and bulk delete with Undo.
- **Empty state:** Frosted glass card with animated looping scrambling cube and `Start solving` button.

### Bests (`lib/features/bests/bests_screen.dart`)
- **Per-event records:** `BEST SINGLE` hero card (opens `SolveDetailSheet`), `BEST AO5` with inline bracketed dropped solves, and `BEST MO3` / `AO12` / `AO50` / `AO100` cards opening tappable average window dialogs. Under the common timer convention (not a WCA rule), `Ao50` trims 3 from each end and `Ao100` trims 5 from each end (`Ao5`/`Ao12` trim 1); more DNFs than the trim count yields `DNF`.
- **Insights:** Per-event `Sub-X Barriers` (hidden for `FMC` until move-count entry exists), p90 tail-clamped time distribution histogram, tappable `PB Single Progression` ledger, and consistency/volume strip (`σ`, longest streak, best day, total solving time, clean-rate bar).

### Profile & Settings (`lib/features/profile/profile_screen.dart`)
- Customizable cover banner, overlapping avatar, display name, `@username`, compact `EventPickerPill`, unified streak & total solve counts, 2×2 `STATS` snapshot, `WCA STATS · SOON` card, and a `Share` button opening the **`1080×1350` PNG profile card** preview (with event picker and `@handle` visibility toggle).
- **`SETTINGS`:** `Inspection` toggle, `PB to chase` event selector, `Import solves` dialog, and `Export solves` dialog (both offer per-puzzle selection with `Select all` / `Deselect all`).

### Floating Modals
- **`SolveDetailSheet`:** Time, `PERSONAL BEST` badge, right-aligned date and time, scramble with copy button, 2D net / SVG diagram, editable comment, `OK` / `+2` / `DNF` toggles, and Delete with Undo.
- **`CornerCutToast`:** Root-overlay floating notification with draining countdown bar, swipe-down dismiss, and optional `Undo` action.

## 5. Feedback & Motion
- **Haptics:** Vibrate on inspection 8 s / 12 s alerts, ready, start, and stop.
- **Curves & durations:** `motionEaseOut` (`0.22, 1, 0.36, 1`), `motionSnap` (`0.2, 0, 0, 1`), `motionRelaxed` (`0.32, 0, 0.24, 1`), `routeFadeDuration` (`150 ms`), `microDuration` (`220 ms`), `chromeExitDuration` (`180 ms`), `chromeEnterDuration` (`320 ms`).
- **Reduced motion:** Honors `MediaQuery.disableAnimationsOf(context)` across routes, Lottie assets, splash overlays, scramble wave, Daily Focus tube, and Home/Profile animations.

## 6. Errors & Empty States
- **Scramble loading/error:** Blocks touch-to-start while loading; surfaces retry state on error (never falls back to random-move strings).
- **Save failure:** Keeps solve inline on Timer with `"Couldn't save solve. Tap to retry."`.
- **Import error:** Displays scrollable frosted error panel inside the import dialog.

## 7. Accessibility
- Semantic labels on timer state, penalties, icon buttons, and streak indicators.
- Screen reader announces inspection alerts and final time (not every running tick).
- Tested on compact `360 dp` at `2.0x` text scale with reduced motion and large `412 dp` phones (`test/core/accessibility_responsiveness_test.dart`).
