import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/models/solve.dart';
import 'package:cornercut/features/data_transfer/domain/transfer_models.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

/// Repository for reading, saving, updating, and soft-deleting solves in Drift.
class SolveRepository {
  final AppDatabase _db;
  final Uuid _uuid;
  final DateTime Function() _now;

  SolveRepository(
    this._db, {
    Uuid? uuid,
    DateTime Function()? now,
  })  : _uuid = uuid ?? const Uuid(),
        _now = now ?? DateTime.now;

  /// Watches all non-deleted solves across **all** events, ordered newest first.
  Stream<List<Solve>> watchAllActiveSolves() {
    final query = (_db.select(_db.solves)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm.desc(t.createdAt),
            (t) => OrderingTerm.desc(t.id),
          ]));
    return query.watch().map((rows) => rows.map(_fromRow).toList());
  }

  /// Fetches all non-deleted solves across **all** events, ordered newest first.
  Future<List<Solve>> getAllActiveSolves() async {
    final rows = await (_db.select(_db.solves)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm.desc(t.createdAt),
            (t) => OrderingTerm.desc(t.id),
          ]))
        .get();
    return rows.map(_fromRow).toList();
  }

  /// Watches active solve counts grouped by WCA event ID (e.g. `{'333': 185, '444': 12}`).
  Stream<Map<String, int>> watchEventCounts() {
    return watchAllActiveSolves().map((solves) {
      final counts = <String, int>{};
      for (final solve in solves) {
        counts[solve.event] = (counts[solve.event] ?? 0) + 1;
      }
      return counts;
    });
  }

  /// Watches all non-deleted solves for [event], ordered newest first.
  Stream<List<Solve>> watchActiveSolves({String event = '333'}) {
    final query = (_db.select(_db.solves)
          ..where((t) => t.event.equals(event) & t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm.desc(t.createdAt),
            (t) => OrderingTerm.desc(t.id),
          ]));
    return query.watch().map((rows) => rows.map(_fromRow).toList());
  }

  /// Fetches all non-deleted solves for [event], ordered newest first.
  Future<List<Solve>> getActiveSolves({String event = '333'}) async {
    final rows = await (_db.select(_db.solves)
          ..where((t) => t.event.equals(event) & t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm.desc(t.createdAt),
            (t) => OrderingTerm.desc(t.id),
          ]))
        .get();
    return rows.map(_fromRow).toList();
  }

  /// Fetches a solve by [id] regardless of deletion state.
  Future<Solve?> getSolveById(String id) async {
    final row = await (_db.select(_db.solves)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : _fromRow(row);
  }

  /// Inserts a new solve with UTC timestamps and a generated UUID if [id] is omitted.
  Future<Solve> saveSolve({
    String? id,
    String event = '333',
    required int rawMs,
    required SolvePenalty penalty,
    required String scramble,
    String? comment,
    DateTime? createdAt,
  }) async {
    final nowUtc = _now().toUtc();
    final createdUtc = (createdAt ?? nowUtc).toUtc();
    final normalizedComment = _normalizeComment(comment);
    final solve = Solve(
      id: id ?? _uuid.v4(),
      event: event,
      rawMs: rawMs,
      penalty: penalty,
      scramble: scramble,
      comment: normalizedComment,
      createdAt: createdUtc,
      updatedAt: nowUtc,
    );

    await _db.into(_db.solves).insertOnConflictUpdate(
          SolvesCompanion.insert(
            id: solve.id,
            event: Value(solve.event),
            rawMs: solve.rawMs,
            penalty: solve.penalty,
            scramble: solve.scramble,
            comment: Value(solve.comment),
            createdAt: solve.createdAt,
            updatedAt: solve.updatedAt,
            deletedAt: const Value(null),
          ),
        );

    return solve;
  }

  /// Updates the penalty on an existing solve and bumps `updatedAt`.
  Future<Solve?> updatePenalty(String id, SolvePenalty penalty) async {
    final existing = await getSolveById(id);
    if (existing == null) {
      return null;
    }

    final nowUtc = _now().toUtc();
    await (_db.update(_db.solves)..where((t) => t.id.equals(id))).write(
      SolvesCompanion(
        penalty: Value(penalty),
        updatedAt: Value(nowUtc),
      ),
    );
    return existing.copyWith(penalty: penalty, updatedAt: nowUtc);
  }

  /// Updates (or clears when blank) the note/comment on an existing solve.
  Future<Solve?> updateComment(String id, String? comment) async {
    final existing = await getSolveById(id);
    if (existing == null) {
      return null;
    }

    final normalized = _normalizeComment(comment);
    final nowUtc = _now().toUtc();
    await (_db.update(_db.solves)..where((t) => t.id.equals(id))).write(
      SolvesCompanion(
        comment: Value(normalized),
        updatedAt: Value(nowUtc),
      ),
    );
    return existing.copyWith(
      comment: normalized,
      clearComment: normalized == null,
      updatedAt: nowUtc,
    );
  }

  /// Soft-deletes a solve by setting `deletedAt` to UTC now.
  Future<void> softDeleteSolve(String id) async {
    final nowUtc = _now().toUtc();
    await (_db.update(_db.solves)..where((t) => t.id.equals(id))).write(
      SolvesCompanion(
        deletedAt: Value(nowUtc),
        updatedAt: Value(nowUtc),
      ),
    );
  }

  /// Soft-deletes multiple solves in chunked updates (safe on older SQLite bind limits).
  Future<void> softDeleteSolves(Iterable<String> ids) async {
    final idList = ids.toList();
    if (idList.isEmpty) {
      return;
    }
    final nowUtc = _now().toUtc();
    await _db.transaction(() async {
      for (int i = 0; i < idList.length; i += 500) {
        final end = (i + 500) < idList.length ? i + 500 : idList.length;
        final chunk = idList.sublist(i, end);
        await (_db.update(_db.solves)..where((t) => t.id.isIn(chunk))).write(
          SolvesCompanion(
            deletedAt: Value(nowUtc),
            updatedAt: Value(nowUtc),
          ),
        );
      }
    });
  }

  /// Restores a previously soft-deleted solve for Undo support.
  Future<void> restoreSolve(String id) async {
    final nowUtc = _now().toUtc();
    await (_db.update(_db.solves)..where((t) => t.id.equals(id))).write(
      SolvesCompanion(
        deletedAt: const Value(null),
        updatedAt: Value(nowUtc),
      ),
    );
  }

  /// Restores multiple previously soft-deleted solves in chunked updates.
  Future<void> restoreSolves(Iterable<String> ids) async {
    final idList = ids.toList();
    if (idList.isEmpty) {
      return;
    }
    final nowUtc = _now().toUtc();
    await _db.transaction(() async {
      for (int i = 0; i < idList.length; i += 500) {
        final end = (i + 500) < idList.length ? i + 500 : idList.length;
        final chunk = idList.sublist(i, end);
        await (_db.update(_db.solves)..where((t) => t.id.isIn(chunk))).write(
          SolvesCompanion(
            deletedAt: const Value(null),
            updatedAt: Value(nowUtc),
          ),
        );
      }
    });
  }

  /// Updates penalties on multiple solves inside a single transaction.
  Future<int> updatePenalties(
    List<({String id, SolvePenalty penalty})> updates,
  ) async {
    if (updates.isEmpty) {
      return 0;
    }
    final nowUtc = _now().toUtc();
    return _db.transaction(() async {
      var changed = 0;
      for (final u in updates) {
        final count = await (_db.update(_db.solves)
              ..where((t) => t.id.equals(u.id)))
            .write(
          SolvesCompanion(
            penalty: Value(u.penalty),
            updatedAt: Value(nowUtc),
          ),
        );
        changed += count;
      }
      return changed;
    });
  }

  /// Returns cross-event deduplication fingerprints, exact IDs, and
  /// penalty-agnostic base keys for active solves across **all** WCA events
  /// (uses zero SQL bind parameters for 50k+ scalability).
  Future<
      ({
        Set<String> ids,
        Set<String> fingerprints,
        Map<String, ({String id, SolvePenalty penalty})> byBaseFingerprint,
      })> getExistingImportKeys() async {
    final rows = await (_db.select(_db.solves)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final ids = <String>{};
    final fingerprints = <String>{};
    final byBaseFingerprint = <String, ({String id, SolvePenalty penalty})>{};
    for (final row in rows) {
      ids.add(row.id);
      fingerprints.add(
        solveFingerprint(
          event: row.event,
          rawMs: row.rawMs,
          penalty: row.penalty,
          scramble: row.scramble,
          createdAt: row.createdAt,
        ),
      );
      final baseFp = solveBaseFingerprint(
        event: row.event,
        rawMs: row.rawMs,
        scramble: row.scramble,
        createdAt: row.createdAt,
      );
      byBaseFingerprint.putIfAbsent(
        baseFp,
        () => (id: row.id, penalty: row.penalty),
      );
    }
    return (
      ids: ids,
      fingerprints: fingerprints,
      byBaseFingerprint: byBaseFingerprint,
    );
  }

  /// Atomically batch-inserts [solves] inside a single SQLite transaction using
  /// `insertOrIgnore`, returning the exact IDs of newly inserted rows for Undo.
  Future<List<String>> importSolves(List<Solve> solves) async {
    if (solves.isEmpty) {
      return const [];
    }
    return _db.transaction(() async {
      final existingRows = await (_db.selectOnly(_db.solves)
            ..addColumns([_db.solves.id]))
          .get();
      final existingIds = {
        for (final row in existingRows) row.read(_db.solves.id)!,
      };

      final insertedIds = <String>[];
      final seenInBatch = <String>{};
      final companions = <SolvesCompanion>[];

      for (final s in solves) {
        if (existingIds.contains(s.id) || !seenInBatch.add(s.id)) {
          continue;
        }
        insertedIds.add(s.id);
        companions.add(
          SolvesCompanion.insert(
            id: s.id,
            event: Value(s.event),
            rawMs: s.rawMs,
            penalty: s.penalty,
            scramble: s.scramble,
            comment: Value(s.comment),
            createdAt: s.createdAt.toUtc(),
            updatedAt: s.updatedAt.toUtc(),
            deletedAt: const Value(null),
          ),
        );
      }

      if (companions.isNotEmpty) {
        await _db.batch((batch) {
          batch.insertAll(
            _db.solves,
            companions,
            mode: InsertMode.insertOrIgnore,
          );
        });
      }
      return insertedIds;
    });
  }

  static String? _normalizeComment(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }

  static Solve _fromRow(SolveRow row) {
    return Solve(
      id: row.id,
      event: row.event,
      rawMs: row.rawMs,
      penalty: row.penalty,
      scramble: row.scramble,
      comment: row.comment,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      deletedAt: row.deletedAt,
    );
  }
}
