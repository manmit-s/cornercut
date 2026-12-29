/// Domain model for local app settings (`SPEC.md` §7).
class AppSettings {
  final bool inspectionEnabled;
  final String? lastStreakCelebratedDate;
  final int lastStreakCelebratedCount;

  const AppSettings({
    this.inspectionEnabled = true,
    this.lastStreakCelebratedDate,
    this.lastStreakCelebratedCount = 0,
  });

  AppSettings copyWith({
    bool? inspectionEnabled,
    String? lastStreakCelebratedDate,
    int? lastStreakCelebratedCount,
  }) {
    return AppSettings(
      inspectionEnabled: inspectionEnabled ?? this.inspectionEnabled,
      lastStreakCelebratedDate:
          lastStreakCelebratedDate ?? this.lastStreakCelebratedDate,
      lastStreakCelebratedCount:
          lastStreakCelebratedCount ?? this.lastStreakCelebratedCount,
    );
  }
}
