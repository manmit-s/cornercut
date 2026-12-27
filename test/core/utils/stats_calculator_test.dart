import 'package:chronospin/core/utils/stats_calculator.dart';
import 'package:chronospin/core/utils/time_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

StatSolve _sec(double seconds, [SolvePenalty penalty = SolvePenalty.none]) {
  return StatSolve(
    rawMs: (seconds * 1000).round(),
    penalty: penalty,
  );
}

void main() {
  group('StatsCalculator — SPEC §10 required cases', () {
    test('Ao5: 10, 12, 11, 9, 15 -> 11.00', () {
      final result = StatsCalculator.computeAverage(
        [_sec(10), _sec(12), _sec(11), _sec(9), _sec(15)],
        size: 5,
      );
      expect(result.stat.format(), '11.00');
      expect(result.items.where((i) => i.isDropped).length, 2);
      expect(result.items[3].isDropped, isTrue); // 9.00
      expect(result.items[4].isDropped, isTrue); // 15.00
    });

    test('Ao5: 10, 12, 11, 9, DNF -> 11.00 (single DNF bracketed as worst)', () {
      final result = StatsCalculator.computeAverage(
        [
          _sec(10),
          _sec(12),
          _sec(11),
          _sec(9),
          const StatSolve(rawMs: 8500, penalty: SolvePenalty.dnf),
        ],
        size: 5,
      );
      expect(result.stat.format(), '11.00');
      expect(result.items[3].isDropped, isTrue); // 9.00
      expect(result.items[4].display, 'DNF');
      expect(result.items[4].isDropped, isTrue); // DNF bracketed as worst
    });

    test('Ao5: 10, 12, 11, DNF, DNF -> DNF', () {
      final result = StatsCalculator.computeAverage(
        [
          _sec(10),
          _sec(12),
          _sec(11),
          const StatSolve(rawMs: 9000, penalty: SolvePenalty.dnf),
          const StatSolve(rawMs: 9500, penalty: SolvePenalty.dnf),
        ],
        size: 5,
      );
      expect(result.stat.isDnf, isTrue);
      expect(result.stat.isMissing, isFalse);
      expect(result.stat.format(), 'DNF');
    });

    test('Ao5: 9.00, 10.00, 10.01, 10.01, 15.00 -> 10.01 (half-up rounding)', () {
      final result = StatsCalculator.computeAverage(
        [_sec(9.00), _sec(10.00), _sec(10.01), _sec(10.01), _sec(15.00)],
        size: 5,
      );
      expect(result.stat.format(), '10.01');
    });

    test('Ao12: 10 through 21 (whole seconds) -> 15.50', () {
      final solves = [for (int s = 10; s <= 21; s++) _sec(s.toDouble())];
      final result = StatsCalculator.computeAverage(solves, size: 12);
      expect(result.stat.format(), '15.50');
    });
  });

  group('StatsCalculator — extra edge cases', () {
    test('equal best or worst times bracket only one of each', () {
      final dupBestAndWorst = StatsCalculator.computeAverage(
        [_sec(10.00), _sec(10.00), _sec(11.00), _sec(12.00), _sec(12.00)],
        size: 5,
      );
      expect(dupBestAndWorst.stat.format(), '11.00');
      final dropped = dupBestAndWorst.items
          .asMap()
          .entries
          .where((e) => e.value.isDropped)
          .map((e) => e.key)
          .toList();
      expect(dropped.length, 2);
      expect(
        dupBestAndWorst.items.where((i) => i.isDropped && i.display == '10.00').length,
        1,
      );
      expect(
        dupBestAndWorst.items.where((i) => i.isDropped && i.display == '12.00').length,
        1,
      );

      // All 5 identical -> still bracket exactly 2 distinct items
      final allEqual = StatsCalculator.computeAverage(
        List.filled(5, _sec(10.00)),
        size: 5,
      );
      expect(allEqual.stat.format(), '10.00');
      expect(allEqual.items.where((i) => i.isDropped).length, 2);
    });

    test('+2 applied after truncation in averages', () {
      // 10.009s -> 10.00; 10.009s +2 -> 12.00+ (not 12.01)
      final result = StatsCalculator.computeAverage(
        [
          const StatSolve(rawMs: 9009),
          const StatSolve(rawMs: 10009, penalty: SolvePenalty.plus2),
          const StatSolve(rawMs: 10009),
          const StatSolve(rawMs: 10009),
          const StatSolve(rawMs: 15009),
        ],
        size: 5,
      );
      // Middle 3: 1000 + 1000 + 1200 = 3200 / 3 = 1066.66... -> 1067 cs = 10.67
      expect(result.stat.format(), '10.67');
      expect(result.items[1].display, '12.00+');
    });

    test('averages over 10 minutes round half-up to whole seconds', () {
      // Middle 3: 605.00, 605.50, 606.00 -> avg = 605.50 -> rounds half-up to 10:06
      final result = StatsCalculator.computeAverage(
        [_sec(600), _sec(605.00), _sec(605.50), _sec(606.00), _sec(620)],
        size: 5,
      );
      expect(result.stat.format(), '10:06');

      // Middle 3: 605.00, 605.49, 605.98 -> avg = 605.49 -> rounds to 10:05
      final resultDown = StatsCalculator.computeAverage(
        [_sec(600), _sec(605.00), _sec(605.49), _sec(605.98), _sec(620)],
        size: 5,
      );
      expect(resultDown.stat.format(), '10:05');
    });

    test('fewer than 5 solves show -- for Ao5 and Ao12; DNF averages show DNF', () {
      final emptySummary = StatsCalculator.computeSummary(const []);
      expect(emptySummary.bestSingle.format(), '--');
      expect(emptySummary.currentAo5.stat.format(), '--');
      expect(emptySummary.currentAo12.stat.format(), '--');
      expect(emptySummary.bestAo5.format(), '--');
      expect(emptySummary.bestAo12.format(), '--');

      final fourSolves = StatsCalculator.computeSummary(
        [_sec(10), _sec(11), _sec(12), _sec(13)],
      );
      expect(fourSolves.bestSingle.format(), '10.00');
      expect(fourSolves.currentAo5.stat.isMissing, isTrue);
      expect(fourSolves.currentAo5.stat.format(), '--');
      expect(fourSolves.bestAo5.format(), '--');
      expect(fourSolves.currentAo12.stat.format(), '--');
      expect(fourSolves.bestAo12.format(), '--');

      // 5 solves with 2 DNFs -> Ao5 is DNF (never --)
      final dnfAo5Summary = StatsCalculator.computeSummary([
        _sec(10),
        _sec(11),
        _sec(12),
        const StatSolve(rawMs: 9000, penalty: SolvePenalty.dnf),
        const StatSolve(rawMs: 9500, penalty: SolvePenalty.dnf),
      ]);
      expect(dnfAo5Summary.currentAo5.stat.isDnf, isTrue);
      expect(dnfAo5Summary.currentAo5.stat.format(), 'DNF');
      expect(dnfAo5Summary.bestAo5.format(), 'DNF');
      expect(dnfAo5Summary.currentAo12.stat.format(), '--');
    });

    test('best Ao5 and best Ao12 scan every consecutive window', () {
      // First 5: 10,10,10,10,10 (Ao5=10.00), then slower solves 20..26
      final solves = [
        ...List.filled(5, _sec(10)),
        ...[20, 21, 22, 23, 24, 25, 26].map((s) => _sec(s.toDouble())),
      ];
      final summary = StatsCalculator.computeSummary(solves);
      expect(summary.bestSingle.format(), '10.00');
      expect(summary.bestAo5.format(), '10.00');
      expect(summary.currentAo5.stat.format(), '24.00');
      expect(summary.bestAo12.format(), '17.50');
    });
  });
}
