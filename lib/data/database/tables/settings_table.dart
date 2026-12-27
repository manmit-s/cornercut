import 'package:drift/drift.dart';

/// Drift table definition for local timer settings (`SPEC.md` §7).
@DataClassName('SettingsRow')
class Settings extends Table {
  IntColumn get id => integer()();
  BoolColumn get inspectionEnabled =>
      boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}
