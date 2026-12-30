import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/models/alg_progress.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

/// Repository for Learn case progress and user-created algorithm variants.
class AlgRepository {
  final AppDatabase _db;
  final Uuid _uuid;

  AlgRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  /// Watches persisted progress rows keyed by case ID. Cases without rows are
  /// represented by [AlgProgress.empty] at the consumer.
  Stream<Map<String, AlgProgress>> watchProgressMap() {
    return _db.select(_db.algCaseProgress).watch().map((rows) {
      return {
        for (final row in rows) row.caseId: _fromProgressRow(row),
      };
    });
  }

  /// Fetches progress for [caseId], returning defaults when no row exists yet.
  Future<AlgProgress> getProgress(String caseId) async {
    final row = await (_db.select(_db.algCaseProgress)
          ..where((t) => t.caseId.equals(caseId)))
        .getSingleOrNull();
    return row == null ? AlgProgress.empty(caseId) : _fromProgressRow(row);
  }

  /// Persists the learning status for [caseId].
  Future<void> setStatus(String caseId, AlgProgressStatus status) async {
    await _updateProgress(caseId, status: Value(status));
  }

  /// Persists a note for [caseId]. Blank notes are stored as `null`.
  Future<void> setNote(String caseId, String? note) async {
    final trimmed = note?.trim();
    final normalized = trimmed == null || trimmed.isEmpty ? null : trimmed;
    await _updateProgress(caseId, note: Value<String?>(normalized));
  }

  /// Selects a custom algorithm for [caseId], or `null` for the built-in.
  Future<void> selectAlg(String caseId, String? customAlgId) async {
    if (customAlgId != null) {
      final custom = await (_db.select(_db.customAlgs)
            ..where(
              (t) => t.id.equals(customAlgId) & t.deletedAt.isNull(),
            ))
          .getSingleOrNull();
      if (custom == null || custom.caseId != caseId) {
        throw ArgumentError.value(
          customAlgId,
          'customAlgId',
          'Custom algorithm not found for case $caseId.',
        );
      }
    }
    await _updateProgress(caseId, selectedAlgId: Value<String?>(customAlgId));
  }

  /// Watches all active custom algorithms, oldest first.
  Stream<List<CustomAlg>> watchCustomAlgs() {
    final query = _db.select(_db.customAlgs)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([
        (t) => OrderingTerm.asc(t.createdAt),
        (t) => OrderingTerm.asc(t.id),
      ]);
    return query.watch().map(
      (rows) => rows.map(_fromCustomRow).toList(),
    );
  }

  /// Fetches active custom algorithms for [caseId], oldest first.
  Future<List<CustomAlg>> getCustomAlgs(String caseId) async {
    final query = _db.select(_db.customAlgs)
      ..where((t) => t.caseId.equals(caseId) & t.deletedAt.isNull())
      ..orderBy([
        (t) => OrderingTerm.asc(t.createdAt),
        (t) => OrderingTerm.asc(t.id),
      ]);
    final rows = await query.get();
    return rows.map(_fromCustomRow).toList();
  }

  /// Creates and persists a custom algorithm variant for [caseId].
  Future<CustomAlg> addCustomAlg({
    required String caseId,
    required String algorithm,
    String? id,
    DateTime? createdAt,
  }) async {
    final normalized = _normalizeAlgorithm(algorithm);
    final now = _utcNow();
    final custom = CustomAlg(
      id: id ?? _uuid.v4(),
      caseId: caseId,
      algorithm: normalized,
      createdAt: _truncateToMillis(createdAt ?? now),
      updatedAt: now,
    );
    await _db.into(_db.customAlgs).insert(
          CustomAlgsCompanion(
            id: Value(custom.id),
            caseId: Value(custom.caseId),
            algorithm: Value(custom.algorithm),
            createdAt: Value(custom.createdAt),
            updatedAt: Value(custom.updatedAt),
            deletedAt: const Value(null),
          ),
        );
    return custom;
  }

  /// Updates the algorithm text of an active custom variant.
  Future<CustomAlg?> updateCustomAlg(String id, String algorithm) async {
    final normalized = _normalizeAlgorithm(algorithm);
    final existing = await (_db.select(_db.customAlgs)
          ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
        .getSingleOrNull();
    if (existing == null) {
      return null;
    }
    final now = _utcNow();
    await (_db.update(_db.customAlgs)..where((t) => t.id.equals(id))).write(
      CustomAlgsCompanion(
        algorithm: Value(normalized),
        updatedAt: Value(now),
      ),
    );
    return CustomAlg(
      id: existing.id,
      caseId: existing.caseId,
      algorithm: normalized,
      createdAt: existing.createdAt,
      updatedAt: now,
    );
  }

  /// Soft-deletes a custom variant. If it was selected, selection falls back
  /// to the built-in (`selectedAlgId == null`).
  Future<DeletedCustomAlg?> softDeleteCustomAlg(String id) {
    return _db.transaction(() async {
      final existing = await (_db.select(_db.customAlgs)
            ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
          .getSingleOrNull();
      if (existing == null) {
        return null;
      }
      final now = _utcNow();
      await (_db.update(_db.customAlgs)..where((t) => t.id.equals(id))).write(
        CustomAlgsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      final progress = await (_db.select(_db.algCaseProgress)
            ..where((t) => t.caseId.equals(existing.caseId)))
          .getSingleOrNull();
      final wasSelected = progress?.selectedAlgId == existing.id;
      if (wasSelected) {
        await (_db.update(_db.algCaseProgress)
              ..where((t) => t.caseId.equals(existing.caseId)))
            .write(
          AlgCaseProgressCompanion(
            selectedAlgId: const Value(null),
            updatedAt: Value(now),
          ),
        );
      }
      return DeletedCustomAlg(
        id: existing.id,
        caseId: existing.caseId,
        wasSelected: wasSelected,
      );
    });
  }

  /// Restores a soft-deleted custom variant. Pass [restoreSelection] to
  /// re-select it on its case (used by Undo).
  Future<void> restoreCustomAlg(
    String id, {
    bool restoreSelection = false,
  }) {
    return _db.transaction(() async {
      final existing = await (_db.select(_db.customAlgs)
            ..where((t) => t.id.equals(id)))
          .getSingleOrNull();
      if (existing == null) {
        return;
      }
      final now = _utcNow();
      await (_db.update(_db.customAlgs)..where((t) => t.id.equals(id))).write(
        CustomAlgsCompanion(
          deletedAt: const Value(null),
          updatedAt: Value(now),
        ),
      );
      if (restoreSelection) {
        final current = await getProgress(existing.caseId);
        await _db.into(_db.algCaseProgress).insertOnConflictUpdate(
              AlgCaseProgressCompanion(
                caseId: Value(existing.caseId),
                status: Value(current.status),
                note: Value(current.note),
                selectedAlgId: Value<String?>(existing.id),
                updatedAt: Value(now),
              ),
            );
      }
    });
  }

  /// Clears all Learn progress and custom algorithms.
  Future<void> clearAllLearnData() {
    return _db.transaction(() async {
      await _db.delete(_db.customAlgs).go();
      await _db.delete(_db.algCaseProgress).go();
    });
  }

  Future<void> _updateProgress(
    String caseId, {
    Value<AlgProgressStatus>? status,
    Value<String?>? note,
    Value<String?>? selectedAlgId,
  }) async {
    final current = await getProgress(caseId);
    final now = _utcNow();
    await _db.into(_db.algCaseProgress).insertOnConflictUpdate(
          AlgCaseProgressCompanion(
            caseId: Value(caseId),
            status: status ?? Value(current.status),
            note: note ?? Value(current.note),
            selectedAlgId:
                selectedAlgId ?? Value<String?>(current.selectedAlgId),
            updatedAt: Value(now),
          ),
        );
  }

  static DateTime _utcNow() {
    return _truncateToMillis(DateTime.now().toUtc());
  }

  static DateTime _truncateToMillis(DateTime value) {
    final utc = value.toUtc();
    return DateTime.fromMillisecondsSinceEpoch(
      utc.millisecondsSinceEpoch,
      isUtc: true,
    );
  }

  static String _normalizeAlgorithm(String algorithm) {
    final trimmed = algorithm.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(
        algorithm,
        'algorithm',
        'Algorithm cannot be blank.',
      );
    }
    return trimmed;
  }

  static AlgProgress _fromProgressRow(AlgCaseProgressRow row) {
    return AlgProgress(
      caseId: row.caseId,
      status: row.status,
      note: row.note,
      selectedAlgId: row.selectedAlgId,
      updatedAt: row.updatedAt,
    );
  }

  static CustomAlg _fromCustomRow(CustomAlgRow row) {
    return CustomAlg(
      id: row.id,
      caseId: row.caseId,
      algorithm: row.algorithm,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }
}
