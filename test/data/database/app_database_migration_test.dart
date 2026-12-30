import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/models/alg_progress.dart';
import 'package:cornercut/data/repositories/alg_repository.dart';
import 'package:cornercut/data/repositories/profile_repository.dart';
import 'package:cornercut/data/repositories/settings_repository.dart';
import 'package:cornercut/data/repositories/solve_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppDatabase v3 -> v4 migration', () {
    test('upgrades cleanly when user_version is 3 and settings columns already exist', () async {
      final db = AppDatabase.forTesting(
        NativeDatabase.memory(
          setup: (rawDb) {
            rawDb.execute('''
              CREATE TABLE "solves" (
                "id" TEXT NOT NULL,
                "event" TEXT NOT NULL DEFAULT '333',
                "raw_ms" INTEGER NOT NULL,
                "penalty" TEXT NOT NULL,
                "scramble" TEXT NOT NULL,
                "created_at" INTEGER NOT NULL,
                "updated_at" INTEGER NOT NULL,
                "deleted_at" INTEGER NULL,
                "comment" TEXT NULL,
                PRIMARY KEY ("id")
              );
            ''');
            rawDb.execute('''
              CREATE TABLE "profiles" (
                "id" TEXT NOT NULL,
                "display_name" TEXT NOT NULL DEFAULT 'Cuber',
                "avatar_path" TEXT NULL,
                "username" TEXT NOT NULL DEFAULT 'cuber',
                "banner_path" TEXT NULL,
                PRIMARY KEY ("id")
              );
            ''');
            rawDb.execute('''
              CREATE TABLE "settings" (
                "id" INTEGER NOT NULL,
                "inspection_enabled" INTEGER NOT NULL DEFAULT 1 CHECK ("inspection_enabled" IN (0, 1)),
                "last_streak_celebrated_date" TEXT NULL,
                "last_streak_celebrated_count" INTEGER NOT NULL DEFAULT 0,
                PRIMARY KEY ("id")
              );
            ''');
            rawDb.execute(
              "INSERT INTO solves (id, event, raw_ms, penalty, scramble, created_at, updated_at) "
              "VALUES ('s1', '333', 13023, 'none', 'R U', 1798542373599, 1798542373599);",
            );
            rawDb.execute(
              "INSERT INTO settings (id, inspection_enabled, last_streak_celebrated_date, last_streak_celebrated_count) "
              "VALUES (1, 1, '2026-12-29', 2);",
            );
            rawDb.execute('PRAGMA user_version = 3;');
          },
        ),
      );
      addTearDown(db.close);

      final solveRepo = SolveRepository(db);
      final settingsRepo = SettingsRepository(db);

      final solves = await solveRepo.getActiveSolves();
      expect(solves.length, 1);
      expect(solves.single.rawMs, 13023);

      final settings = await settingsRepo.getSettings();
      expect(settings.lastStreakCelebratedDate, '2026-12-29');
      expect(settings.lastStreakCelebratedCount, 2);

      // New saves must succeed after migration.
      await solveRepo.saveSolve(
        rawMs: 11500,
        penalty: SolvePenalty.none,
        scramble: "R U R'",
      );
      expect((await solveRepo.getActiveSolves()).length, 2);

      // Schema version must now be bumped to 7.
      final versionRows = await db.customSelect('PRAGMA user_version;').get();
      expect(versionRows.single.read<int>('user_version'), 7);
      expect(settings.activeEvent, '333');
      expect(settings.focusEvent, '333');
    });

    test('upgrades cleanly when user_version is 3 and settings columns are missing', () async {
      final db = AppDatabase.forTesting(
        NativeDatabase.memory(
          setup: (rawDb) {
            rawDb.execute('''
              CREATE TABLE "solves" (
                "id" TEXT NOT NULL,
                "event" TEXT NOT NULL DEFAULT '333',
                "raw_ms" INTEGER NOT NULL,
                "penalty" TEXT NOT NULL,
                "scramble" TEXT NOT NULL,
                "created_at" INTEGER NOT NULL,
                "updated_at" INTEGER NOT NULL,
                "deleted_at" INTEGER NULL,
                "comment" TEXT NULL,
                PRIMARY KEY ("id")
              );
            ''');
            rawDb.execute('''
              CREATE TABLE "profiles" (
                "id" TEXT NOT NULL,
                "display_name" TEXT NOT NULL DEFAULT 'Cuber',
                "avatar_path" TEXT NULL,
                "username" TEXT NOT NULL DEFAULT 'cuber',
                "banner_path" TEXT NULL,
                PRIMARY KEY ("id")
              );
            ''');
            rawDb.execute('''
              CREATE TABLE "settings" (
                "id" INTEGER NOT NULL,
                "inspection_enabled" INTEGER NOT NULL DEFAULT 1 CHECK ("inspection_enabled" IN (0, 1)),
                PRIMARY KEY ("id")
              );
            ''');
            rawDb.execute(
              'INSERT INTO settings (id, inspection_enabled) VALUES (1, 1);',
            );
            rawDb.execute('PRAGMA user_version = 3;');
          },
        ),
      );
      addTearDown(db.close);

      final settingsRepo = SettingsRepository(db);
      final settings = await settingsRepo.getSettings();
      expect(settings.inspectionEnabled, isTrue);
      expect(settings.lastStreakCelebratedDate, isNull);
      expect(settings.lastStreakCelebratedCount, 0);

      await settingsRepo.markStreakCelebrated('2026-12-29', 4);
      final updated = await settingsRepo.getSettings();
      expect(updated.lastStreakCelebratedDate, '2026-12-29');
      expect(updated.lastStreakCelebratedCount, 4);

      final versionRows = await db.customSelect('PRAGMA user_version;').get();
      expect(versionRows.single.read<int>('user_version'), 7);
    });

    test('upgrades cleanly from v4 to v5 adding active_event and solves index', () async {
      final db = AppDatabase.forTesting(
        NativeDatabase.memory(
          setup: (rawDb) {
            rawDb.execute('''
              CREATE TABLE "solves" (
                "id" TEXT NOT NULL,
                "event" TEXT NOT NULL DEFAULT '333',
                "raw_ms" INTEGER NOT NULL,
                "penalty" TEXT NOT NULL,
                "scramble" TEXT NOT NULL,
                "created_at" INTEGER NOT NULL,
                "updated_at" INTEGER NOT NULL,
                "deleted_at" INTEGER NULL,
                "comment" TEXT NULL,
                PRIMARY KEY ("id")
              );
            ''');
            rawDb.execute('''
              CREATE TABLE "profiles" (
                "id" TEXT NOT NULL,
                "display_name" TEXT NOT NULL DEFAULT 'Cuber',
                "avatar_path" TEXT NULL,
                "username" TEXT NOT NULL DEFAULT 'cuber',
                "banner_path" TEXT NULL,
                PRIMARY KEY ("id")
              );
            ''');
            rawDb.execute('''
              CREATE TABLE "settings" (
                "id" INTEGER NOT NULL,
                "inspection_enabled" INTEGER NOT NULL DEFAULT 1 CHECK ("inspection_enabled" IN (0, 1)),
                "last_streak_celebrated_date" TEXT NULL,
                "last_streak_celebrated_count" INTEGER NOT NULL DEFAULT 0,
                PRIMARY KEY ("id")
              );
            ''');
            rawDb.execute(
              'INSERT INTO settings (id, inspection_enabled) VALUES (1, 1);',
            );
            rawDb.execute('PRAGMA user_version = 4;');
          },
        ),
      );
      addTearDown(db.close);

      final settingsRepo = SettingsRepository(db);
      final initial = await settingsRepo.getSettings();
      expect(initial.activeEvent, '333');

      await settingsRepo.setActiveEvent('minx');
      expect((await settingsRepo.getSettings()).activeEvent, 'minx');

      final solveRepo = SolveRepository(db);
      await solveRepo.saveSolve(
        event: '333',
        rawMs: 12000,
        penalty: SolvePenalty.none,
        scramble: 'R U',
      );
      await solveRepo.saveSolve(
        event: 'minx',
        rawMs: 65430,
        penalty: SolvePenalty.none,
        scramble: "R++ D-- U'",
      );

      expect((await solveRepo.getActiveSolves(event: '333')).length, 1);
      expect((await solveRepo.getActiveSolves(event: 'minx')).length, 1);
      expect((await solveRepo.getAllActiveSolves()).length, 2);

      final versionRows = await db.customSelect('PRAGMA user_version;').get();
      expect(versionRows.single.read<int>('user_version'), 7);

      await settingsRepo.setFocusEvent('444');
      expect((await settingsRepo.getSettings()).focusEvent, '444');

      final idxRows = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type='index' "
            "AND name='idx_solves_event_active_created';",
          )
          .get();
      expect(idxRows.length, 1);
    });
  });

  group('AppDatabase v6 -> v7 migration', () {
    test('preserves solves, profile, and settings and creates Learn tables and index', () async {
      final db = AppDatabase.forTesting(
        NativeDatabase.memory(
          setup: (rawDb) {
            rawDb.execute('''
              CREATE TABLE "solves" (
                "id" TEXT NOT NULL,
                "event" TEXT NOT NULL DEFAULT '333',
                "raw_ms" INTEGER NOT NULL,
                "penalty" TEXT NOT NULL,
                "scramble" TEXT NOT NULL,
                "created_at" INTEGER NOT NULL,
                "updated_at" INTEGER NOT NULL,
                "deleted_at" INTEGER NULL,
                "comment" TEXT NULL,
                PRIMARY KEY ("id")
              );
            ''');
            rawDb.execute('''
              CREATE TABLE "profiles" (
                "id" TEXT NOT NULL,
                "display_name" TEXT NOT NULL DEFAULT 'Cuber',
                "avatar_path" TEXT NULL,
                "username" TEXT NOT NULL DEFAULT 'cuber',
                "banner_path" TEXT NULL,
                PRIMARY KEY ("id")
              );
            ''');
            rawDb.execute('''
              CREATE TABLE "settings" (
                "id" INTEGER NOT NULL,
                "inspection_enabled" INTEGER NOT NULL DEFAULT 1 CHECK ("inspection_enabled" IN (0, 1)),
                "last_streak_celebrated_date" TEXT NULL,
                "last_streak_celebrated_count" INTEGER NOT NULL DEFAULT 0,
                "active_event" TEXT NOT NULL DEFAULT '333',
                "focus_event" TEXT NOT NULL DEFAULT '333',
                PRIMARY KEY ("id")
              );
            ''');
            rawDb.execute(
              'CREATE INDEX idx_solves_event_active_created '
              'ON solves (event, deleted_at, created_at DESC);',
            );
            rawDb.execute(
              "INSERT INTO solves (id, event, raw_ms, penalty, scramble, comment, created_at, updated_at) "
              "VALUES ('legacy-solve', '333', 12340, 'plus2', 'R U F', 'old note', 1798542373599, 1798542373599);",
            );
            rawDb.execute(
              "INSERT INTO profiles (id, display_name, username, avatar_path, banner_path) "
              "VALUES ('p1', 'Mira', 'mira', '/tmp/avatar.jpg', '/tmp/banner.jpg');",
            );
            rawDb.execute(
              "INSERT INTO settings (id, inspection_enabled, last_streak_celebrated_date, "
              "last_streak_celebrated_count, active_event, focus_event) "
              "VALUES (1, 0, '2026-12-29', 5, '444', 'minx');",
            );
            rawDb.execute('PRAGMA user_version = 6;');
          },
        ),
      );
      addTearDown(db.close);

      // Opening and querying triggers the v6 -> v7 upgrade.
      final solves = await SolveRepository(db).getActiveSolves();
      expect(solves.length, 1);
      expect(solves.single.id, 'legacy-solve');
      expect(solves.single.rawMs, 12340);
      expect(solves.single.penalty, SolvePenalty.plus2);
      expect(solves.single.scramble, 'R U F');
      expect(solves.single.comment, 'old note');

      final profile = await ProfileRepository(db).getProfile();
      expect(profile.displayName, 'Mira');
      expect(profile.username, 'mira');
      expect(profile.avatarPath, '/tmp/avatar.jpg');
      expect(profile.bannerPath, '/tmp/banner.jpg');

      final settings = await SettingsRepository(db).getSettings();
      expect(settings.inspectionEnabled, isFalse);
      expect(settings.lastStreakCelebratedDate, '2026-12-29');
      expect(settings.lastStreakCelebratedCount, 5);
      expect(settings.activeEvent, '444');
      expect(settings.focusEvent, 'minx');

      final versionRows = await db.customSelect('PRAGMA user_version;').get();
      expect(versionRows.single.read<int>('user_version'), 7);

      final tableRows = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type='table' "
            "AND name IN ('alg_case_progress', 'custom_algs') ORDER BY name;",
          )
          .get();
      expect(
        tableRows.map((row) => row.read<String>('name')).toList(),
        ['alg_case_progress', 'custom_algs'],
      );

      final indexRows = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type='index' "
            "AND name='idx_custom_algs_case_id';",
          )
          .get();
      expect(indexRows.length, 1);

      // New Learn rows and new solves can be written after migration.
      final algRepo = AlgRepository(db);
      await algRepo.setStatus('T', AlgProgressStatus.learning);
      final custom = await algRepo.addCustomAlg(
        caseId: 'T',
        algorithm: "R U R' U'",
      );
      await algRepo.selectAlg('T', custom.id);
      final progress = await algRepo.getProgress('T');
      expect(progress.status, AlgProgressStatus.learning);
      expect(progress.selectedAlgId, custom.id);

      await SolveRepository(db).saveSolve(
        rawMs: 11500,
        penalty: SolvePenalty.none,
        scramble: "R U R'",
      );
      expect((await SolveRepository(db).getActiveSolves()).length, 2);
    });
  });
}
