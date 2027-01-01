import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/models/solve.dart';
import 'package:cornercut/data/repositories/solve_repository.dart';
import 'package:cornercut/features/data_transfer/domain/transfer_models.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late SolveRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = SolveRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('importSolves batch-inserts new rows, ignores existing IDs, and supports Undo soft-delete', () async {
    final t = DateTime.utc(2026, 12, 29, 10, 0);
    await repo.saveSolve(
      id: 'existing-1',
      event: '333',
      rawMs: 12000,
      penalty: SolvePenalty.none,
      scramble: 'R U',
      createdAt: t,
    );

    final batch = [
      Solve(
        id: 'existing-1',
        event: '333',
        rawMs: 9999,
        penalty: SolvePenalty.dnf,
        scramble: 'DIFFERENT',
        createdAt: t,
        updatedAt: t,
      ),
      Solve(
        id: 'new-1',
        event: '444',
        rawMs: 48200,
        penalty: SolvePenalty.plus2,
        scramble: 'Fw2 Rw',
        createdAt: t,
        updatedAt: t,
      ),
      Solve(
        id: 'new-2',
        event: '333oh',
        rawMs: 19500,
        penalty: SolvePenalty.none,
        scramble: "R U R' U'",
        createdAt: t,
        updatedAt: t,
      ),
    ];

    final insertedIds = await repo.importSolves(batch);
    expect(insertedIds, ['new-1', 'new-2']);

    final allActive = await repo.getAllActiveSolves();
    expect(allActive.length, 3);
    // Existing solve was not overwritten.
    final kept = await repo.getSolveById('existing-1');
    expect(kept?.rawMs, 12000);
    expect(kept?.penalty, SolvePenalty.none);

    // Undo soft-deletes only the newly inserted rows.
    await repo.softDeleteSolves(insertedIds);
    expect((await repo.getAllActiveSolves()).map((s) => s.id).toList(), ['existing-1']);
  });

  test('getExistingImportKeys keeps identical scrambles separate across events', () async {
    final t = DateTime.utc(2026, 12, 29, 10, 0, 5, 100);
    await repo.saveSolve(
      id: 'a',
      event: '333',
      rawMs: 12000,
      penalty: SolvePenalty.none,
      scramble: 'R U',
      createdAt: t,
    );

    final keys = await repo.getExistingImportKeys();
    expect(keys.ids, {'a'});
    expect(
      keys.fingerprints.contains(
        solveFingerprint(
          event: '333',
          rawMs: 12000,
          penalty: SolvePenalty.none,
          scramble: 'R   U',
          createdAt: t,
        ),
      ),
      isTrue,
    );
    expect(
      keys.fingerprints.contains(
        solveFingerprint(
          event: '333oh',
          rawMs: 12000,
          penalty: SolvePenalty.none,
          scramble: 'R U',
          createdAt: t,
        ),
      ),
      isFalse,
    );

    final baseKey = solveBaseFingerprint(
      event: '333',
      rawMs: 12000,
      scramble: 'R   U',
      createdAt: t,
    );
    expect(keys.byBaseFingerprint[baseKey]?.id, 'a');
    expect(keys.byBaseFingerprint[baseKey]?.penalty, SolvePenalty.none);

    final updated = await repo.updatePenalties([
      (id: 'a', penalty: SolvePenalty.plus2),
    ]);
    expect(updated, 1);
    expect((await repo.getSolveById('a'))?.penalty, SolvePenalty.plus2);
  });
}
