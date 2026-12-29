import 'package:cornercut/core/models/wca_event.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/features/data_transfer/domain/event_mapper.dart';
import 'package:cornercut/features/data_transfer/domain/transfer_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('mapCsTimerScrType', () {
    test('maps official csTimer scramble types to all 16 WCA events', () {
      expect(mapCsTimerScrType('333'), WcaEvent.three33);
      expect(mapCsTimerScrType('333o'), WcaEvent.three33);
      expect(mapCsTimerScrType('222so'), WcaEvent.two22);
      expect(mapCsTimerScrType('444wca'), WcaEvent.four44);
      expect(mapCsTimerScrType('555wca'), WcaEvent.five55);
      expect(mapCsTimerScrType('666wca'), WcaEvent.six66);
      expect(mapCsTimerScrType('777wca'), WcaEvent.seven77);
      expect(mapCsTimerScrType('333oh'), WcaEvent.threeOh);
      expect(mapCsTimerScrType('pyrso'), WcaEvent.pyram);
      expect(mapCsTimerScrType('skbso'), WcaEvent.skewb);
      expect(mapCsTimerScrType('mgmp'), WcaEvent.minx);
      expect(mapCsTimerScrType('sqrs'), WcaEvent.sq1);
      expect(mapCsTimerScrType('clkwca'), WcaEvent.clock);
      expect(mapCsTimerScrType('333ni'), WcaEvent.threeBf);
      expect(mapCsTimerScrType('444bld'), WcaEvent.fourBf);
      expect(mapCsTimerScrType('555bld'), WcaEvent.fiveBf);
      expect(mapCsTimerScrType('333fm'), WcaEvent.threeFm);
    });

    test('returns null for unknown or unsupported scramble types', () {
      expect(mapCsTimerScrType('333mbf'), isNull);
      expect(mapCsTimerScrType('fto'), isNull);
      expect(mapCsTimerScrType('relay'), isNull);
      expect(mapCsTimerScrType(''), isNull);
      expect(mapCsTimerScrType(null), isNull);
    });

    test('round-trips every WcaEvent through csTimerScrTypeFor', () {
      for (final event in WcaEvent.values) {
        final scrType = csTimerScrTypeFor(event);
        expect(mapCsTimerScrType(scrType), event, reason: 'Failed for ${event.id}');
      }
    });
  });

  group('mapCubeDeskCubeType', () {
    test('maps CubeDesk IDs and common aliases to WcaEvent', () {
      for (final event in WcaEvent.values) {
        expect(mapCubeDeskCubeType(event.id), event);
      }
      expect(mapCubeDeskCubeType('pyra'), WcaEvent.pyram);
      expect(mapCubeDeskCubeType('mega'), WcaEvent.minx);
      expect(mapCubeDeskCubeType('333OH'), WcaEvent.threeOh);
      expect(mapCubeDeskCubeType('other'), isNull);
      expect(mapCubeDeskCubeType('fto'), isNull);
      expect(mapCubeDeskCubeType(null), isNull);
    });
  });

  group('mapTwistyEvent', () {
    test('handles puzzle + category overrides including OH, BLD, and FMC', () {
      expect(mapTwistyEvent('333', 'Normal'), WcaEvent.three33);
      expect(mapTwistyEvent('333', 'OH'), WcaEvent.threeOh);
      expect(mapTwistyEvent('333', 'One Handed'), WcaEvent.threeOh);
      expect(mapTwistyEvent('333', 'BLD'), WcaEvent.threeBf);
      expect(mapTwistyEvent('333', 'Blindfolded'), WcaEvent.threeBf);
      expect(mapTwistyEvent('333', 'FMC'), WcaEvent.threeFm);
      expect(mapTwistyEvent('444', 'BLD'), WcaEvent.fourBf);
      expect(mapTwistyEvent('555', 'BLD'), WcaEvent.fiveBf);
      expect(mapTwistyEvent('pyra', 'Normal'), WcaEvent.pyram);
      expect(mapTwistyEvent('mega', 'Normal'), WcaEvent.minx);
      expect(mapTwistyEvent('sq1', 'Normal'), WcaEvent.sq1);
      expect(mapTwistyEvent('clock', 'Normal'), WcaEvent.clock);
      expect(mapTwistyEvent('666', 'Normal'), WcaEvent.six66);
      expect(mapTwistyEvent('777', 'Normal'), WcaEvent.seven77);
      expect(mapTwistyEvent('333', '3x3x3'), WcaEvent.three33);
      expect(mapTwistyEvent('fto', 'Normal'), isNull);
    });
  });

  group('solveFingerprint', () {
    test('separates identical scrambles and timestamps across different events', () {
      final ts = DateTime.utc(2026, 12, 29, 10, 0, 0, 420);
      final fp333 = solveFingerprint(
        event: '333',
        rawMs: 12000,
        penalty: SolvePenalty.none,
        scramble: "R  U   R' U'",
        createdAt: ts,
      );
      final fpOh = solveFingerprint(
        event: '333oh',
        rawMs: 12000,
        penalty: SolvePenalty.none,
        scramble: "R U R' U'",
        createdAt: ts,
      );
      final fpSame = solveFingerprint(
        event: '333',
        rawMs: 12000,
        penalty: SolvePenalty.none,
        scramble: "R U R' U'",
        createdAt: DateTime.utc(2026, 12, 29, 10, 0, 0, 999),
      );
      expect(fp333, isNot(fpOh));
      expect(fp333, fpSame);
    });
  });
}
