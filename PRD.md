# PRD: Cubing App (working title)

Spec for the current phase: see `SPEC.md`. If the two conflict, `SPEC.md` wins for Phase 1.

## 1. Vision
An inclusive app for the cubing community: a timer that feels right, plus daily reasons to come back and ways to compare with other cubers. Inspiration: Matiks (competition), LeetCode (daily problem), Spotify Wrapped (yearly recap).

## 2. Users
- Beginners who want to time solves and see progress.
- Regular speedcubers who care about accurate timing, good scrambles and averages.
- Competitors practising under WCA-style rules.

Many users may be children, so safety and privacy are requirements, not extras.

## 3. Principles
1. Timer accuracy comes before any feature.
2. The timer works fully offline.
3. Nothing distracts during a solve.
4. No video calls and no chat.
5. Readable and usable by everyone: large touch targets, high contrast, never colour alone to show state.

## 4. Platform
Flutter, Android first. iOS is possible later.

## 5. Roadmap
| Phase | Features | Ready to move on when |
|---|---|---|
| 1. Core (now) | Home, timer, result, local profile | SPEC acceptance criteria pass on a real phone |
| 2. Accounts | Sign-in, cloud sync, progress graphs | Data survives reinstall and syncs without duplicates |
| 3. Community | Follow cubers, scramble of the day, leaderboards | Reporting, blocking and account deletion work |
| 4. Engagement | Asynchronous races, streaks, "Cubing Unwrapped", WCA account linking | Races resolve fairly when one player is offline |
| 5. Later | Real-time duels, more events, Bluetooth timers, iOS | Decided from user feedback |

## 6. Future features
- **Scramble of the day:** one scramble for everyone, one attempt each, reset at 00:00 UTC.
- **Following:** public profiles with an option to be private.
- **Async races:** same scramble, each solves when ready, results revealed after both finish.
- **Unwrapped:** yearly solve count, bests, streaks and improvement.
- **Real-time duels:** much later.

## 7. Scale and architecture
No user numbers have been set. Proposed approach:
- Local database is the source of truth for the timer.
- Backend (proposed): Supabase with Postgres, row-level security on every table.
- Sync is incremental, using UUIDs, `updatedAt` and soft deletes.
- Leaderboards are computed and validated on the server and loaded in pages.
- Server assigns the daily scramble and records attempts.

## 8. Trust, safety and legal
- Phone times can be faked: label leaderboards "unverified".
- Before social features ship: report, block, private profiles, account deletion, and a check of child data protection rules and Play Store policies.
- Don't use the WCA logo, imply endorsement or call results official.

## 9. Success measures (proposed)
Crash-free sessions, solves per active user, users returning after 7 days, daily scramble participation.

## 10. Decisions & open items
- **App name:** CornerCut.
- **Licence (decided):** Open source under **GPL-3.0** (`LICENSE`), bundling **TNoodle-lib** (`org.worldcubeassociation.tnoodle:lib-scrambles:0.20.0`) on Android via a Kotlin `MethodChannel`.
- **Open:** Business model.