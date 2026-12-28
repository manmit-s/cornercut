import 'package:chronospin/core/utils/time_formatter.dart';
import 'package:chronospin/data/database/tables/profiles_table.dart';
import 'package:chronospin/data/database/tables/settings_table.dart';
import 'package:chronospin/data/database/tables/solves_table.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Local SQLite database powered by Drift.
@DriftDatabase(tables: [Solves, Profiles, Settings])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? _openConnection());

  /// Creates a database instance backed by a custom [QueryExecutor] (e.g. in-memory for tests).
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (migrator, from, to) async {
          if (from < 2) {
            await migrator.addColumn(solves, solves.comment);
          }
          if (from < 3) {
            await migrator.addColumn(profiles, profiles.username);
            await migrator.addColumn(profiles, profiles.bannerPath);
          }
        },
      );

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'cornercut_db');
  }
}
