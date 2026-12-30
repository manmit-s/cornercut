/// Domain model for local app settings (see `docs/archive/SPEC.md` §7).
class AppSettings {
  final bool inspectionEnabled;
  final String? lastStreakCelebratedDate;
  final int lastStreakCelebratedCount;
  final String activeEvent;
  final String focusEvent;
  final bool onboardingCompleted;
  final String dismissedAnnouncementIds;
  final String? cachedMetaJson;
  final int lastMetaFetchMs;

  const AppSettings({
    this.inspectionEnabled = true,
    this.lastStreakCelebratedDate,
    this.lastStreakCelebratedCount = 0,
    this.activeEvent = '333',
    this.focusEvent = '333',
    this.onboardingCompleted = false,
    this.dismissedAnnouncementIds = '[]',
    this.cachedMetaJson,
    this.lastMetaFetchMs = 0,
  });

  AppSettings copyWith({
    bool? inspectionEnabled,
    String? lastStreakCelebratedDate,
    int? lastStreakCelebratedCount,
    String? activeEvent,
    String? focusEvent,
    bool? onboardingCompleted,
    String? dismissedAnnouncementIds,
    String? cachedMetaJson,
    bool clearCachedMetaJson = false,
    int? lastMetaFetchMs,
  }) {
    return AppSettings(
      inspectionEnabled: inspectionEnabled ?? this.inspectionEnabled,
      lastStreakCelebratedDate:
          lastStreakCelebratedDate ?? this.lastStreakCelebratedDate,
      lastStreakCelebratedCount:
          lastStreakCelebratedCount ?? this.lastStreakCelebratedCount,
      activeEvent: activeEvent ?? this.activeEvent,
      focusEvent: focusEvent ?? this.focusEvent,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      dismissedAnnouncementIds:
          dismissedAnnouncementIds ?? this.dismissedAnnouncementIds,
      cachedMetaJson: clearCachedMetaJson
          ? null
          : (cachedMetaJson ?? this.cachedMetaJson),
      lastMetaFetchMs: lastMetaFetchMs ?? this.lastMetaFetchMs,
    );
  }
}
