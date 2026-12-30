import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/data/database/tables/alg_case_progress_table.dart';
import 'package:cornercut/data/database/tables/custom_algs_table.dart';
import 'package:cornercut/data/database/tables/profiles_table.dart';
import 'package:cornercut/data/database/tables/settings_table.dart';
import 'package:cornercut/data/database/tables/solves_table.dart';
import 'package:cornercut/data/models/alg_progress.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Local SQLite database powered by Drift.
@DriftDatabase(
  tables: [Solves, Profiles, Settings, AlgCaseProgress, CustomAlgs],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? _openConnection());

  /// Creates a database instance backed by a custom [QueryExecutor] (e.g. in-memory for tests).
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (migrator, from, to) async {
          if (from < 2) {
            await _addColumnIfMissing(migrator, solves, solves.comment);
          }
          if (from < 3) {
            await _addColumnIfMissing(migrator, profiles, profiles.username);
            await _addColumnIfMissing(migrator, profiles, profiles.bannerPath);
          }
          if (from < 4) {
            await _addColumnIfMissing(
              migrator,
              settings,
              settings.lastStreakCelebratedDate,
            );
            await _addColumnIfMissing(
              migrator,
              settings,
              settings.lastStreakCelebratedCount,
            );
          }
          if (from < 5) {
            await _addColumnIfMissing(
              migrator,
              settings,
              settings.activeEvent,
            );
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_solves_event_active_created '
              'ON solves (event, deleted_at, created_at DESC)',
            );
          }
          if (from < 6) {
            await _addColumnIfMissing(
              migrator,
              settings,
              settings.focusEvent,
            );
          }
          if (from < 7) {
            await migrator.createTable(algCaseProgress);
            await migrator.createTable(customAlgs);
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_custom_algs_case_id '
              'ON custom_algs (case_id)',
            );
          }
        },
        beforeOpen: (details) async {
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_solves_event_active_created '
            'ON solves (event, deleted_at, created_at DESC)',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_custom_algs_case_id '
            'ON custom_algs (case_id)',
          );
        },
      );

  /// Idempotently adds [column] to [table] only if missing from `table_info`,
  /// preventing `duplicate column name` crashes if an earlier upgrade was
  /// interrupted before `PRAGMA user_version` advanced.
  Future<void> _addColumnIfMissing(
    Migrator migrator,
    TableInfo<Table, Object?> table,
    GeneratedColumn<Object> column,
  ) async {
    final rows =
        await customSelect('PRAGMA table_info("${table.actualTableName}")')
            .get();
    final existingColumns = {
      for (final row in rows) row.read<String>('name'),
    };
    if (!existingColumns.contains(column.$name)) {
      await migrator.addColumn(table, column);
    }
  }

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'cornercut_db');
  }
}
