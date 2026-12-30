import 'dart:convert';

/// Current compiled Android version code (keep synced with `pubspec.yaml` `+N`).
const int kAppVersionCode = 1;

/// Current compiled display version name (keep synced with `pubspec.yaml`).
const String kAppVersionName = '1.0.0';

/// Static manifest URL hosted in the repository (HTTPS only).
const String kDefaultMetaUrl =
    'https://raw.githubusercontent.com/manmit-s/cornercut/main/docs/meta.json';

/// Visual severity for an in-app announcement card.
enum AnnouncementSeverity {
  info,
  warning,
  critical,
}

/// One remote announcement entry inside `meta.json`.
class AppAnnouncement {
  final String id;
  final String title;
  final String body;
  final AnnouncementSeverity severity;
  final String? ctaLabel;
  final String? ctaUrl;
  final int minVersionCode;
  final int maxVersionCode;
  final DateTime? expiresAtUtc;
  final bool dismissible;

  const AppAnnouncement({
    required this.id,
    required this.title,
    required this.body,
    this.severity = AnnouncementSeverity.info,
    this.ctaLabel,
    this.ctaUrl,
    this.minVersionCode = 1,
    this.maxVersionCode = 999999,
    this.expiresAtUtc,
    this.dismissible = true,
  });

  /// True if visible for [currentVersionCode] at [nowUtc].
  bool isActive({
    required int currentVersionCode,
    required DateTime nowUtc,
  }) {
    if (currentVersionCode < minVersionCode ||
        currentVersionCode > maxVersionCode) {
      return false;
    }
    final expiry = expiresAtUtc;
    if (expiry != null && !nowUtc.isBefore(expiry)) {
      return false;
    }
    return true;
  }
}

/// Parsed static `meta.json` payload controlling update hints & announcements.
class AppMeta {
  final int schemaVersion;
  final int latestVersionCode;
  final String latestVersionName;
  final int minSupportedVersionCode;
  final String? updateUrl;
  final String? updateNotes;
  final List<AppAnnouncement> announcements;

  const AppMeta({
    this.schemaVersion = 1,
    required this.latestVersionCode,
    required this.latestVersionName,
    this.minSupportedVersionCode = 1,
    this.updateUrl,
    this.updateNotes,
    this.announcements = const [],
  });

  bool hasUpdateFor(int currentVersionCode) =>
      latestVersionCode > currentVersionCode;

  bool isBelowMinimum(int currentVersionCode) =>
      currentVersionCode < minSupportedVersionCode;

  String get updateDismissKey => 'update_$latestVersionCode';

  List<AppAnnouncement> activeAnnouncements({
    required int currentVersionCode,
    required DateTime nowUtc,
  }) {
    return announcements
        .where(
          (a) => a.isActive(
            currentVersionCode: currentVersionCode,
            nowUtc: nowUtc,
          ),
        )
        .toList();
  }

  /// Safely parses raw JSON text, returning `null` if malformed or unsupported.
  ///
  /// Non-HTTPS URLs are stripped rather than failing the whole manifest so a
  /// typo in one CTA never breaks announcements.
  static AppMeta? tryParse(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      final latestCode = (decoded['latestVersionCode'] as num?)?.toInt();
      final latestName = (decoded['latestVersionName'] as String?)?.trim();
      if (latestCode == null ||
          latestCode < 1 ||
          latestName == null ||
          latestName.isEmpty) {
        return null;
      }

      final schemaVersion = (decoded['schemaVersion'] as num?)?.toInt() ?? 1;
      final minSupported =
          (decoded['minSupportedVersionCode'] as num?)?.toInt() ?? 1;
      final updateUrl = _sanitizeHttpsUrl(decoded['updateUrl'] as String?);
      final updateNotes = _cleanNullable(decoded['updateNotes'] as String?);

      final rawList = decoded['announcements'];
      final announcements = <AppAnnouncement>[];
      if (rawList is List) {
        for (final entry in rawList) {
          if (entry is! Map<String, dynamic>) {
            continue;
          }
          final id = _cleanNullable(entry['id'] as String?);
          final title = _cleanNullable(entry['title'] as String?);
          final body = _cleanNullable(entry['body'] as String?);
          if (id == null || title == null || body == null) {
            continue;
          }
          final severity = switch (
              (entry['severity'] as String?)?.trim().toLowerCase()) {
            'warning' => AnnouncementSeverity.warning,
            'critical' => AnnouncementSeverity.critical,
            _ => AnnouncementSeverity.info,
          };
          final expiresRaw = _cleanNullable(entry['expiresAt'] as String?);
          final expiresAtUtc = expiresRaw == null
              ? null
              : DateTime.tryParse(expiresRaw)?.toUtc();
          announcements.add(
            AppAnnouncement(
              id: id,
              title: title,
              body: body,
              severity: severity,
              ctaLabel: _cleanNullable(entry['ctaLabel'] as String?),
              ctaUrl: _sanitizeHttpsUrl(entry['ctaUrl'] as String?),
              minVersionCode:
                  (entry['minVersionCode'] as num?)?.toInt() ?? 1,
              maxVersionCode:
                  (entry['maxVersionCode'] as num?)?.toInt() ?? 999999,
              expiresAtUtc: expiresAtUtc,
              dismissible: entry['dismissible'] as bool? ?? true,
            ),
          );
        }
      }

      return AppMeta(
        schemaVersion: schemaVersion,
        latestVersionCode: latestCode,
        latestVersionName: latestName,
        minSupportedVersionCode: minSupported,
        updateUrl: updateUrl,
        updateNotes: updateNotes,
        announcements: List<AppAnnouncement>.unmodifiable(announcements),
      );
    } catch (_) {
      return null;
    }
  }

  static String? _cleanNullable(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  static String? _sanitizeHttpsUrl(String? raw) {
    final cleaned = _cleanNullable(raw);
    if (cleaned == null) {
      return null;
    }
    final uri = Uri.tryParse(cleaned);
    if (uri == null || uri.scheme.toLowerCase() != 'https' || !uri.hasAuthority) {
      return null;
    }
    return uri.toString();
  }
}

/// Decodes a persisted JSON array of dismissed announcement IDs.
Set<String> decodeDismissedIds(String rawJson) {
  try {
    final decoded = jsonDecode(rawJson);
    if (decoded is! List) {
      return <String>{};
    }
    return decoded.whereType<String>().where((id) => id.isNotEmpty).toSet();
  } catch (_) {
    return <String>{};
  }
}

/// Encodes dismissed announcement IDs deterministically for Drift storage.
String encodeDismissedIds(Set<String> ids) {
  final sorted = ids.toList()..sort();
  return jsonEncode(sorted);
}
