/// Domain model for local app settings (see `docs/archive/SPEC.md` §7).
class AppSettings {
  final bool inspectionEnabled;
  final String? lastStreakCelebratedDate;
  final int lastStreakCelebratedCount;
  final String activeEvent;
  final String focusEvent;

  const AppSettings({
    this.inspectionEnabled = true,
    this.lastStreakCelebratedDate,
    this.lastStreakCelebratedCount = 0,
    this.activeEvent = '333',
    this.focusEvent = '333',
  });

  AppSettings copyWith({
    bool? inspectionEnabled,
    String? lastStreakCelebratedDate,
    int? lastStreakCelebratedCount,
    String? activeEvent,
    String? focusEvent,
  }) {
    return AppSettings(
      inspectionEnabled: inspectionEnabled ?? this.inspectionEnabled,
      lastStreakCelebratedDate:
          lastStreakCelebratedDate ?? this.lastStreakCelebratedDate,
      lastStreakCelebratedCount:
          lastStreakCelebratedCount ?? this.lastStreakCelebratedCount,
      activeEvent: activeEvent ?? this.activeEvent,
      focusEvent: focusEvent ?? this.focusEvent,
    );
  }
}
