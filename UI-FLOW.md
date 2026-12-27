# UI-FLOW: Phase 1

Read with `SPEC.md`. SPEC decides behaviour; this file decides how it looks. If they conflict, ask.

## 1. Design idea
**Playful but focused, always dark, for all ages. The whole screen is the timer.** Hold anywhere, wait for green, let go.
- The time is always the biggest thing on screen.
- Boldness goes into the timer colour states, chunky tactile buttons, and purposeful Lottie accents (flame, new-best badge, empty state). Nothing animates or distracts while solving.
- Use cubers' own notation: in an average, dropped times sit in brackets, e.g. `(9.00) 10.00 10.01 10.01 (15.00)`, and `+2` times show a trailing `+`, e.g. `14.34+`. Times over 10 minutes round half-up to whole seconds, e.g. `10:05`.

## 2. Tokens (one theme file, no hard-coded values in widgets)
| Token | Value | Use |
|---|---|---|
| bg | #171717 | screens |
| surface | #1E1F22 | cards |
| surfaceRaised | #2B2D31 | raised cards, secondary chunky buttons |
| textPrimary | #F5F3EE | main text |
| textMuted | #B4B9C0 | labels |
| primary | #58CC02 | primary action buttons |
| onPrimary | #17181C | text on primary |
| streak | #FF7A45 | streak flame and streak count |
| inspection | #FBBF24 | inspection countdown and alerts |
| holding | #FF6B6B | time while holding |
| ready | #58CC02 | time when ready |

**Fonts:**
- **Nunito** (bundled, OFL) for headings, labels, and body copy.
- **JetBrains Mono** (bundled, OFL) for times and scrambles, with tabular figures so digits don't shift.

| Style | Font | Size (sp) / weight |
|---|---|---|
| timer | JetBrains Mono | 88 / 600 |
| result | JetBrains Mono | 64 / 600 |
| title | Nunito | 24 / 700 |
| scramble | JetBrains Mono | 20 / 500, line height 1.5 |
| body | Nunito | 16 / 600 |
| label | Nunito | 14 / 600 |

Spacing: 8, 16, 24, 32. Screen padding 20. Cards: 16 px corners (`surface`). Chunky buttons: 16 px corners with a 4 px bottom pressed ledge (button depresses 4 px on press). Touch targets at least 48 dp; main buttons 56 dp. Portrait only. Sentence case everywhere. No bottom navigation.

## 3. Flow
```
Home ──Start solving──> Timer ──stop──> Result ──Next solve──> Timer
  │                                        └────Done────────> Home
  └──Profile──> Profile ──> Solve detail (bottom sheet)
                   └──────> Settings (section on Profile)
```
Back: Result and Profile go Home. Timer cancels (saves nothing) and goes Home before running, and is blocked while running.

## 4. Screens

### Home
```
CornerCut        [🔥 4]  (Avatar)
┌────────────────────────────────┐
│ Current Ao5                    │
│ 15.08                    hero  │
│ (11.02) 14.32 15.10 15.82 (18.40) │
│ Best single              11.02 │
└────────────────────────────────┘
Recent solves
14.32                   2 min ago
...up to 5
[         Start solving          ]  chunky, 4px ledge, pinned
```
Streak flame: Lottie flame + count in `streak` (`#FF7A45`), stays visible until a full calendar day is missed (`0` when no active streak).
Avatar: user photo or initial of name in a tap target opening Profile.
No bottom navigation.
Empty: Lottie illustration + "No solves yet. Your times will show up here." Keep the button.
Fewer than 5 solves: show `--` and "3 more solves for your first Ao5".
5+ solves with a DNF average: show `DNF` (use `--` only for too few solves).
Tapping a recent solve opens the Solve detail bottom sheet.

### Timer
```
  R  U2  F'  L  D
  B2 R'  U  F2 D'          moves in groups of 5


            0.00           centred; touch anywhere

      Tap to inspect
```
| State | Centre | Colour of the number | Hint |
|---|---|---|---|
| idle | 0.00 | textPrimary | Tap to inspect (inspection off: Hold to start) |
| inspection | countdown | inspection | Touch and hold |
| holding | countdown (inspection on) or 0.00 (off) | holding | Keep holding |
| ready | countdown (inspection on) or 0.00 (off) | ready | Release |
| running | running time only | textPrimary | none |

- No pads, no Start button, no manual scramble skip, and no scramble net. The background stays `bg`; only the number changes colour.
- At 8 s and 12 s show "8 seconds" / "12 seconds", with vibration (no sound); text stays until the next alert or state change.
- Past 15 s show "+2"; past 17 s stay on Timer showing "DNF" (the solve still starts and saves as DNF).
- Keep the text hint for every timer state (none while running).

### Result
```
       [★ New best]  (Lottie badge, when PB single)
            14.32
      -0.42 vs prev Ao5
   R U2 F' L D B2 R' U F2 D'
[  OK  ] [  +2  ] [  DNF  ]     chunky, selected filled
Ao5    15.08
Ao12   15.91
[          Next solve            ]  chunky, 4px ledge
   Delete solve        Done
```
Solve is saved on stop; any inspection penalty (`+2` / `DNF`) starts pre-selected and can be changed.
`Ao5` and `Ao12` include the new solve.
Difference from previous Ao5: shown when both previous and current Ao5 are numeric (e.g. `-0.42` in `primary` / `+0.18` in `holding` or muted).
New best: `"New best"` badge with Lottie celebration accent (no full-screen confetti).
Delete removes it and returns Home showing "Solve deleted · Undo" for 5 seconds.

### Profile
Avatar (default: initial of name) and name (default: "Cuber"; tap to edit), streak card, best single, best Ao5 and best Ao12 cards, then history (newest first, grouped by day), then an "Inspection" switch.
Empty history: Lottie illustration + "Solve your first scramble to start your history." with a chunky "Start solving" button.

### Solve detail (bottom sheet)
Time, date, scramble, penalty selector, delete. Statistics and streak update immediately.

## 5. Feedback and motion
- Timer colour changes are instant. No transition on anything timing-related.
- Vibrate once on ready, on start and on stop.
- Lottie animations (streak flame, New best badge, empty states) and 4 px chunky button press feedback are active outside timing and pause/simplify when the system reduced-motion setting is enabled.
- Screen changes: 150 ms fade. Respect the system's reduced-motion setting.

## 6. Errors
- Scramble loading: "Getting scramble…" and block touch-to-start on Timer.
- Failed: "Couldn't create a scramble." with "Try again".
- Save failed: keep the result on screen with "Couldn't save this solve. Try again."

## 7. Accessibility
- Screen reader labels for the timer area, penalties and icon buttons.
- Announce inspection alerts and the final time, not every running tick.
- Large system text must not clip; let screens scroll, except the timer, which scales to fit.

## 8. Done when
- [ ] Every state above matches on a 360 dp wide phone and a large phone.
- [ ] Digits don't jitter while running.
- [ ] Touching anywhere works, with no accidental restarts after stopping.
- [ ] Empty, loading and error states are built.
- [ ] Show me screenshots of each screen before moving on.