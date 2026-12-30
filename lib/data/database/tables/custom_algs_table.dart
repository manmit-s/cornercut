import 'package:cornercut/data/database/tables/solves_table.dart';
import 'package:drift/drift.dart';

/// Drift table storing user-created algorithm variants per case.
@DataClassName('CustomAlgRow')
class CustomAlgs extends Table {
  TextColumn get id => text()();
  TextColumn get caseId => text()();
  TextColumn get algorithm => text()();
  IntColumn get createdAt => integer().map(const UtcMillisConverter())();
  IntColumn get updatedAt => integer().map(const UtcMillisConverter())();
  IntColumn get deletedAt =>
      integer().map(const UtcMillisConverter()).nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
