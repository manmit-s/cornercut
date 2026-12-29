import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/data/database/app_database.dart';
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

      // Schema version must now be bumped to 6.
      final versionRows = await db.customSelect('PRAGMA user_version;').get();
      expect(versionRows.single.read<int>('user_version'), 6);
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
      expect(versionRows.single.read<int>('user_version'), 6);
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
      expect(versionRows.single.read<int>('user_version'), 6);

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
}
