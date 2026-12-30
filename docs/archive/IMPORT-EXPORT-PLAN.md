> **Historical document:** Implementation plan for the shipped multi-event Import & Export feature. Retained for reference only.

# CornerCut — Multi-Event Solve Import & Export Plan

## Goal Description

Allow cubers migrating from **csTimer**, **CubeDesk**, or **Twisty Timer** to import their full multi-event solve history offline into CornerCut with accurate puzzle mapping (`3×3`, `2×2`, `4×4`–`7×7`, `3×3 OH`, `Pyraminx`, `Skewb`, `Megaminx`, `Square-1`, `Clock`, `3BLD`–`5BLD`, `FMC`), times, penalties (`OK` / `+2` / `DNF`), scrambles, comments, and UTC timestamps—and establish a clean, lossless **CornerCut standard export format** (alongside multi-event csTimer JSON and CSV exports) for backups and switching devices.

> [!NOTE]
> CornerCut's current Drift schema (`schemaVersion = 6`) already stores every required column (`id`, `event`, `rawMs`, `penalty`, `scramble`, `comment`, `createdAt`, `updatedAt`, `deletedAt`) plus composite index `idx_solves_event_active_created`. **No database migration is required.**

---

## Verified External Format & Multi-Event Mapping

All 16 official WCA events in `WcaEvent` are supported. Unknown/non-WCA types (e.g. `333mbf`, `fto`, `relay`, `magic`) are **never** silently merged into `3×3`: they appear unchecked in the import preview so the user can either assign a supported event manually or skip them.

### Canonical Event Mapping Table

| CornerCut `WcaEvent.id` | csTimer `opt.scrType` | CubeDesk `cube_type` | Twisty Timer `(Puzzle, Category)` |
| --- | --- | --- | --- |
| `333` | `333`, `333o` *(or omitted on default)* | `333` | `("333", *)` except OH/BLD/FMC |
| `222` | `222so`, `222o` | `222` | `("222", *)` |
| `444` | `444wca`, `444` | `444` | `("444", *)` except BLD |
| `555` | `555wca`, `555` | `555` | `("555", *)` except BLD |
| `666` | `666wca`, `666si` | `666` | `("666", *)` |
| `777` | `777wca`, `777si` | `777` | `("777", *)` |
| `333oh` | `333oh` | `333oh` | `("333", "OH")`, `("333oh", *)` |
| `pyram` | `pyrso`, `pyro` | `pyram`, `pyra` | `("pyra" \| "pyram", *)` |
| `skewb` | `skbso`, `skbo` | `skewb` | `("skewb", *)` |
| `minx` | `mgmp`, `mgmo` | `minx`, `mega` | `("mega" \| "minx", *)` |
| `sq1` | `sqrs`, `sq1` | `sq1` | `("sq1", *)` |
| `clock` | `clkwca`, `clko` | `clock` | `("clock", *)` |
| `333bf` | `333ni` | `333bf` | `("333", "BLD")`, `("333bf" \| "333bld", *)` |
| `444bf` | `444bld` | `444bf` | `("444", "BLD")`, `("444bf" \| "444bld", *)` |
| `555bf` | `555bld` | `555bf` | `("555", "BLD")`, `("555bf" \| "555bld", *)` |
| `333fm` | `333fm` | `333fm` | `("333", "FMC")`, `("333fm", *)` |

*(String matching is case-insensitive and trimmed. For csTimer CSV exports without `sessionData`, prompt the user in the preview dialog to pick the target `WcaEvent` — defaulting to the active event.)*

### 1. csTimer
- **Full JSON backup (`Export -> Export to file`)**
  - Session keys: `session1`, `session2`, ...
  - Solve tuple: `[[penalty, rawMs], scramble, comment, unixEpochSeconds]`
  - `penalty`: `0` = OK, `2000` = `+2`, `-1` = `DNF`. Read indices `0` and `1` only (older phase-split exports may include extra elements).
  - `timestamp`: Unix epoch **seconds** -> multiply by `1000` for UTC ms.
  - **Gotcha:** `properties.sessionData` is a **stringified JSON object**, not a nested map.
- **Single-session CSV (`No.;Time;Comment;Scramble;Date;P.1`)**
  - `;`-delimited header row. Subtract `2000 ms` from `+` suffixed times to recover `rawMs`; extract inner duration from `DNF(...)` when present (else `0`).
  - Parse `YYYY-MM-DD HH:MM:SS` as UTC when no timezone is present.

### 2. CubeDesk (JSON export)
- Flat (`sessions[]`, `solves[]`) and nested (`sessions[].solves[]`) variants.
- `raw_time` is float **seconds** -> `(raw_time * 1000).round()`. Fall back to `time` (subtracting `2000 ms` if `plus_two == true`).
- Precedence: `dnf == true` > `plus_two == true` > `none`.
- Timestamps: prefer `ended_at` -> `created_at` -> `started_at` (epoch ms int or ISO-8601).
- Notes: support optional `comment` or `notes` string.

### 3. Twisty Timer (TXT / CSV backup)
- `;`-delimited, double-quoted rows: `Puzzle;Category;Time(millis);Date(millis);Scramble;Penalty;Comment`
- `Time(millis)` is **raw** ms (penalty NOT pre-added).
- `Date(millis)` is Unix epoch **ms**.
- `Penalty`: `"0"` = OK, `"1"` = `+2`, `"2"` = `DNF`.
- Handle optional header line, escaped `""` inside quoted comments, blank lines, and `\r\n` endings.
- Map `(Puzzle, Category)` case-insensitively so e.g. `("333", "OH")` -> `333oh` and `("333", "BLD")` -> `333bf`.

---

## CornerCut Standard Export Format (`cornercut.solves` v1)

Lossless, self-describing UTF-8 JSON for backups and cross-device migration:

```json
{
  "schema": "cornercut.solves",
  "version": 1,
  "app": "CornerCut",
  "exportedAt": "2026-12-29T15:30:00.000Z",
  "events": ["333", "222", "444", "minx"],
  "stats": {
    "totalSolves": 412,
    "activeSolves": 412,
    "byEvent": {
      "333": 260,
      "222": 92,
      "444": 40,
      "minx": 20
    }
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
- **Export scope toggle:** **All events** (default) or **Current event only** (e.g. `4×4` only).
- Only **active (`deletedAt == null`)** solves are exported so soft-deleted solves never resurrect on restore.
- **`penalty` enum:** `"ok"`, `"plus2"`, `"dnf"`.
- **Additional interoperable exports (same Export dialog):**
  - **csTimer JSON** (`.txt` / `.json`): automatically splits solves into `session1`, `session2`, ... by `WcaEvent` with valid `properties.sessionData` (`opt.scrType`) so `cstimer.net` preserves every puzzle separately.
  - **CSV** (`.csv`): UTF-8 spreadsheet export (`No.,Event,DisplayTime,RawMs,Penalty,Scramble,Comment,CreatedAtUtc`).

---

## Architecture & Safety Guarantees

```mermaid
flowchart LR
  File["Picked file (.json / .txt / .csv)"] --> Guard["Size (<=50 MB) & BOM strip"]
  Guard --> Isolate["Isolate.run: Auto-Detect & Parse"]
  Isolate --> Map["Map external types -> WcaEvent?"]
  Map --> Preview["Glass Import Preview Dialog<br/>(sessions, event pills, dupes, unmapped)"]
  Preview -->|User confirms| Dedup["Cross-event dedup<br/>(id + event fingerprint)"]
  Dedup --> Tx["Drift transaction + batch<br/>(insertOrIgnore, all-or-nothing)"]
  Tx --> Toast["CornerCutToast + Undo"]
```

### Key Safety Rules
1. **Off-main-thread parsing:** Run file parsing inside `Isolate.run(...)` with UTF-8 BOM stripping and a `50 MB` file size guard.
2. **Strict numeric & timestamp validation:** Reject rows with non-finite, negative, or absurdly large durations (`> 86,400,000 ms` / 24 h) and report exact invalid counts in the preview before writing anything.
3. **Never pollute `3×3` stats:** Unknown external event types default to **unchecked / skipped** until the user explicitly picks a target `WcaEvent` using `EventPickerSheet`.
4. **Cross-event deduplication:** `getExistingFingerprints()` queries **all** active events keyed by `(event, rawMs, penalty, normalizedScramble, createdAtSec)`. Identical scrambles/times across different events (e.g. `333` vs `333oh`) never collide; re-importing the same file skips 100% of duplicates. For CornerCut JSON v1, match exact `id` first via `InsertMode.insertOrIgnore`.
5. **All-or-nothing persistence + Undo:** Insert via `_db.batch(...)` inside a single `_db.transaction(...)`. If anything fails, SQLite rolls back completely (zero partial imports). Track newly inserted IDs and expose a `CornerCutToast` **`Undo`** action (`softDeleteSolves(insertedIds)`).
6. **Zero storage permission prompts:** Use Android Storage Access Framework (`file_picker`) and share cache (`share_plus`).
7. **Consistent UI:** Build dialogs with CornerCut's frosted `GlassPanel`, `GlassActionButton`, and `PuzzleGlyph` icons — no flat legacy cards.

---

## Dependencies

Add to `pubspec.yaml`:
- `file_picker: ^13.0.0` — SAF open/save dialogs (`.json`, `.txt`, `.csv`).
- `share_plus: ^13.3.1` — native Android share sheet export from temp cache.

*(Verify exact latest compatible major versions with `flutter pub add` when implementing.)*

---

## Proposed File Changes

1. **Dependencies & icons**
   - `[MODIFY]` `pubspec.yaml` — add `file_picker` and `share_plus`.
   - `[MODIFY]` `lib/core/widgets/cornercut_icons.dart` — add `importData`, `exportData`, `fileCode`.
2. **Pure-Dart engine (`lib/features/data_transfer/domain/`)**
   - `[NEW]` `transfer_models.dart` — `TransferSource`, `ExportFormat`, `ExportScope`, `ParsedSolveCandidate`, `ParsedSessionSummary`, `ImportParseResult`, `solveFingerprint(...)`.
   - `[NEW]` `event_mapper.dart` — bidirectional mapping helpers between `WcaEvent` and csTimer / CubeDesk / Twisty Timer identifiers (including Twisty `(puzzle, category)` rules).
   - `[NEW]` `solve_importers.dart` — auto-detecting parsers for CornerCut JSON v1, csTimer JSON/CSV, CubeDesk JSON (flat & nested), and Twisty Timer TXT/CSV with row validation.
   - `[NEW]` `solve_exporters.dart` — multi-event exporters for CornerCut JSON v1, grouped csTimer JSON (with `sessionData`), and CSV, plus `buildExportFileName(...)`.
3. **Repository & platform IO**
   - `[MODIFY]` `lib/data/repositories/solve_repository.dart` — add atomic `importSolves(List<Solve>)` (returns newly inserted IDs) and `getExistingFingerprints()` across all active events.
   - `[NEW]` `lib/features/data_transfer/data/transfer_file_service.dart` — abstract interface + device implementation wrapping `file_picker`, `share_plus`, `path_provider`, BOM stripping, and 50 MB guard.
4. **Frosted Glass UI (`lib/features/data_transfer/widgets/`)**
   - `[NEW]` `import_solves_dialog.dart` — source badge, per-session checkboxes with `PuzzleGlyph` + editable `EventPickerSheet` override for unmapped/CSV sessions, duplicate/invalid counts, mint `Import N solves` action, Undo toast.
   - `[NEW]` `export_solves_dialog.dart` — scope toggle (`All events` / `Current event`), format cards (`CornerCut JSON` Recommended, `csTimer JSON`, `CSV`), per-event summary count, `Share` and `Save to device` actions.
   - `[MODIFY]` `lib/features/profile/profile_screen.dart` — add `DATA` section below `SETTINGS` with `Import solves` and `Export solves`.

---

## Execution Order (1 task at a time, tests first)

1. **Dependencies + pure-Dart `event_mapper.dart` & `transfer_models.dart`** (+ unit tests for all 16 events and aliases).
2. **Importers (`solve_importers.dart`)** (+ unit tests for csTimer JSON/CSV, CubeDesk flat/nested, Twisty TXT/CSV, CornerCut v1, BOM, malformed rows, unknown events).
3. **Exporters (`solve_exporters.dart`)** (+ round-trip tests and multi-session csTimer `sessionData` output test).
4. **Repository batch import & cross-event fingerprints** (+ transaction rollback, `insertOrIgnore`, and cross-event dedup tests).
5. **Platform file service + frosted glass Import/Export dialogs + Profile `DATA` section** (+ widget tests with fake IO).
6. **`flutter analyze`, full `flutter test`, and real Android phone verification** (actual csTimer/CubeDesk/Twisty exports, `cstimer.net` re-import check, 5,000+ solve performance).

---

## Open Decisions (defaults shown)

- **Location:** `DATA` section in `ProfileScreen` (below `SETTINGS`).
- **Default export scope:** `All events`, with one-tap toggle to `Current event only`.
- **Duplicate handling:** Skip duplicates by default with toast summary + **`Undo`** for newly inserted solves.
- **Export delivery:** Both **Share file** and **Save to device** (SAF).
- **Unknown puzzles:** Default unchecked/skipped in preview with optional manual mapping via `EventPickerSheet`.
