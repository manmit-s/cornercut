# PRD: CornerCut

> Long-term product vision and roadmap. For shipped UI and screen architecture, see [`UI-FLOW.md`](UI-FLOW.md). The original Phase 1 spec is archived at [`docs/archive/SPEC.md`](docs/archive/SPEC.md).

## 1. Vision
An inclusive app for the cubing community: a timer that feels right, plus daily reasons to come back and ways to compare with other cubers. Inspiration: Matiks (competition), LeetCode (daily problem), Spotify Wrapped (yearly recap).

## 2. Users
- Beginners who want to time solves and see progress.
- Regular speedcubers who care about accurate timing, good scrambles, and averages.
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

| Phase | Status | Features | Ready to move on when |
| --- | --- | --- | --- |
| **1. Offline Multi-Event Core** | **Shipped (`v1.0.0`)** | 16 official WCA events, TNoodle `0.20.0` scrambles & diagrams, full-screen Timer with inline results, 4-tab dock (`Home \| History \| Bests \| Learn`), 119 verified CFOP cases (PLL/OLL/F2L), local Profile, dark glass UI, launch splash & motion system | All acceptance checks and remaining accuracy polish pass on a real phone |
| **2. Data Portability** | **Shipped (`v1.0.0`, v2 in `v1.0.1`)** | Multi-event Import & Export (CornerCut JSON v2 with Learn & opt-in profile, v1 compatible, ID-less penalty-mismatch protection keeping local penalty by default, csTimer JSON/CSV, CubeDesk JSON, Twisty Timer TXT/CSV) with per-puzzle selection and `Downloads/CornerCut/backups/` saves | Verified across real third-party timer exports |
| **3. Accounts & Sync** | **Upcoming** | Sign-in, cloud sync, conflict-safe backup (local DB stays source of truth) | Data survives reinstall and syncs without duplicates |
| **4. Community** | **Planned** | Follow cubers, scramble of the day, leaderboards | Reporting, blocking, and account deletion work |
| **5. Async Duels & Engagement** | **Planned** | 1v1 non-live (async) same-scramble races, "Cubing Unwrapped", WCA ID stat linking | Races resolve fairly when one player is offline |
| **6. Later** | **Future** | Real-time 1v1 duels, Bluetooth timers, iOS, signed stable release | Decided from user feedback |

## 6. Future Features
- **Scramble of the day:** one scramble for everyone, one attempt each, reset at 00:00 UTC.
- **Following:** public profiles with an option to be private.
- **Async races (1v1 non-live duels):** same scramble, each solves when ready, results revealed after both finish.
- **Unwrapped:** yearly solve count, bests, streaks, and improvement.
- **Real-time duels:** much later.

## 7. Scale & Architecture (Hybrid Local + Online — Planned)
Today CornerCut is **100% local on-device** using SQLite via Drift (`schemaVersion = 8`, UUID primary keys, UTC timestamps, `updatedAt`, soft `deletedAt`). Android Auto Backup and device-to-device transfer are disabled. No backend is integrated yet.

Proposed online architecture:
- Local database remains the source of truth for timing.
- Backend (proposed): Postgres-backed service with row-level security on every table.
- Incremental sync using UUIDs, `updatedAt`, and soft deletes.
- Server-computed, paginated leaderboards and server-assigned daily scrambles.

## 8. Trust, Safety & Legal
- Phone times can be faked: label leaderboards "unverified".
- Before social features ship: report, block, private profiles, account deletion, and a check of child data protection rules and Play Store policies.
- Don't use the WCA logo, imply endorsement, or call results official.

## 9. Success Measures (Proposed)
Crash-free sessions, solves per active user, users returning after 7 days, daily scramble participation.

## 10. Decisions & Open Items
- **App name:** CornerCut (`com.manmit.cornercut`).
- **Licence (decided):** Open source under **GPL-3.0** (`LICENSE`), bundling **TNoodle-lib** (`org.worldcubeassociation.tnoodle:lib-scrambles:0.20.0`) on Android via a Kotlin `MethodChannel`.
- **Release signing:** Signed release APKs are built and published via GitHub Actions (`.github/workflows/release.yml`, starting at `v1.0.0`) with debug signing fallback when local keystore secrets are absent.
- **Open issues:** Android 12 / 60 Hz dock lag requires real-device profiling before any blur change.
- **Open:** Under-18 / parental consent compliance before any accounts ship, business model, and backend provider selection.
