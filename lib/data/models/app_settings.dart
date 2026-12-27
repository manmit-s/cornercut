/// Domain model for local app settings (`SPEC.md` §7).
class AppSettings {
  final bool inspectionEnabled;

  const AppSettings({
    this.inspectionEnabled = true,
  });

  AppSettings copyWith({bool? inspectionEnabled}) {
    return AppSettings(
      inspectionEnabled: inspectionEnabled ?? this.inspectionEnabled,
    );
  }
}
