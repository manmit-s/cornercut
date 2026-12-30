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
}
