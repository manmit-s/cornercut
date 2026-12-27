import 'package:chronospin/data/database/app_database.dart';
import 'package:chronospin/data/models/app_settings.dart';
import 'package:drift/drift.dart';

/// Repository for local timer settings (`SPEC.md` §7).
class SettingsRepository {
  static const int _settingsRowId = 1;

  final AppDatabase _db;

  SettingsRepository(this._db);

  /// Watches settings, ensuring the default row (`inspectionEnabled: true`) exists.
  Stream<AppSettings> watchSettings() async* {
    await _ensureSettingsRow();
    yield* (_db.select(_db.settings)
          ..where((t) => t.id.equals(_settingsRowId)))
        .watchSingle()
        .map(_fromRow);
  }

  /// Fetches current settings, creating the default row if missing.
  Future<AppSettings> getSettings() async {
    final row = await _ensureSettingsRow();
    return _fromRow(row);
  }

  /// Persists whether WCA inspection is enabled.
  Future<void> setInspectionEnabled(bool enabled) async {
    await _ensureSettingsRow();
    await (_db.update(_db.settings)
          ..where((t) => t.id.equals(_settingsRowId)))
        .write(SettingsCompanion(inspectionEnabled: Value(enabled)));
  }

  Future<SettingsRow> _ensureSettingsRow() async {
    final existing = await (_db.select(_db.settings)
          ..where((t) => t.id.equals(_settingsRowId)))
        .getSingleOrNull();
    if (existing != null) {
      return existing;
    }

    await _db.into(_db.settings).insertOnConflictUpdate(
          const SettingsCompanion(
            id: Value(_settingsRowId),
            inspectionEnabled: Value(true),
          ),
        );
    return (_db.select(_db.settings)
          ..where((t) => t.id.equals(_settingsRowId)))
        .getSingle();
  }

  static AppSettings _fromRow(SettingsRow row) {
    return AppSettings(inspectionEnabled: row.inspectionEnabled);
  }
}
