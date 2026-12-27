import 'package:chronospin/core/utils/time_formatter.dart';
import 'package:chronospin/data/database/app_database.dart';
import 'package:chronospin/data/models/solve.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

/// Repository for reading, saving, updating, and soft-deleting solves in Drift.
class SolveRepository {
  final AppDatabase _db;
  final Uuid _uuid;

  SolveRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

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
    DateTime? createdAt,
  }) async {
    final nowUtc = DateTime.now().toUtc();
    final createdUtc = (createdAt ?? nowUtc).toUtc();
    final solve = Solve(
      id: id ?? _uuid.v4(),
      event: event,
      rawMs: rawMs,
      penalty: penalty,
      scramble: scramble,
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

    final nowUtc = DateTime.now().toUtc();
    await (_db.update(_db.solves)..where((t) => t.id.equals(id))).write(
      SolvesCompanion(
        penalty: Value(penalty),
        updatedAt: Value(nowUtc),
      ),
    );
    return existing.copyWith(penalty: penalty, updatedAt: nowUtc);
  }

  /// Soft-deletes a solve by setting `deletedAt` to UTC now.
  Future<void> softDeleteSolve(String id) async {
    final nowUtc = DateTime.now().toUtc();
    await (_db.update(_db.solves)..where((t) => t.id.equals(id))).write(
      SolvesCompanion(
        deletedAt: Value(nowUtc),
        updatedAt: Value(nowUtc),
      ),
    );
  }

  /// Restores a previously soft-deleted solve for 5 s Undo support.
  Future<void> restoreSolve(String id) async {
    final nowUtc = DateTime.now().toUtc();
    await (_db.update(_db.solves)..where((t) => t.id.equals(id))).write(
      SolvesCompanion(
        deletedAt: const Value(null),
        updatedAt: Value(nowUtc),
      ),
    );
  }

  static Solve _fromRow(SolveRow row) {
    return Solve(
      id: row.id,
      event: row.event,
      rawMs: row.rawMs,
      penalty: row.penalty,
      scramble: row.scramble,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      deletedAt: row.deletedAt,
    );
  }
}
