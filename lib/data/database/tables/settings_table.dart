import 'package:drift/drift.dart';

/// Drift table definition for local timer settings (see `docs/archive/SPEC.md` §7).
@DataClassName('SettingsRow')
class Settings extends Table {
  IntColumn get id => integer()();
  BoolColumn get inspectionEnabled =>
      boolean().withDefault(const Constant(true))();
  TextColumn get lastStreakCelebratedDate => text().nullable()();
  IntColumn get lastStreakCelebratedCount =>
      integer().withDefault(const Constant(0))();
  TextColumn get activeEvent => text().withDefault(const Constant('333'))();
  TextColumn get focusEvent => text().withDefault(const Constant('333'))();
  BoolColumn get onboardingCompleted =>
      boolean().withDefault(const Constant(false))();
  TextColumn get dismissedAnnouncementIds =>
      text().withDefault(const Constant('[]'))();
  TextColumn get cachedMetaJson => text().nullable()();
  IntColumn get lastMetaFetchMs => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}
