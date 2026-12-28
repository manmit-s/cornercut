# CornerCut — Solve Import & Export Implementation Plan

## Goal Description

Allow cubers migrating from **csTimer**, **CubeDesk**, or **Twisty Timer** to import their full solve history offline into CornerCut with accurate times, penalties (`OK` / `+2` / `DNF`), scrambles, comments, and UTC timestamps—and establish a clean, self-describing **standard CornerCut export format** (alongside interoperable csTimer JSON and CSV exports) for backups and switching devices.

> [!NOTE]
> CornerCut's existing Drift schema (`schemaVersion = 3`) already stores every required column (`id`, `event`, `rawMs`, `penalty`, `scramble`, `comment`, `createdAt`, `updatedAt`, `deletedAt`). **No database migration is required.**

---

## Verified External Format Research

### 1. csTimer
**A. Full JSON backup (`Export -> Export to file`)**
```json
{
  "session1": [
    [[0, 12450], "R U R' U' ...", "smooth cross", 1735390000],
    [[2000, 14120], "F2 L2 ...", "", 1735390060],
    [[-1, 9830], "D' B2 ...", "corner twist", 1735390120]
  ],
  "properties": {
    "sessionData": "{\"1\":{\"name\":\"3x3\",\"opt\":{\"scrType\":\"333\"},\"rank\":1}}"
  }
}
```
- **Session keys:** `session1`, `session2`, ... (arrays of solve tuples).
- **Solve tuple:** `[[penalty, rawMs], scramble, comment, unixEpochSeconds]`
  - `penalty`: `0` = OK, `2000` = `+2`, `-1` = `DNF`.
  - `rawMs`: raw recorded milliseconds (even when `penalty == 2000`). *(Note: some older exports include a 3rd phase element inside `[0]` — read index `0` and `1` only.)*
  - `timestamp`: Unix epoch **seconds** -> multiply by `1000` for UTC ms.
- **Gotcha:** `properties.sessionData` is a **stringified JSON object**, not a nested map. `opt.scrType` may be omitted on default 3x3 sessions (treat omitted `scrType` as `"333"` when scrambles look like 3x3 moves, or let user toggle session inclusion during preview).

**B. Single-session CSV (`No.;Time;Comment;Scramble;Date;P.1`)**
- `;`-delimited header row starting with `No.;Time;...`.
- `Time`: formatted string (`12.34`, `1:02.45`, `14.56+`, `DNF` or `DNF(12.34)`).
  - If suffix is `+`, parse duration and **subtract `2000 ms`** to recover `rawMs`.
  - If `DNF(...)`, extract inner duration if present (else `0`) and set `SolvePenalty.dnf`.
- `Date`: `YYYY-MM-DD HH:MM:SS` (parsed as UTC if no timezone) or epoch.

### 2. CubeDesk (JSON export)
CubeDesk stores sessions and solves with boolean penalties and **second-based floats**:
```json
{
  "sessions": [
    { "id": "sess_1", "name": "Main 3x3", "order": 0, "created_at": 1700000000000 }
  ],
  "solves": [
    {
      "id": "sol_1",
      "session_id": "sess_1",
      "cube_type": "333",
      "raw_time": 12.23,
      "time": 14.23,
      "dnf": false,
      "plus_two": true,
      "scramble": "R' U' F2 ...",
      "created_at": 1700000012340,
      "ended_at": 1700000012340
    }
  ]
}
```
- Also support nested variant (`sessions[].solves[]`).
- **Time unit:** `raw_time` is in **seconds** (float) -> `(raw_time * 1000).round()`. If `raw_time` is absent, fall back to `time` and subtract `2000 ms` when `plus_two == true`.
- **Penalty:** `dnf == true` takes precedence over `plus_two == true` (`SolvePenalty.dnf` > `SolvePenalty.plus2` > `SolvePenalty.none`).
- **Timestamps:** Prefer `ended_at` -> `created_at` -> `started_at`. Accept either Unix epoch **ms** (int) or ISO-8601 string.
- **Event filter:** Map `cube_type == "333"` directly; keep other cube types listed as skipped (non-3x3) in the preview.
- **Comment:** Support optional `comment` or `notes` string if present.

### 3. Twisty Timer (TXT / CSV backup)
Semicolon-delimited, double-quoted rows (sometimes with no header row):
```text
"333";"Normal";"12217";"1609701323544";"L2 R2 F2 L2 F' L2 D2 ...";"0";"good lookahead"
```
- **Columns:** `Puzzle;Category;Time(millis);Date(millis);Scramble;Penalty;Comment`
- **`Time(millis)`:** **Raw** solve duration in milliseconds (penalty NOT pre-added).
- **`Date(millis)`:** Unix epoch **milliseconds**.
- **`Penalty`:** `"0"` = OK, `"1"` = `+2`, `"2"` = `DNF`.
- **Edge cases:** Handle optional header line, escaped `""` inside quoted comments, trailing blank lines, and Windows `\r\n` endings.

---

## CornerCut Standard Export Format (`cornercut.solves` v1)

A clean, self-describing, lossless JSON format built for reliable round-trips, future multi-event support, and easy parsing by other tools:

```json
{
  "schema": "cornercut.solves",
  "version": 1,
  "app": "CornerCut",
  "exportedAt": "2026-12-28T14:30:00.000Z",
  "events": ["333"],
  "stats": {
    "totalSolves": 412,
    "activeSolves": 412
  },
  "solves": [
    {
      "id": "550e8400-e29b-41d4-a716-446655440000",
      "event": "333",
      "rawMs": 10420,
      "penalty": "ok",
      "scramble": "R2 U' F2 D L2 B2 R D' F U2 L' R2 B2 F D L B' D2 R'",
      "comment": "smooth cross",
      "createdAt": "2026-12-28T14:12:05.120Z",
      "createdAtMs": 1766931125120,
      "updatedAt": "2026-12-28T14:12:05.120Z"
    }
  ]
}
```
- **`penalty` string enum:** `"ok"`, `"plus2"`, `"dnf"` (human-readable, unambiguous).
- **Exact timestamps:** Both ISO-8601 UTC (`createdAt`) for readability and integer `createdAtMs` for exact lossless round-tripping.
- **Additional interoperable exports (same Export sheet):**
  - **csTimer JSON** (`.txt` / `.json`): Imports directly into csTimer, CubeDesk, and most web timers.
  - **CSV** (`.csv`): Clean UTF-8 spreadsheet export (`No.,Event,DisplayTime,RawMs,Penalty,Scramble,Comment,CreatedAtUtc`).

---

## Architecture & Flow

```mermaid
flowchart LR
  File["Picked file (.json / .txt / .csv)"] --> Isolate["Isolate.run: Auto-Detect & Parse"]
  Isolate --> Parser{"Detected Source"}
  Parser -->|CornerCut JSON v1| Norm["Normalized ImportSolve[]"]
  Parser -->|csTimer JSON / CSV| Norm
  Parser -->|CubeDesk JSON| Norm
  Parser -->|Twisty Timer TXT/CSV| Norm
  Norm --> Preview["Import Preview Dialog<br/>(source, sessions, dupes, skipped)"]
  Preview -->|User confirms| Dedup["Deduplicate (ID + fingerprint)"]
  Dedup --> Batch["Drift Batch Insert (tx)"]
  Batch --> Done["CornerCutToast summary"]
```

---

## User Review Required

- **Two new lightweight packages needed in `pubspec.yaml`** (no Android storage permissions required — uses Android Scoped Storage / Storage Access Framework):
  - `file_picker: ^13.0.0` (pick `.json`, `.txt`, `.csv` via SAF; optionally save export directly to a user-chosen folder).
  - `share_plus: ^13.3.1` (export via native Android share sheet using `SharePlus.instance.share(ShareParams(files: [XFile(path)]))` from temp cache).
- **Non-3x3 solves:** Because CornerCut currently supports **3x3 (`"333"`)** only, solves from other puzzles (`222`, `444`, `pyram`, `skewb`, etc.) will be counted as skipped in the preview and not mixed into 3x3 averages.

---

## Open Questions

1. **Where should Import / Export live?** Recommended: a new **`DATA`** section in `ProfileScreen` (under `SETTINGS`) with `Import solves` and `Export solves` rows. *(Optional: add a subtle icon button in `HistoryScreen` too?)*
2. **Multi-session imports (csTimer / CubeDesk / Twisty Timer):** Let users pick which detected 3x3 sessions/categories to merge (defaulting all 3x3 sessions checked, non-3x3 disabled & shown as skipped)?
3. **Duplicate handling default:** Default to **Skip duplicates** (matching exact `id` for CornerCut JSON, or `(event, rawMs, penalty, normalizedScramble, createdAtSec)` fingerprint for external formats) with a toast reporting *"Imported X solves · Y duplicates skipped"*—or also offer a replace mode?
4. **Export delivery:** Support both **Save to device** (SAF save dialog) and **Share file** (Android share sheet), or start with **Share file** only?
5. **Export formats:** Ship all three (`CornerCut JSON`, `csTimer JSON`, `CSV`) with `CornerCut JSON` marked as Recommended?

---

## Proposed Changes

### 1. Dependencies & Icons
#### [MODIFY] `pubspec.yaml`
- Add `file_picker: ^13.0.0` and `share_plus: ^13.3.1`.

#### [MODIFY] `lib/core/widgets/cornercut_icons.dart`
- Add 3 bespoke duotone icons matching the existing 24x24 CornerCut icon set:
  - `CornerCutIconType.importData`
  - `CornerCutIconType.exportData`
  - `CornerCutIconType.fileCode`

### 2. Pure-Dart Import/Export Engine (`lib/features/data_transfer/domain/`)
#### [NEW] `lib/features/data_transfer/domain/transfer_models.dart`
- `TransferSource`, `ExportFormat`, `ParsedSolveCandidate`, `ParsedSessionSummary`, `ImportParseResult`, and `solveFingerprint(...)`.

#### [NEW] `lib/features/data_transfer/domain/solve_importers.dart`
- `parseSolveImport(String content, {String? fileName})` auto-detecting CornerCut JSON v1, csTimer JSON (including stringified `properties.sessionData`), csTimer CSV, CubeDesk JSON (flat & nested), and Twisty Timer TXT/CSV.

#### [NEW] `lib/features/data_transfer/domain/solve_exporters.dart`
- `exportSolves(List<Solve> solves, ExportFormat format, {DateTime? exportedAt})` and `buildExportFileName(...)`.

### 3. Batch Persistence & Platform IO
#### [MODIFY] `lib/data/repositories/solve_repository.dart`
- Add atomic `importSolves(List<Solve> solves)` using `_db.batch(...)` inside `_db.transaction(...)` with `InsertMode.insertOrIgnore`.
- Add `getExistingFingerprints({String event = '333'})`.

#### [NEW] `lib/features/data_transfer/data/transfer_file_service.dart`
- Abstract interface + default implementation wrapping `file_picker`, `share_plus`, and `path_provider` (BOM stripping, max file size guard e.g. `50 MB`).

### 4. UI (`lib/features/data_transfer/widgets/`)
#### [NEW] `lib/features/data_transfer/widgets/import_solves_dialog.dart`
- Geometric parse pulse, detected source badge, selectable 3x3 sessions, non-3x3/invalid counts, duplicate skip count, primary mint `Import N solves` button, toast summary, inline coral error handling.

#### [NEW] `lib/features/data_transfer/widgets/export_solves_dialog.dart`
- Format cards (`CornerCut JSON` Recommended, `csTimer JSON`, `CSV`), active solve count, zero-solve guard, Share / Save actions.

#### [MODIFY] `lib/features/profile/profile_screen.dart`
- Add `DATA` section below `SETTINGS` with `Import solves` and `Export solves`.

---

## Verification Plan

### Automated Tests
1. Unit tests (`test/features/data_transfer/solve_transfer_test.dart`): csTimer JSON/CSV, CubeDesk JSON (flat & nested), Twisty Timer TXT/CSV, CornerCut JSON v1 round-trip, interoperable exports, malformed input & BOM handling.
2. Repository tests (`test/data/repositories/solve_repository_test.dart`): batch `importSolves` atomicity, `insertOrIgnore`, fingerprint matching.
3. Widget tests (`test/features/data_transfer/transfer_dialogs_test.dart`): import preview, session toggles, duplicate skipping, export format switching & fake IO.
4. `flutter analyze` and `flutter test`.

### Manual Verification (Real Android Phone)
- Import real exports from csTimer, CubeDesk, and Twisty Timer via SAF (confirm no permission prompt).
- Verify times, `+2`, `DNF`, comments, dates, Ao5/Ao12, and History sparkline match source apps.
- Round-trip CornerCut JSON export -> wipe/reinstall -> re-import (and re-import duplicate skipping).
- Import CornerCut's csTimer JSON export into `cstimer.net`.
- Check share sheet targets and responsiveness on 5,000+ solves.
