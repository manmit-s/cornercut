import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/models/app_settings.dart';
import 'package:drift/drift.dart';

/// Repository for local timer settings (see `docs/archive/SPEC.md` §7).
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

  /// Persists the currently active WCA event ID (e.g. `'333'`, `'444'`, `'minx'`).
  Future<void> setActiveEvent(String eventId) async {
    await _ensureSettingsRow();
    await (_db.update(_db.settings)
          ..where((t) => t.id.equals(_settingsRowId)))
        .write(SettingsCompanion(activeEvent: Value(eventId)));
  }

  /// Persists which puzzle's PB is highlighted on the Home screen.
  Future<void> setFocusEvent(String eventId) async {
    await _ensureSettingsRow();
    await (_db.update(_db.settings)
          ..where((t) => t.id.equals(_settingsRowId)))
        .write(SettingsCompanion(focusEvent: Value(eventId)));
  }

  /// Marks the optional first-time setup flow as completed or skipped.
  Future<void> setOnboardingCompleted(bool completed) async {
    await _ensureSettingsRow();
    await (_db.update(_db.settings)
          ..where((t) => t.id.equals(_settingsRowId)))
        .write(SettingsCompanion(onboardingCompleted: Value(completed)));
  }

  /// Persists the encoded JSON array of dismissed announcement/update IDs.
  Future<void> setDismissedAnnouncementIds(String encodedJson) async {
    await _ensureSettingsRow();
    await (_db.update(_db.settings)
          ..where((t) => t.id.equals(_settingsRowId)))
        .write(SettingsCompanion(dismissedAnnouncementIds: Value(encodedJson)));
  }

  /// Stores the latest validated `meta.json` text and UTC fetch timestamp.
  Future<void> saveCachedMeta({
    required String? rawJson,
    required int fetchedAtMs,
  }) async {
    await _ensureSettingsRow();
    await (_db.update(_db.settings)
          ..where((t) => t.id.equals(_settingsRowId)))
        .write(
      SettingsCompanion(
        cachedMetaJson:
            rawJson == null ? const Value.absent() : Value(rawJson),
        lastMetaFetchMs: Value(fetchedAtMs),
      ),
    );
  }

  /// Records that the daily streak ignition splash was shown for [localDate]
  /// (`YYYY-MM-DD`) at [streakCount].
  Future<void> markStreakCelebrated(String localDate, int streakCount) async {
    await _ensureSettingsRow();
    await (_db.update(_db.settings)
          ..where((t) => t.id.equals(_settingsRowId)))
        .write(
      SettingsCompanion(
        lastStreakCelebratedDate: Value(localDate),
        lastStreakCelebratedCount: Value(streakCount),
      ),
    );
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
    return AppSettings(
      inspectionEnabled: row.inspectionEnabled,
      lastStreakCelebratedDate: row.lastStreakCelebratedDate,
      lastStreakCelebratedCount: row.lastStreakCelebratedCount,
      activeEvent: row.activeEvent,
      focusEvent: row.focusEvent,
      onboardingCompleted: row.onboardingCompleted,
      dismissedAnnouncementIds: row.dismissedAnnouncementIds,
      cachedMetaJson: row.cachedMetaJson,
      lastMetaFetchMs: row.lastMetaFetchMs,
    );
  }
}
