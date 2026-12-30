import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:drift/drift.dart';

/// Stores [DateTime] values as UTC milliseconds since epoch for exact sorting and UTC round-trips.
class UtcMillisConverter extends TypeConverter<DateTime, int> {
  const UtcMillisConverter();

  @override
  DateTime fromSql(int fromDb) =>
      DateTime.fromMillisecondsSinceEpoch(fromDb, isUtc: true);

  @override
  int toSql(DateTime value) => value.toUtc().millisecondsSinceEpoch;
}

/// Drift table definition for recorded solves (see `docs/archive/SPEC.md` §7).
@DataClassName('SolveRow')
class Solves extends Table {
  TextColumn get id => text()();
  TextColumn get event => text().withDefault(const Constant('333'))();
  IntColumn get rawMs => integer()();
  TextColumn get penalty => textEnum<SolvePenalty>()();
  TextColumn get scramble => text()();
  TextColumn get comment => text().nullable()();
  IntColumn get createdAt => integer().map(const UtcMillisConverter())();
  IntColumn get updatedAt => integer().map(const UtcMillisConverter())();
  IntColumn get deletedAt =>
      integer().map(const UtcMillisConverter()).nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
