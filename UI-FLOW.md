# UI-FLOW: Phase 1

Read with `SPEC.md`. SPEC decides behaviour; this file decides how it looks. If they conflict, ask.

## 1. Design idea
**The whole screen is the timer.** Hold anywhere, wait for green, let go.
- The time is always the biggest thing on screen.
- Boldness goes into the timer colour states. Everything else stays quiet.
- Use cubers' own notation: in an average, dropped times sit in brackets, e.g. `(9.00) 10.00 10.01 10.01 (15.00)`, and `+2` times show a trailing `+`, e.g. `14.34+`. Times over 10 minutes round half-up to whole seconds, e.g. `10:05`.

## 2. Tokens (one theme file, no hard-coded values in widgets)
| Token | Value | Use |
|---|---|---|
| bg | #101218 | screens |
| surface | #1B1F2A | cards |
| surfaceRaised | #2A3040 | secondary buttons |
| textPrimary | #FFFFFF | main text |
| textMuted | #A9B0C0 | labels |
| accent | #FFB020 | primary action, inspection |
| holding | #FF6B6B | time while holding |
| ready | #3DDC84 | time when ready |

Text on accent is #101218.

**Font:** IBM Plex Sans, bundled in the app, with tabular figures so digits don't shift.

| Style | Size (sp) / weight |
|---|---|
| timer | 96 / 600 |
| result | 72 / 600 |
| title | 24 / 600 |
| scramble | 22 / 500, line height 1.5 |
| body | 16 / 400 |
| label | 14 / 500 |

Spacing: 8, 16, 24, 32. Screen padding 20. Corners: buttons and cards 16. Touch targets at least 48 dp; main buttons 56 dp. Portrait only. Sentence case everywhere.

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
ChronoSpin                 (Profile)
Current Ao5
15.08                      large
(11.02) 14.32 15.10 15.82 (18.40)
Best single           11.02
Recent solves
14.32                 2 min ago
...up to 5
[        Start solving         ]   pinned at bottom
```
Empty: "No solves yet. Your times will show up here." Keep the button.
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
| inspection | countdown | accent | Touch and hold |
| holding | countdown (inspection on) or 0.00 (off) | holding | Keep holding |
| ready | countdown (inspection on) or 0.00 (off) | ready | Release |
| running | running time only | textPrimary | none |

- No pads, no Start button, no manual scramble skip, and no scramble net. The background stays `bg`; only the number changes colour.
- At 8 s and 12 s show "8 seconds" / "12 seconds", with vibration (no sound); text stays until the next alert or state change.
- Past 15 s show "+2"; past 17 s stay on Timer showing "DNF" (the solve still starts and saves as DNF).
- Every colour state also has a text hint.

### Result
```
            14.32
   R U2 F' L D B2 R' U F2 D'
[  OK  ] [  +2  ] [  DNF  ]     selected one filled
Ao5    15.08
Ao12   15.91
[         Next solve           ]
   Delete solve        Done
```
Solve is saved on stop; any inspection penalty (`+2` / `DNF`) starts pre-selected and can be changed.
`Ao5` and `Ao12` include the new solve.
New best single: one line, "New best single", in accent. No confetti.
Delete removes it and returns Home showing "Solve deleted · Undo" for 5 seconds.

### Profile
Avatar (default: initial of name) and name (default: "Cuber"; tap to edit), then best single, best Ao5 and best Ao12, then history (newest first, grouped by day), then an "Inspection" switch.
Empty history: "Solve your first scramble to start your history." with a "Start solving" button.

### Solve detail (bottom sheet)
Time, date, scramble, penalty selector, delete. Statistics update immediately.

## 5. Feedback and motion
- Timer colour changes are instant. No transition on anything timing-related.
- Vibrate once on ready, on start and on stop.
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