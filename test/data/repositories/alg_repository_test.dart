import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/models/alg_progress.dart';
import 'package:cornercut/data/repositories/alg_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late AlgRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = AlgRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('alg progress', () {
    test('returns defaults for cases without a stored row', () async {
      final progress = await repo.getProgress('T');
      expect(progress.caseId, 'T');
      expect(progress.status, AlgProgressStatus.notStarted);
      expect(progress.note, isNull);
      expect(progress.selectedAlgId, isNull);
      expect(progress.updatedAt, isNull);
    });

    test('persists status, note, and selection while preserving other fields', () async {
      await repo.setStatus('T', AlgProgressStatus.learning);
      await repo.setNote('T', '  Watch the thumb flick  ');
      final custom = await repo.addCustomAlg(
        caseId: 'T',
        algorithm: "R U R' U' R' F R2 U' R' U' R U R' F'",
      );
      await repo.selectAlg('T', custom.id);

      var progress = await repo.getProgress('T');
      expect(progress.status, AlgProgressStatus.learning);
      expect(progress.note, 'Watch the thumb flick');
      expect(progress.selectedAlgId, custom.id);
      expect(progress.updatedAt, isNotNull);

      await repo.setStatus('T', AlgProgressStatus.mastered);
      progress = await repo.getProgress('T');
      expect(progress.status, AlgProgressStatus.mastered);
      expect(progress.note, 'Watch the thumb flick');
      expect(progress.selectedAlgId, custom.id);

      await repo.setNote('T', '   ');
      progress = await repo.getProgress('T');
      expect(progress.note, isNull);
      expect(progress.selectedAlgId, custom.id);

      await repo.selectAlg('T', null);
      progress = await repo.getProgress('T');
      expect(progress.selectedAlgId, isNull);
    });

    test('watchProgressMap emits persisted rows', () async {
      final emissions = <Map<String, AlgProgress>>[];
      final sub = repo.watchProgressMap().listen(emissions.add);
      await pumpEventQueue();
      await repo.setStatus('Aa', AlgProgressStatus.learning);
      await repo.setStatus('H', AlgProgressStatus.mastered);
      await pumpEventQueue();

      expect(emissions, isNotEmpty);
      expect(emissions.last['Aa']?.status, AlgProgressStatus.learning);
      expect(emissions.last['H']?.status, AlgProgressStatus.mastered);
      expect(emissions.last.containsKey('T'), isFalse);
      await sub.cancel();
    });

    test('rejects selecting a custom algorithm that does not exist', () async {
      expect(
        () => repo.selectAlg('T', 'missing'),
        throwsArgumentError,
      );
    });

    test('selecting another case custom algorithm is rejected', () async {
      final tAlg = await repo.addCustomAlg(caseId: 'T', algorithm: 'R U');
      expect(
        () => repo.selectAlg('H', tAlg.id),
        throwsArgumentError,
      );
    });
  });

  group('custom algorithms', () {
    test('adds, lists and updates custom algorithms per case', () async {
      final custom = await repo.addCustomAlg(
        caseId: 'T',
        algorithm: "R U R' U'",
      );
      expect(custom.caseId, 'T');
      expect(custom.algorithm, "R U R' U'");
      expect(custom.createdAt.isUtc, isTrue);
      expect(custom.updatedAt.isUtc, isTrue);

      final second = await repo.addCustomAlg(caseId: 'T', algorithm: 'R U2');
      await repo.addCustomAlg(caseId: 'H', algorithm: 'M2');

      expect(
        (await repo.getCustomAlgs('T')).map((a) => a.id).toSet(),
        {custom.id, second.id},
      );
      expect((await repo.getCustomAlgs('H')).length, 1);

      final updated = await repo.updateCustomAlg(custom.id, "R U R' U2");
      expect(updated?.algorithm, "R U R' U2");
      expect(updated?.createdAt, custom.createdAt);
      expect(
        (await repo.getCustomAlgs('T'))
            .firstWhere((a) => a.id == custom.id)
            .algorithm,
        "R U R' U2",
      );
      expect(await repo.updateCustomAlg('missing', 'R'), isNull);
    });

    test('rejects blank algorithms', () async {
      expect(
        () => repo.addCustomAlg(caseId: 'T', algorithm: '   '),
        throwsArgumentError,
      );
      final custom = await repo.addCustomAlg(caseId: 'T', algorithm: 'R U');
      expect(
        () => repo.updateCustomAlg(custom.id, '  '),
        throwsArgumentError,
      );
    });

    test('soft deleting the selected custom falls back to default and undo restores', () async {
      final custom = await repo.addCustomAlg(caseId: 'T', algorithm: 'R U');
      await repo.selectAlg('T', custom.id);
      expect((await repo.getProgress('T')).selectedAlgId, custom.id);

      final deleted = await repo.softDeleteCustomAlg(custom.id);
      expect(deleted, isNotNull);
      expect(deleted!.wasSelected, isTrue);
      expect((await repo.getProgress('T')).selectedAlgId, isNull);
      expect(await repo.getCustomAlgs('T'), isEmpty);

      await repo.restoreCustomAlg(custom.id, restoreSelection: true);
      expect((await repo.getProgress('T')).selectedAlgId, custom.id);
      expect((await repo.getCustomAlgs('T')).single.id, custom.id);
    });

    test('deleting an unselected custom leaves the selected custom intact', () async {
      final selected = await repo.addCustomAlg(caseId: 'T', algorithm: 'R U');
      final other = await repo.addCustomAlg(caseId: 'T', algorithm: 'R U2');
      await repo.selectAlg('T', selected.id);

      final deleted = await repo.softDeleteCustomAlg(other.id);
      expect(deleted?.wasSelected, isFalse);
      expect((await repo.getProgress('T')).selectedAlgId, selected.id);

      await repo.restoreCustomAlg(other.id);
      expect((await repo.getProgress('T')).selectedAlgId, selected.id);
      expect((await repo.getCustomAlgs('T')).length, 2);
    });

    test('watchCustomAlgs omits soft-deleted rows and emits restores', () async {
      final emissions = <List<CustomAlg>>[];
      final sub = repo.watchCustomAlgs().listen(emissions.add);
      await pumpEventQueue();

      final custom = await repo.addCustomAlg(caseId: 'T', algorithm: 'R U');
      await pumpEventQueue();
      expect(emissions.last.map((a) => a.id), [custom.id]);

      await repo.softDeleteCustomAlg(custom.id);
      await pumpEventQueue();
      expect(emissions.last, isEmpty);

      await repo.restoreCustomAlg(custom.id);
      await pumpEventQueue();
      expect(emissions.last.single.id, custom.id);
      await sub.cancel();
    });
  });

  test('clearAllLearnData removes progress and custom algorithms', () async {
    await repo.setStatus('T', AlgProgressStatus.learning);
    await repo.setNote('T', 'note');
    final custom = await repo.addCustomAlg(caseId: 'T', algorithm: 'R U');
    await repo.selectAlg('T', custom.id);
    final deleted = await repo.addCustomAlg(caseId: 'H', algorithm: 'M2');
    await repo.softDeleteCustomAlg(deleted.id);

    await repo.clearAllLearnData();

    expect(await repo.getProgress('T'), AlgProgress.empty('T'));
    expect(await repo.getCustomAlgs('T'), isEmpty);
    expect(await repo.getCustomAlgs('H'), isEmpty);
    final rows = await db.select(db.customAlgs).get();
    expect(rows, isEmpty);
  });

  group('backup v2 import merging', () {
    test('deduplicates custom algs by id and normalized content and maps selectedAlgId', () async {
      final local = await repo.addCustomAlg(
        caseId: 'T',
        algorithm: "R U   R' U'",
      );
      final tOld = DateTime.utc(2026, 12, 1, 10);
      final tNew = DateTime.utc(2026, 12, 2, 10);

      final res1 = await repo.importCustomAlgs([
        // Same content under a different ID -> mapped to local.id, skipped
        CustomAlg(
          id: 'backup-dup-id',
          caseId: 'T',
          algorithm: "R U R' U'",
          createdAt: tOld,
          updatedAt: tOld,
        ),
        // Brand new custom alg
        CustomAlg(
          id: 'backup-new-id',
          caseId: 'H',
          algorithm: "M2 U M2 U2 M2 U M2",
          createdAt: tOld,
          updatedAt: tNew,
        ),
      ]);
      expect(res1.inserted, 1);
      expect(res1.skipped, 1);
      expect(res1.idMap['backup-dup-id'], local.id);
      expect(res1.idMap['backup-new-id'], 'backup-new-id');

      // Re-importing the same batch inserts nothing.
      final res2 = await repo.importCustomAlgs([
        CustomAlg(
          id: 'backup-new-id',
          caseId: 'H',
          algorithm: "M2 U M2 U2 M2 U M2",
          createdAt: tOld,
          updatedAt: tNew,
        ),
      ]);
      expect(res2.inserted, 0);
      expect(res2.skipped, 1);
      expect((await repo.getCustomAlgs('T')).length, 1);
      expect((await repo.getCustomAlgs('H')).length, 1);
    });

    test('merges learn progress with newer-updatedAt-wins and clears dangling selection', () async {
      final localAlg = await repo.addCustomAlg(caseId: 'T', algorithm: "R U R' U'");
      final tOlder = DateTime.utc(2026, 12, 1, 10);
      final tNewer = DateTime.utc(2026, 12, 5, 10);

      final first = await repo.importLearnProgress(
        [
          AlgProgress(
            caseId: 'T',
            status: AlgProgressStatus.learning,
            note: 'incoming note',
            selectedAlgId: 'backup-alg-for-t',
            updatedAt: tNewer,
          ),
          AlgProgress(
            caseId: 'Ua',
            status: AlgProgressStatus.mastered,
            selectedAlgId: 'non-existent-alg',
            updatedAt: tOlder,
          ),
        ],
        algIdMap: {'backup-alg-for-t': localAlg.id},
      );
      expect(first.applied, 2);
      expect(first.skipped, 0);

      final tProg = await repo.getProgress('T');
      expect(tProg.status, AlgProgressStatus.learning);
      expect(tProg.note, 'incoming note');
      expect(tProg.selectedAlgId, localAlg.id);

      final uaProg = await repo.getProgress('Ua');
      expect(uaProg.status, AlgProgressStatus.mastered);
      expect(uaProg.selectedAlgId, isNull);

      // Re-importing identical or older timestamps is skipped (idempotent).
      final second = await repo.importLearnProgress([
        AlgProgress(
          caseId: 'T',
          status: AlgProgressStatus.notStarted,
          note: 'stale overwrite',
          updatedAt: tOlder,
        ),
        AlgProgress(
          caseId: 'Ua',
          status: AlgProgressStatus.mastered,
          updatedAt: tOlder,
        ),
      ]);
      expect(second.applied, 0);
      expect(second.skipped, 2);
      expect((await repo.getProgress('T')).note, 'incoming note');
    });

    test('persists and imports valid builtin: IDs and rejects wrong-case builtin: IDs', () async {
      await repo.selectAlg('T', 'builtin:T:1');
      expect((await repo.getProgress('T')).selectedAlgId, 'builtin:T:1');

      expect(
        () => repo.selectAlg('T', 'builtin:H:1'),
        throwsArgumentError,
      );

      final res = await repo.importLearnProgress([
        AlgProgress(
          caseId: 'Ua',
          status: AlgProgressStatus.learning,
          selectedAlgId: 'builtin:Ua:2',
          updatedAt: DateTime.utc(2026, 12, 10),
        ),
        AlgProgress(
          caseId: 'Ub',
          status: AlgProgressStatus.learning,
          selectedAlgId: 'builtin:WRONG:1',
          updatedAt: DateTime.utc(2026, 12, 10),
        ),
      ]);
      expect(res.applied, 2);
      expect((await repo.getProgress('Ua')).selectedAlgId, 'builtin:Ua:2');
      expect((await repo.getProgress('Ub')).selectedAlgId, isNull);
    });
  });
}
