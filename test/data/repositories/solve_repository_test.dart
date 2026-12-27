import 'dart:io';

import 'package:chronospin/core/utils/time_formatter.dart';
import 'package:chronospin/data/database/app_database.dart';
import 'package:chronospin/data/repositories/profile_repository.dart';
import 'package:chronospin/data/repositories/settings_repository.dart';
import 'package:chronospin/data/repositories/solve_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late AppDatabase db;
  late SolveRepository solveRepo;
  late ProfileRepository profileRepo;
  late SettingsRepository settingsRepo;
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('cornercut_repo_test_');
    db = AppDatabase.forTesting(NativeDatabase.memory());
    solveRepo = SolveRepository(db);
    profileRepo = ProfileRepository(
      db,
      getAvatarDirectory: () async => tempDir,
    );
    settingsRepo = SettingsRepository(db);
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('SolveRepository', () {
    test('saves solve with UUID, UTC timestamps, and returns newest first', () async {
      final t1 = DateTime(2026, 12, 26, 10, 0);
      final t2 = DateTime(2026, 12, 27, 11, 0);

      final s1 = await solveRepo.saveSolve(
        rawMs: 12345,
        penalty: SolvePenalty.none,
        scramble: "R U R' U'",
        createdAt: t1,
      );
      final s2 = await solveRepo.saveSolve(
        rawMs: 9876,
        penalty: SolvePenalty.plus2,
        scramble: "F R U' R' F'",
        createdAt: t2,
      );

      expect(s1.id, isNotEmpty);
      expect(s2.id, isNot(s1.id));
      expect(s1.event, '333');
      expect(s1.createdAt.isUtc, isTrue);
      expect(s1.updatedAt.isUtc, isTrue);
      expect(s1.deletedAt, isNull);

      final active = await solveRepo.getActiveSolves();
      expect(active.map((s) => s.id).toList(), [s2.id, s1.id]);
    });

    test('updates penalty and updatedAt timestamp', () async {
      final saved = await solveRepo.saveSolve(
        rawMs: 11000,
        penalty: SolvePenalty.none,
        scramble: 'R U2 F2',
        createdAt: DateTime.utc(2026, 12, 27, 12, 0),
      );

      final updated = await solveRepo.updatePenalty(saved.id, SolvePenalty.plus2);
      expect(updated, isNotNull);
      expect(updated!.penalty, SolvePenalty.plus2);
      expect(
        updated.updatedAt.millisecondsSinceEpoch,
        greaterThanOrEqualTo(saved.updatedAt.millisecondsSinceEpoch),
      );

      final fetched = await solveRepo.getSolveById(saved.id);
      expect(fetched?.penalty, SolvePenalty.plus2);
    });

    test('softDeleteSolve hides solve from active queries and restoreSolve brings it back', () async {
      final s1 = await solveRepo.saveSolve(
        rawMs: 10000,
        penalty: SolvePenalty.none,
        scramble: 'R U',
      );
      final s2 = await solveRepo.saveSolve(
        rawMs: 11000,
        penalty: SolvePenalty.dnf,
        scramble: 'L D',
      );

      await solveRepo.softDeleteSolve(s2.id);

      final activeAfterDelete = await solveRepo.getActiveSolves();
      expect(activeAfterDelete.map((s) => s.id).toList(), [s1.id]);

      final deletedRow = await solveRepo.getSolveById(s2.id);
      expect(deletedRow, isNotNull);
      expect(deletedRow!.deletedAt, isNotNull);

      await solveRepo.restoreSolve(s2.id);

      final activeAfterRestore = await solveRepo.getActiveSolves();
      expect(activeAfterRestore.length, 2);
      expect(activeAfterRestore.any((s) => s.id == s2.id && s.deletedAt == null), isTrue);
    });

    test('survives reopening database on disk', () async {
      final dbFile = File(p.join(tempDir.path, 'persist_test.sqlite'));
      final diskDb1 = AppDatabase.forTesting(NativeDatabase(dbFile));
      final repo1 = SolveRepository(diskDb1);

      final saved = await repo1.saveSolve(
        rawMs: 14320,
        penalty: SolvePenalty.none,
        scramble: "R U2 F' L D",
      );
      await diskDb1.close();

      final diskDb2 = AppDatabase.forTesting(NativeDatabase(dbFile));
      final repo2 = SolveRepository(diskDb2);
      final loaded = await repo2.getActiveSolves();
      await diskDb2.close();

      expect(loaded.length, 1);
      expect(loaded.single.id, saved.id);
      expect(loaded.single.rawMs, 14320);
      expect(loaded.single.scramble, "R U2 F' L D");
    });
  });

  group('ProfileRepository', () {
    test('creates default Cuber profile and updates displayName', () async {
      final initial = await profileRepo.getProfile();
      expect(initial.id, isNotEmpty);
      expect(initial.displayName, 'Cuber');
      expect(initial.avatarPath, isNull);

      final updated = await profileRepo.updateDisplayName('  Alex  ');
      expect(updated.displayName, 'Alex');

      final reloaded = await profileRepo.getProfile();
      expect(reloaded.displayName, 'Alex');

      // Blank input falls back to default Cuber
      final fallback = await profileRepo.updateDisplayName('   ');
      expect(fallback.displayName, 'Cuber');
    });

    test('copies valid avatar to support directory and rejects files over 2 MB', () async {
      final smallSource = File(p.join(tempDir.path, 'source_avatar.png'));
      await smallSource.writeAsBytes(List<int>.filled(1024, 42));

      final error = await profileRepo.updateAvatar(smallSource.path);
      expect(error, isNull);

      final profile = await profileRepo.getProfile();
      expect(profile.avatarPath, isNotNull);
      expect(File(profile.avatarPath!).existsSync(), isTrue);
      expect(profile.avatarPath, isNot(smallSource.path));

      final largeSource = File(p.join(tempDir.path, 'huge_avatar.png'));
      await largeSource.writeAsBytes(List<int>.filled(2 * 1024 * 1024 + 1, 7));

      final largeError = await profileRepo.updateAvatar(largeSource.path);
      expect(largeError, isNotNull);

      // Clear avatar
      await profileRepo.updateAvatar(null);
      final cleared = await profileRepo.getProfile();
      expect(cleared.avatarPath, isNull);
    });
  });

  group('SettingsRepository', () {
    test('defaults inspectionEnabled to true and persists updates', () async {
      final initial = await settingsRepo.getSettings();
      expect(initial.inspectionEnabled, isTrue);

      await settingsRepo.setInspectionEnabled(false);
      final updated = await settingsRepo.getSettings();
      expect(updated.inspectionEnabled, isFalse);
    });
  });
}
