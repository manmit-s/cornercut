import 'package:cornercut/features/updates/domain/app_meta.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 30, 12, 0);

  group('AppMeta.tryParse', () {
    test('parses valid manifest with update and announcements', () {
      const json = '''
      {
        "schemaVersion": 1,
        "latestVersionCode": 3,
        "latestVersionName": "1.2.0",
        "minSupportedVersionCode": 2,
        "updateUrl": "https://github.com/manmit-s/cornercut/releases/latest",
        "updateNotes": "Bug fixes and polish.",
        "unknownFutureField": true,
        "announcements": [
          {
            "id": "a1",
            "title": "New update",
            "body": "Details here.",
            "severity": "warning",
            "ctaLabel": "View",
            "ctaUrl": "https://github.com/manmit-s/cornercut",
            "minVersionCode": 1,
            "maxVersionCode": 5,
            "expiresAt": "2027-01-15T00:00:00Z",
            "dismissible": true
          }
        ]
      }
      ''';

      final meta = AppMeta.tryParse(json);
      expect(meta, isNotNull);
      expect(meta!.latestVersionCode, 3);
      expect(meta.latestVersionName, '1.2.0');
      expect(meta.minSupportedVersionCode, 2);
      expect(meta.hasUpdateFor(1), isTrue);
      expect(meta.hasUpdateFor(3), isFalse);
      expect(meta.isBelowMinimum(1), isTrue);
      expect(meta.isBelowMinimum(2), isFalse);
      expect(meta.announcements.single.id, 'a1');
      expect(meta.announcements.single.severity, AnnouncementSeverity.warning);
      expect(meta.announcements.single.ctaUrl, 'https://github.com/manmit-s/cornercut');
    });

    test('rejects malformed JSON and non-HTTPS URLs', () {
      expect(AppMeta.tryParse('not json'), isNull);
      expect(AppMeta.tryParse('[]'), isNull);

      const httpJson = '''
      {
        "schemaVersion": 1,
        "latestVersionCode": 2,
        "latestVersionName": "1.1.0",
        "updateUrl": "http://insecure.example.com/app.apk",
        "announcements": [
          {
            "id": "a2",
            "title": "Insecure link",
            "body": "Should strip http CTA.",
            "ctaLabel": "Open",
            "ctaUrl": "http://insecure.example.com"
          }
        ]
      }
      ''';

      final meta = AppMeta.tryParse(httpJson);
      expect(meta, isNotNull);
      expect(meta!.updateUrl, isNull);
      expect(meta.announcements.single.ctaUrl, isNull);
    });

    test('filters expired and out-of-version-range announcements', () {
      const json = '''
      {
        "schemaVersion": 1,
        "latestVersionCode": 1,
        "latestVersionName": "1.0.0",
        "announcements": [
          {
            "id": "expired",
            "title": "Old",
            "body": "Expired.",
            "expiresAt": "2026-12-01T00:00:00Z"
          },
          {
            "id": "future_app",
            "title": "Too new",
            "body": "Needs v5.",
            "minVersionCode": 5
          },
          {
            "id": "active",
            "title": "Active",
            "body": "Visible now.",
            "minVersionCode": 1,
            "maxVersionCode": 2,
            "expiresAt": "2027-01-31T00:00:00Z"
          }
        ]
      }
      ''';

      final meta = AppMeta.tryParse(json)!;
      final active = meta.activeAnnouncements(
        currentVersionCode: 1,
        nowUtc: now,
      );
      expect(active.map((a) => a.id).toList(), ['active']);
    });
  });

  group('dismissed ID helpers', () {
    test('round-trips dismissed announcement IDs cleanly', () {
      expect(decodeDismissedIds('bad json'), isEmpty);
      expect(decodeDismissedIds('[]'), isEmpty);
      final encoded = encodeDismissedIds({'a1', 'update_2'});
      expect(decodeDismissedIds(encoded), {'a1', 'update_2'});
    });
  });
}
