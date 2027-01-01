import 'package:cornercut/core/utils/stats_calculator.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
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

  group('StatsCalculator — streak calculation', () {
    DateTime localDay(int year, int month, int day, [int hour = 12, int min = 0]) =>
        DateTime(year, month, day, hour, min);

    test('returns 0 when there are no non-deleted solves', () {
      final now = localDay(2026, 12, 27);
      expect(StatsCalculator.computeStreakDays(const [], now: now), 0);
      expect(
        StatsCalculator.computeStreakDays(
          [StreakSolve(createdAt: now, isDeleted: true)],
          now: now,
        ),
        0,
      );
    });

    test('counts consecutive local calendar days including today', () {
      final now = localDay(2026, 12, 27, 20, 0);
      final solves = [
        StreakSolve(createdAt: localDay(2026, 12, 25, 23, 59)),
        StreakSolve(createdAt: localDay(2026, 12, 26, 0, 1)),
        StreakSolve(createdAt: localDay(2026, 12, 26, 18, 0)),
        StreakSolve(createdAt: localDay(2026, 12, 27, 9, 0)),
      ];
      expect(StatsCalculator.computeStreakDays(solves, now: now), 3);
    });

    test('stays visible all day today when yesterday has a solve, resets after a full missed day', () {
      final solves = [
        StreakSolve(createdAt: localDay(2026, 12, 24)),
        StreakSolve(createdAt: localDay(2026, 12, 25)),
        StreakSolve(createdAt: localDay(2026, 12, 26)),
      ];

      // On Dec 27 before solving: streak of 3 stays visible until midnight
      expect(
        StatsCalculator.computeStreakDays(solves, now: localDay(2026, 12, 27, 23, 59)),
        3,
      );

      // Once Dec 28 starts (full day Dec 27 missed): resets to 0
      expect(
        StatsCalculator.computeStreakDays(solves, now: localDay(2026, 12, 28, 0, 1)),
        0,
      );
    });

    test('ignores soft-deleted solves and stops at gap days', () {
      final now = localDay(2026, 12, 27);
      final solves = [
        StreakSolve(createdAt: localDay(2026, 12, 23)),
        StreakSolve(createdAt: localDay(2026, 12, 24)),
        // Dec 25 only has a deleted solve -> gap!
        StreakSolve(createdAt: localDay(2026, 12, 25), isDeleted: true),
        StreakSolve(createdAt: localDay(2026, 12, 26)),
        StreakSolve(createdAt: localDay(2026, 12, 27)),
      ];
      expect(StatsCalculator.computeStreakDays(solves, now: now), 2);
    });
  });

  group('StatsCalculator — Ao5 difference', () {
    test('returns signed centisecond delta when previous and current Ao5 are numeric', () {
      // First 5: 10, 12, 11, 9, 15 -> Ao5 = 11.00
      // 6th solve: 9.74 -> window [12, 11, 9, 15, 9.74] -> drop 9, 15 -> avg(12, 11, 9.74) = 10.9133 -> 10.91
      // Delta = 10.91 - 11.00 = -0.09
      final faster = StatsCalculator.computeAo5Delta([
        _sec(10),
        _sec(12),
        _sec(11),
        _sec(9),
        _sec(15),
        _sec(9.74),
      ]);
      expect(faster, -9);
      expect(formatSignedCentiseconds(faster!), '-0.09');

      // Slower 6th solve: 13.00 -> window [12, 11, 9, 15, 13] -> drop 9, 15 -> avg(12, 11, 13) = 12.00 (+1.00)
      final slower = StatsCalculator.computeAo5Delta([
        _sec(10),
        _sec(12),
        _sec(11),
        _sec(9),
        _sec(15),
        _sec(13),
      ]);
      expect(slower, 100);
      expect(formatSignedCentiseconds(slower!), '+1.00');
    });

    test('returns null when fewer than 6 solves or either Ao5 is DNF', () {
      expect(
        StatsCalculator.computeAo5Delta([_sec(10), _sec(11), _sec(12), _sec(13), _sec(14)]),
        isNull,
      );
      expect(
        StatsCalculator.computeAo5Delta([
          _sec(10),
          _sec(11),
          _sec(12),
          const StatSolve(rawMs: 9000, penalty: SolvePenalty.dnf),
          const StatSolve(rawMs: 9500, penalty: SolvePenalty.dnf),
          _sec(10),
        ]),
        isNull,
      );
    });
  });

  group('StatsCalculator — session mean', () {
    test('returns -- when empty and DNF when all solves are DNF', () {
      expect(StatsCalculator.computeSessionMean([]).format(), '--');
      expect(
        StatsCalculator.computeSessionMean([
          const StatSolve(rawMs: 10000, penalty: SolvePenalty.dnf),
          const StatSolve(rawMs: 12000, penalty: SolvePenalty.dnf),
        ]).format(),
        'DNF',
      );
    });

    test('computes rounded centisecond mean excluding DNFs', () {
      final mean = StatsCalculator.computeSessionMean([
        _sec(10),
        _sec(11),
        _sec(12),
        const StatSolve(rawMs: 9000, penalty: SolvePenalty.dnf),
      ]);
      expect(mean.format(), '11.00');
    });
  });

  group('StatsCalculator — computeBestsReport', () {
    DateTime utc(int day, [int hour = 12]) => DateTime.utc(2026, 12, day, hour);

    test('returns empty/missing defaults when no solves exist', () {
      final report = StatsCalculator.computeBestsReport(const []);
      expect(report.bestSingle.stat.isMissing, isTrue);
      expect(report.bestMo3.stat.isMissing, isTrue);
      expect(report.bestAo5.stat.isMissing, isTrue);
      expect(report.bestAo12.stat.isMissing, isTrue);
      expect(report.bestAo50.stat.isMissing, isTrue);
      expect(report.bestAo100.stat.isMissing, isTrue);
      expect(report.pbProgressionNewestFirst, isEmpty);
      expect(report.distribution, isEmpty);
      expect(report.consistency.longestStreakDays, 0);
      expect(report.consistency.totalSolvingMs, 0);
      expect(report.consistency.stdDevCs, isNull);
    });

    test('computes best single, Mo3, Ao5 window breakdown, PB progression, barriers, and consistency', () {
      final solves = [
        BestsSolveInput(id: 's1', rawMs: 22000, penalty: SolvePenalty.none, createdAt: utc(1, 10)),
        BestsSolveInput(id: 's2', rawMs: 18500, penalty: SolvePenalty.none, createdAt: utc(1, 11)),
        BestsSolveInput(id: 's3', rawMs: 19000, penalty: SolvePenalty.none, createdAt: utc(2, 10)),
        // 15.20 -> +2 = 17.20 (breaks 18.50 PB!)
        BestsSolveInput(id: 's4', rawMs: 15200, penalty: SolvePenalty.plus2, createdAt: utc(2, 11)),
        BestsSolveInput(id: 's5', rawMs: 14000, penalty: SolvePenalty.none, createdAt: utc(2, 12)),
        // DNF should never count as PB single
        BestsSolveInput(id: 's6', rawMs: 8000, penalty: SolvePenalty.dnf, createdAt: utc(4, 10)),
        BestsSolveInput(id: 's7', rawMs: 11800, penalty: SolvePenalty.none, createdAt: utc(4, 11)),
      ];

      final report = StatsCalculator.computeBestsReport(solves);

      expect(report.bestSingle.stat.format(), '11.80');
      expect(report.bestSingle.solveId, 's7');

      // Best Mo3 among valid 3-solve windows: [s3=19.00, s4=17.20+, s5=14.00] -> avg = 16.73
      expect(report.bestMo3.stat.format(), '16.73');
      expect(report.bestMo3.window.length, 3);

      // Best Ao5: [s3=19.00, s4=17.20+, s5=14.00, s6=DNF, s7=11.80] -> drop 11.80 & DNF -> avg(19.00,17.20,14.00) = 16.73
      expect(report.bestAo5.stat.format(), '16.73');
      expect(report.bestAo5.window.length, 5);
      expect(report.bestAo5.window.where((w) => w.isDropped).length, 2);

      // PB progression newest first: 11.80 (-2.20), 14.00 (-3.20), 17.20+ (-1.30), 18.50 (-3.50), 22.00 (null)
      expect(report.pbProgressionNewestFirst.length, 5);
      expect(report.pbProgressionNewestFirst.first.solveId, 's7');
      expect(report.pbProgressionNewestFirst.first.deltaCs, -220);
      expect(report.pbProgressionNewestFirst[1].solveId, 's5');
      expect(report.pbProgressionNewestFirst[1].deltaCs, -320);
      expect(report.pbProgressionNewestFirst[2].solveId, 's4');
      expect(report.pbProgressionNewestFirst[2].penalty, SolvePenalty.plus2);
      expect(report.pbProgressionNewestFirst.last.solveId, 's1');
      expect(report.pbProgressionNewestFirst.last.deltaCs, isNull);

      // Sub barriers: best single 11.80 breaks Sub-30, Sub-25, Sub-20, Sub-15, Sub-12 (not Sub-10)
      final sub12 = report.subBarriers.firstWhere((b) => b.label == 'Sub-12');
      final sub10 = report.subBarriers.firstWhere((b) => b.label == 'Sub-10');
      final sub20 = report.subBarriers.firstWhere((b) => b.label == 'Sub-20');
      expect(sub12.singleBroken, isTrue);
      expect(sub12.ao5Broken, isFalse);
      expect(sub20.ao5Broken, isTrue);
      expect(sub10.singleBroken, isFalse);

      // Consistency & volume
      expect(report.consistency.okCount, 5);
      expect(report.consistency.plus2Count, 1);
      expect(report.consistency.dnfCount, 1);
      expect(report.consistency.longestStreakDays, 2); // Dec 1 & Dec 2
      expect(report.consistency.mostSolvesInDay, 3); // Dec 2
      expect(report.consistency.stdDevCs, isNotNull);
      expect(report.distribution, isNotEmpty);
      expect(
        report.distribution.fold<int>(0, (sum, b) => sum + b.count),
        6, // excludes DNF
      );
    });
  });

  group('StatsCalculator — reference equivalence for optimized rolling windows', () {
    int trimCountFor(int size) => size <= 12 ? 1 : (size + 19) ~/ 20;

    FormattedStat refBestAvg(List<StatSolve> solves, int size) {
      if (solves.length < size) return const FormattedStat.missing();
      final trim = trimCountFor(size);
      int? minAvg;
      for (int i = 0; i <= solves.length - size; i++) {
        final vals = [
          for (int j = i; j < i + size; j++)
            effectiveCentiseconds(solves[j].rawMs, solves[j].penalty),
        ];
        final dnfCount = vals.where((v) => v == null).length;
        if (dnfCount > trim) continue;
        final numeric = vals.whereType<int>().toList()..sort();
        // Drop `trim` smallest and `trim - dnfCount` largest numeric solves
        // (all `dnfCount` DNFs occupy the high end and are dropped first).
        final end = numeric.length - (trim - dnfCount);
        int sum = 0;
        for (int k = trim; k < end; k++) {
          sum += numeric[k];
        }
        final count = end - trim;
        if (count <= 0) continue;
        final avg = (sum + count ~/ 2) ~/ count;
        if (minAvg == null || avg < minAvg) {
          minAvg = avg;
        }
      }
      if (minAvg == null) return const FormattedStat.dnf();
      return FormattedStat.value(minAvg);
    }

    FormattedStat refBestMo3(List<StatSolve> solves) {
      if (solves.length < 3) return const FormattedStat.missing();
      int? minMean;
      for (int i = 0; i <= solves.length - 3; i++) {
        int sum = 0;
        bool hasDnf = false;
        for (int j = i; j < i + 3; j++) {
          final cs = effectiveCentiseconds(solves[j].rawMs, solves[j].penalty);
          if (cs == null) {
            hasDnf = true;
            break;
          }
          sum += cs;
        }
        if (hasDnf) continue;
        final mean = (sum + 1) ~/ 3;
        if (minMean == null || mean < minMean) minMean = mean;
      }
      if (minMean == null) return const FormattedStat.dnf();
      return FormattedStat.value(minMean);
    }

    test('matches reference on empty, < 5 solves, +2, DNF, all-DNF, and deleted solves', () {
      final base = DateTime.utc(2026, 12, 1, 10);
      final cases = <List<StatSolve>>[
        [],
        [_sec(12.345, SolvePenalty.plus2)],
        [_sec(10), _sec(12, SolvePenalty.dnf)],
        [_sec(10), _sec(11, SolvePenalty.plus2), _sec(12)],
        [_sec(9), _sec(10, SolvePenalty.dnf), _sec(11, SolvePenalty.dnf), _sec(12)],
        [
          _sec(10, SolvePenalty.dnf),
          _sec(11, SolvePenalty.dnf),
          _sec(12, SolvePenalty.dnf),
          _sec(13, SolvePenalty.dnf),
          _sec(14, SolvePenalty.dnf),
        ],
        [
          _sec(10),
          _sec(12, SolvePenalty.dnf),
          _sec(11, SolvePenalty.plus2),
          _sec(9.009),
          _sec(13, SolvePenalty.dnf),
        ],
      ];

      for (final solves in cases) {
        final summary = StatsCalculator.computeSummary(solves);
        expect(summary.bestAo5.format(), refBestAvg(solves, 5).format());
        expect(summary.bestAo12.format(), refBestAvg(solves, 12).format());

        final bestsInput = [
          for (int i = 0; i < solves.length; i++)
            BestsSolveInput(
              id: 's$i',
              rawMs: solves[i].rawMs,
              penalty: solves[i].penalty,
              createdAt: base.add(Duration(minutes: i)),
            ),
        ];
        final report = StatsCalculator.computeBestsReport(bestsInput);
        expect(report.bestMo3.stat.format(), refBestMo3(solves).format());
        expect(report.bestAo5.stat.format(), refBestAvg(solves, 5).format());
        expect(report.bestAo12.stat.format(), refBestAvg(solves, 12).format());
        expect(report.bestAo50.stat.format(), refBestAvg(solves, 50).format());
        expect(report.bestAo100.stat.format(), refBestAvg(solves, 100).format());
      }

      // Deleted solves are excluded from streak calculation.
      final streak = StatsCalculator.computeStreakDays(
        [
          StreakSolve(createdAt: base, isDeleted: true),
          StreakSolve(createdAt: base.add(const Duration(days: 1)), isDeleted: false),
        ],
        now: base.add(const Duration(days: 1, hours: 1)),
      );
      expect(streak, 1);
    });

    test('matches reference exactly across 250 mixed solves (none, +2, DNF, ties, >10m)', () {
      var seed = 42;
      int nextInt(int max) {
        seed = (seed * 1103515245 + 12345) & 0x7fffffff;
        return seed % max;
      }

      final base = DateTime.utc(2026, 1, 1, 8);
      final solves = <StatSolve>[];
      final inputs = <BestsSolveInput>[];
      for (int i = 0; i < 250; i++) {
        final r = nextInt(10);
        final penalty = r == 0
            ? SolvePenalty.dnf
            : (r == 1 ? SolvePenalty.plus2 : SolvePenalty.none);
        final rawMs = i % 37 == 0
            ? 605400 + nextInt(4000) // > 10 min
            : 9000 + nextInt(7000);
        solves.add(StatSolve(rawMs: rawMs, penalty: penalty));
        inputs.add(
          BestsSolveInput(
            id: 'r$i',
            rawMs: rawMs,
            penalty: penalty,
            createdAt: base.add(Duration(minutes: i)),
          ),
        );
      }

      final summary = StatsCalculator.computeSummary(solves);
      expect(summary.bestAo5.format(), refBestAvg(solves, 5).format());
      expect(summary.bestAo12.format(), refBestAvg(solves, 12).format());

      final report = StatsCalculator.computeBestsReport(inputs);
      expect(report.bestMo3.stat.format(), refBestMo3(solves).format());
      expect(report.bestAo5.stat.format(), refBestAvg(solves, 5).format());
      expect(report.bestAo12.stat.format(), refBestAvg(solves, 12).format());
      expect(report.bestAo50.stat.format(), refBestAvg(solves, 50).format());
      expect(report.bestAo100.stat.format(), refBestAvg(solves, 100).format());
      expect(report.bestAo5.window.where((w) => w.isDropped).length, 2);
      expect(report.bestAo12.window.where((w) => w.isDropped).length, 2);
      expect(report.bestAo50.window.where((w) => w.isDropped).length, 6);
      expect(report.bestAo100.window.where((w) => w.isDropped).length, 10);
    });

    test('Ao50 trims 3 per end and Ao100 trims 5 per end (common timer convention)', () {
      final base = DateTime.utc(2026, 12, 1, 9);

      List<BestsSolveInput> buildInputs(int count, {required int dnfCount}) {
        return [
          for (int i = 0; i < count; i++)
            BestsSolveInput(
              id: 't$i',
              rawMs: i < 3
                  ? 5000 // ultra fast outliers
                  : (i >= count - 3 && dnfCount == 0
                      ? 40000 // ultra slow outliers
                      : 10000),
              penalty: i >= count - dnfCount
                  ? SolvePenalty.dnf
                  : SolvePenalty.none,
              createdAt: base.add(Duration(minutes: i)),
            ),
        ];
      }

      // Ao50 with 3 DNFs is valid; 3 fastest and 3 DNFs dropped -> exact 10.00.
      final ao50ThreeDnf =
          StatsCalculator.computeBestsReport(buildInputs(50, dnfCount: 3));
      expect(ao50ThreeDnf.bestAo50.stat.format(), '10.00');
      expect(ao50ThreeDnf.bestAo50.window.where((w) => w.isDropped).length, 6);

      // Ao50 with 4 DNFs exceeds trim count (3) -> DNF.
      final ao50FourDnf =
          StatsCalculator.computeBestsReport(buildInputs(50, dnfCount: 4));
      expect(ao50FourDnf.bestAo50.stat.isDnf, isTrue);

      // Ao100 with 5 DNFs is valid; 5 fastest and 5 DNFs dropped -> exact 10.00.
      final ao100FiveDnf =
          StatsCalculator.computeBestsReport(buildInputs(100, dnfCount: 5));
      expect(ao100FiveDnf.bestAo100.stat.format(), '10.00');
      expect(
        ao100FiveDnf.bestAo100.window.where((w) => w.isDropped).length,
        10,
      );

      // Ao100 with 6 DNFs exceeds trim count (5) -> DNF.
      final ao100SixDnf =
          StatsCalculator.computeBestsReport(buildInputs(100, dnfCount: 6));
      expect(ao100SixDnf.bestAo100.stat.isDnf, isTrue);

      // Direct computeAverage API matches the same trim rules.
      final directAo50 = StatsCalculator.computeAverage(
        [
          for (int i = 0; i < 50; i++)
            StatSolve(
              rawMs: i < 3 ? 5000 : 10000,
              penalty: i >= 47 ? SolvePenalty.dnf : SolvePenalty.none,
            ),
        ],
        size: 50,
      );
      expect(directAo50.stat.format(), '10.00');
      expect(directAo50.items.where((it) => it.isDropped).length, 6);
    });

    test('uses approved per-event Sub-X thresholds and hides barriers for FMC', () {
      expect(
        StatsCalculator.subBarriersForEvent('333').map((t) => t.$1).toList(),
        ['Sub-30', 'Sub-25', 'Sub-20', 'Sub-15', 'Sub-12', 'Sub-10', 'Sub-8'],
      );
      expect(
        StatsCalculator.subBarriersForEvent('222').map((t) => t.$1).toList(),
        ['Sub-10', 'Sub-7', 'Sub-5', 'Sub-4', 'Sub-3', 'Sub-2'],
      );
      expect(
        StatsCalculator.subBarriersForEvent('444').map((t) => t.$1).toList(),
        ['Sub-2:00', 'Sub-1:30', 'Sub-1:00', 'Sub-45', 'Sub-35', 'Sub-30'],
      );
      expect(
        StatsCalculator.subBarriersForEvent('555').map((t) => t.$1).toList(),
        ['Sub-3:30', 'Sub-2:30', 'Sub-2:00', 'Sub-1:30', 'Sub-1:15', 'Sub-1:00'],
      );
      expect(
        StatsCalculator.subBarriersForEvent('333oh').map((t) => t.$1).toList(),
        ['Sub-1:00', 'Sub-45', 'Sub-30', 'Sub-20', 'Sub-15', 'Sub-12'],
      );
      expect(
        StatsCalculator.subBarriersForEvent('pyram').map((t) => t.$1).toList(),
        ['Sub-20', 'Sub-15', 'Sub-10', 'Sub-7', 'Sub-5', 'Sub-3'],
      );
      expect(
        StatsCalculator.subBarriersForEvent('skewb').map((t) => t.$1).toList(),
        ['Sub-20', 'Sub-15', 'Sub-10', 'Sub-7', 'Sub-5', 'Sub-3'],
      );
      expect(
        StatsCalculator.subBarriersForEvent('minx').map((t) => t.$1).toList(),
        ['Sub-3:00', 'Sub-2:00', 'Sub-1:30', 'Sub-1:15', 'Sub-1:00', 'Sub-45'],
      );
      expect(
        StatsCalculator.subBarriersForEvent('sq1').map((t) => t.$1).toList(),
        ['Sub-1:00', 'Sub-45', 'Sub-30', 'Sub-20', 'Sub-15', 'Sub-10'],
      );
      expect(
        StatsCalculator.subBarriersForEvent('clock').map((t) => t.$1).toList(),
        ['Sub-30', 'Sub-20', 'Sub-15', 'Sub-10', 'Sub-7', 'Sub-5'],
      );
      expect(
        StatsCalculator.subBarriersForEvent('666').map((t) => t.$1).toList(),
        ['Sub-6:00', 'Sub-4:30', 'Sub-3:30', 'Sub-2:45', 'Sub-2:15', 'Sub-1:45'],
      );
      expect(
        StatsCalculator.subBarriersForEvent('777').map((t) => t.$1).toList(),
        ['Sub-9:00', 'Sub-7:00', 'Sub-5:30', 'Sub-4:30', 'Sub-3:45', 'Sub-3:00'],
      );
      expect(
        StatsCalculator.subBarriersForEvent('333bf').map((t) => t.$1).toList(),
        ['Sub-5:00', 'Sub-3:00', 'Sub-2:00', 'Sub-1:00', 'Sub-45', 'Sub-30'],
      );
      expect(
        StatsCalculator.subBarriersForEvent('444bf').map((t) => t.$1).toList(),
        ['Sub-15:00', 'Sub-10:00', 'Sub-7:00', 'Sub-5:00', 'Sub-3:30', 'Sub-2:30'],
      );
      expect(
        StatsCalculator.subBarriersForEvent('555bf').map((t) => t.$1).toList(),
        ['Sub-30:00', 'Sub-20:00', 'Sub-15:00', 'Sub-10:00', 'Sub-7:00', 'Sub-5:00'],
      );
      expect(StatsCalculator.subBarriersForEvent('333fm'), isEmpty);

      final base = DateTime.utc(2026, 12, 1, 9);
      final report444 = StatsCalculator.computeBestsReport(
        [
          BestsSolveInput(
            id: 'f1',
            rawMs: 44990,
            penalty: SolvePenalty.none,
            createdAt: base,
          ),
        ],
        event: '444',
      );
      expect(report444.subBarriers.length, 6);
      expect(
        report444.subBarriers.firstWhere((b) => b.label == 'Sub-45').singleBroken,
        isTrue,
      );
      expect(
        report444.subBarriers.firstWhere((b) => b.label == 'Sub-35').singleBroken,
        isFalse,
      );

      final reportFmc = StatsCalculator.computeBestsReport(
        [
          BestsSolveInput(
            id: 'm1',
            rawMs: 1200000,
            penalty: SolvePenalty.none,
            createdAt: base,
          ),
        ],
        event: '333fm',
      );
      expect(reportFmc.subBarriers, isEmpty);
    });
  });
}
