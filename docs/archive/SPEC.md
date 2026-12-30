> **Historical document:** Original Phase 1 specification, superseded by the shipped multi-event app. Retained for reference only.

# SPEC: Phase 1 — CornerCut

Context: `../../PRD.md`. Android, Flutter. App name: **CornerCut** (keep existing package ID for now). Rewrite of an unreleased, broken app.
**If something is not specified here, ask. Don't guess.**

## 1. Before coding
1. Audit the existing code: what works, what is broken, what to keep.
2. Propose a task list and wait for approval.
3. Work on a new branch.

## 2. Scope
In: Home, Timer (3x3), Result, local Profile, settings.
Out: login, cloud, social, leaderboard, feed, daily scramble, XP, chat, duels, unwrapped, WCA linking.

## 3. Stack
Riverpod, Drift (SQLite), `wakelock_plus`, `lottie`. Check current versions on pub.dev before adding.
Structure: `lib/core` (theme, utils), `lib/features/{home,timer,profile}`, `lib/data` (database, repositories).
Timer and statistics logic is pure Dart with no widget imports.

## 4. Screens
- **Home:** streak flame, avatar (Profile button), current Ao5 hero, best single, last 5 solves (tapping opens solve detail), `"Start solving"`. No bottom navigation.
- **Timer:** scramble, full-screen touch area (no pads, no Start button, no manual scramble skip, no scramble net), inspection countdown, running time. While solving, show only the time.
- **Result:** large time, `"New best"` badge, difference from the previous Ao5, OK / +2 / DNF (preselecting any inspection penalty; editable), current Ao5 / Ao12 including the new solve, `"Next solve"`, Delete (returns Home with 5 s Undo), Done.
- **Profile:** name (default "Cuber"), avatar (default initial when none picked), streak, best single, best Ao5, best Ao12, history (newest first, grouped by day; tapping opens solve detail bottom sheet), settings (inspection on/off).
- Every list has an empty state. `--` is shown only when there are too few solves for a statistic; DNF averages show `DNF`.

## 5. Timer state machine
The whole timer screen is the touch area, as in Twisty Timer. No pads or Start button. One finger is enough.

| State | Event | Next |
|---|---|---|
| idle | tap anywhere | inspection |
| inspection | finger down | holding |
| holding | finger lifted before 300 ms | inspection |
| holding | 300 ms elapsed | ready (green + "Release") |
| ready | finger lifted | running |
| running | touch anywhere (on finger down) | stopped |
| stopped | result saved | idle |

- With inspection off, finger down in idle starts holding; early release returns to idle.
- The tap that starts inspection, or the touch that stops the timer, must not trigger the next action.
- A gesture starting on the back button or a system edge is ignored (except while running, when any touch stops).
- With several fingers down, release counts when the last one lifts.
- 300 ms is a chosen default; keep it a constant.
- Inspection keeps counting in holding and ready (showing the countdown when inspection is on, or `0.00` when inspection is off). Alerts at 8 s and 12 s (vibration and text only, no sound; text stays until the next alert or state change).
- Start after more than 15 s: +2. More than 17 s: stay on Timer showing `DNF`; the solve still starts and saves as `DNF`.
- Use `Stopwatch` and `Listener` pointer events.
- Keep the screen awake during inspection and solving. Back before running cancels to `idle` (saves nothing) and goes Home; ignore back gestures while running.
- Save on stop and show Result (preselecting any inspection penalty).
- If the app is backgrounded while running, keep timing, then ask the user to keep or discard after stop. If backgrounded before running (`inspection`, `holding`, `ready`), cancel to `idle` (save nothing).

## 6. Results and statistics
- Store raw milliseconds. Penalty is `none`, `plus2` or `dnf`.
- Single = raw time truncated to hundredths, plus 2.00 for `plus2` (displayed as `14.34+`).
- Ao5 and Ao12: drop one best and one worst, then average the rest, rounded half-up to the nearest hundredth. DNF counts as worst. Two or more DNFs: `DNF` (shown as `DNF`, never `--`).
- Current average uses the latest N solves. Best average checks every window of N consecutive solves.
- Use integer arithmetic (centiseconds).
- Over 10 minutes, singles and averages round half-up to whole seconds.
- Format: `9.07`, `14.34+`, `1:02.45`, `10:05`.
- **Streak:** consecutive local calendar days with at least one non-deleted solve. It stays visible until a full day is missed (so a streak ending yesterday remains visible throughout today until midnight passes with no solve). Calculate it from saved solves, with tests.
- **Ao5 difference (Result):** signed centisecond difference between the new current Ao5 and the previous Ao5 (when both are numeric, e.g. `-0.42` or `+0.18`).

## 7. Data model
`Solve`: id (UUID), event (`333`), rawMs, penalty, scramble, createdAt (UTC), updatedAt, deletedAt (nullable).
`Profile`: id, displayName (default `"Cuber"`), avatarPath (nullable).
`Settings`: inspectionEnabled (default true).

## 8. Scrambles
```dart
abstract class ScrambleService {
  Future<String> next3x3();
}
```
Implementation: **TNoodle-lib** (`org.worldcubeassociation.tnoodle:lib-scrambles:0.20.0`, GPL-3.0) through a Kotlin platform channel, generated off the main thread, with a few scrambles queued ahead. Tests use a fake service. While a scramble is loading, block touch-to-start on Timer. If generation fails, show a retry button, never a random-move substitute. No manual scramble skip and no scramble net in Phase 1.

## 9. Design
- Always dark: `bg #171717`, `surface #1E1F22`, `raised #2B2D31`, `text #F5F3EE`, `muted #B4B9C0`.
- Primary `#58CC02` (text on primary `#17181C`), streak orange `#FF7A45`, inspection `#FBBF24`, holding `#FF6B6B`, ready `#58CC02`.
- Fonts: `Nunito` for headings and body, `JetBrains Mono` for times and scrambles (both bundled with their OFL licences from official sources).
- 8 px spacing grid, 16 px cards, chunky buttons with a 4 px pressed ledge, 48 dp minimum targets.
- All tokens live in one theme file.

## 10. Required tests
| Input | Expected |
|---|---|
| Ao5: 10, 12, 11, 9, 15 | 11.00 |
| Ao5: 10, 12, 11, 9, DNF | 11.00 |
| Ao5: 10, 12, 11, DNF, DNF | DNF |
| Ao5: 9.00, 10.00, 10.01, 10.01, 15.00 | 10.01 |
| Ao12: 10 through 21 (whole seconds) | 15.50 |
| Single: 12345 ms with +2 | 14.34 |
| Inspection 15.00 s / 15.01 s / 17.01 s | none / +2 / DNF |

Also test every state transition, streak calculation from saved solves (today, yesterday still active, missed full day resets to 0, deleted solves ignored), and Ao5 difference.

## 11. Acceptance criteria
- `flutter analyze` is clean and `flutter test` passes.
- Works in airplane mode; solves survive an app restart.
- A release build generates scrambles on a real phone.
- Touch hold, release and stop are reliable on a real phone.

## 12. Agent rules
One task at a time, tests first for logic, never edit a test just to make it pass, and report what needs checking on a phone.