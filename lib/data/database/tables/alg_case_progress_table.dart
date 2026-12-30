import 'package:cornercut/data/database/tables/solves_table.dart';
import 'package:cornercut/data/models/alg_progress.dart';
import 'package:drift/drift.dart';

/// Drift table storing per-case learning status, notes, and selected algorithm.
@DataClassName('AlgCaseProgressRow')
class AlgCaseProgress extends Table {
  TextColumn get caseId => text()();
  TextColumn get status => textEnum<AlgProgressStatus>()();
  TextColumn get note => text().nullable()();
  TextColumn get selectedAlgId => text().nullable()();
  IntColumn get updatedAt => integer().map(const UtcMillisConverter())();

  @override
  Set<Column> get primaryKey => {caseId};
}
