import 'package:chronospin/core/utils/time_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('effectiveCentiseconds', () {
    test('truncates raw milliseconds without rounding up', () {
      expect(effectiveCentiseconds(9079, SolvePenalty.none), 907);
      expect(effectiveCentiseconds(12349, SolvePenalty.none), 1234);
    });

    test('applies +2 after truncation (SPEC §10: 12345 ms +2 -> 1434 cs)', () {
      expect(effectiveCentiseconds(12345, SolvePenalty.plus2), 1434);
      expect(effectiveCentiseconds(12349, SolvePenalty.plus2), 1434);
    });

    test('returns null for DNF', () {
      expect(effectiveCentiseconds(12345, SolvePenalty.dnf), isNull);
    });
  });

  group('formatCentiseconds & formatSingle', () {
    test('formats sub-minute and minute times per SPEC §6', () {
      expect(formatCentiseconds(907), '9.07');
      expect(formatCentiseconds(6245), '1:02.45');
      expect(formatCentiseconds(0), '0.00');
    });

    test('formats single 12345 ms with +2 as 14.34+ (SPEC §10 + UI-FLOW §1)', () {
      expect(formatSingle(12345, SolvePenalty.plus2), '14.34+');
      expect(formatSingle(12349, SolvePenalty.plus2), '14.34+');
      expect(formatSingle(12345, SolvePenalty.none), '12.34');
      expect(formatSingle(12345, SolvePenalty.dnf), 'DNF');
    });

    test('rounds half-up to whole seconds at/over 10 minutes', () {
      // Just under 10 minutes keeps centiseconds
      expect(formatCentiseconds(59999), '9:59.99');
      expect(formatSingle(599999, SolvePenalty.none), '9:59.99');

      // 10:00.00 and above rounds half-up to whole seconds
      expect(formatCentiseconds(60000), '10:00');
      expect(formatCentiseconds(60049), '10:00');
      expect(formatCentiseconds(60050), '10:01');
      expect(formatCentiseconds(60549), '10:05');
      expect(formatCentiseconds(60550), '10:06');
      expect(formatCentiseconds(65950), '11:00');

      // +2 pushing a sub-10m solve over 10 minutes
      expect(formatSingle(598999, SolvePenalty.plus2), '10:01+');
      expect(formatSingle(598499, SolvePenalty.plus2), '10:00+');
    });
  });

  group('formatRelativeTime', () {
    final now = DateTime.utc(2026, 12, 27, 12, 0, 0);

    test('formats just now, minutes, hours, and days', () {
      expect(
        formatRelativeTime(now.subtract(const Duration(seconds: 30)), now),
        'Just now',
      );
      expect(
        formatRelativeTime(now.subtract(const Duration(minutes: 2)), now),
        '2 min ago',
      );
      expect(
        formatRelativeTime(now.subtract(const Duration(hours: 3)), now),
        '3 hr ago',
      );
      expect(
        formatRelativeTime(now.subtract(const Duration(days: 1)), now),
        '1 day ago',
      );
      expect(
        formatRelativeTime(now.subtract(const Duration(days: 4)), now),
        '4 days ago',
      );
    });
  });

  group('formatSignedCentiseconds', () {
    test('formats negative, positive, and zero deltas', () {
      expect(formatSignedCentiseconds(-42), '-0.42');
      expect(formatSignedCentiseconds(18), '+0.18');
      expect(formatSignedCentiseconds(0), '0.00');
      expect(formatSignedCentiseconds(-6245), '-1:02.45');
    });
  });
}
