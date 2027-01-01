import 'dart:math' as math;
import 'dart:typed_data';

import 'time_formatter.dart';

/// Minimal pure-Dart solve input required for statistics calculation.
class StatSolve {
  final int rawMs;
  final SolvePenalty penalty;

  const StatSolve({
    required this.rawMs,
    this.penalty = SolvePenalty.none,
  });
}

/// Minimal pure-Dart solve input required for local calendar-day streak calculation.
class StreakSolve {
  final DateTime createdAt;
  final bool isDeleted;

  const StreakSolve({
    required this.createdAt,
    this.isDeleted = false,
  });
}

/// Represents a computed single or trimmed average statistic.
class FormattedStat {
  final int? centiseconds;
  final bool isMissing;
  final bool isDnf;
  final SolvePenalty? penalty;

  const FormattedStat._({
    required this.centiseconds,
    required this.isMissing,
    required this.isDnf,
    this.penalty,
  });

  /// Too few solves exist to compute this statistic (`--`).
  const FormattedStat.missing()
      : this._(
          centiseconds: null,
          isMissing: true,
          isDnf: false,
        );

  /// Enough solves exist, but the statistic resolves to `DNF`.
  const FormattedStat.dnf()
      : this._(
          centiseconds: null,
          isMissing: false,
          isDnf: true,
        );

  /// Valid statistic value in integer centiseconds.
  const FormattedStat.value(int centiseconds, {SolvePenalty? penalty})
      : this._(
          centiseconds: centiseconds,
          isMissing: false,
          isDnf: false,
          penalty: penalty,
        );

  /// Formats the statistic as `--`, `DNF`, `9.07`, `14.34+`, `1:02.45`, or `10:05`.
  String format() {
    if (isMissing) {
      return '--';
    }
    if (isDnf) {
      return 'DNF';
    }
    final formatted = formatCentiseconds(centiseconds!);
    return penalty == SolvePenalty.plus2 ? '$formatted+' : formatted;
  }
}

/// One solve entry inside a trimmed average breakdown (e.g. `(9.00)`).
class AverageBreakdownItem {
  final String display;
  final bool isDropped;

  const AverageBreakdownItem({
    required this.display,
    required this.isDropped,
  });
}

/// Result of computing a trimmed average along with per-solve drop flags.
class CurrentAverageResult {
  final FormattedStat stat;
  final List<AverageBreakdownItem> items;

  const CurrentAverageResult({
    required this.stat,
    required this.items,
  });
}

/// Aggregated Phase 1 statistics derived from a list of solves.
class StatsSummary {
  final FormattedStat bestSingle;
  final FormattedStat mean;
  final CurrentAverageResult currentAo5;
  final CurrentAverageResult currentAo12;
  final FormattedStat bestAo5;
  final FormattedStat bestAo12;

  const StatsSummary({
    required this.bestSingle,
    required this.mean,
    required this.currentAo5,
    required this.currentAo12,
    required this.bestAo5,
    required this.bestAo12,
  });
}

/// Input record with identity and timestamp for computing full [BestsReport].
class BestsSolveInput {
  final String id;
  final int rawMs;
  final SolvePenalty penalty;
  final DateTime createdAt;

  const BestsSolveInput({
    required this.id,
    required this.rawMs,
    this.penalty = SolvePenalty.none,
    required this.createdAt,
  });
}

/// One solve entry inside a best average/mean window breakdown.
class BestWindowItem {
  final String solveId;
  final String display;
  final bool isDropped;

  const BestWindowItem({
    required this.solveId,
    required this.display,
    required this.isDropped,
  });
}

/// Best single or rolling average record paired with date and window context.
class BestRecord {
  final FormattedStat stat;
  final String? solveId;
  final DateTime? achievedAt;
  final List<BestWindowItem> window;

  const BestRecord({
    required this.stat,
    this.solveId,
    this.achievedAt,
    this.window = const [],
  });

  const BestRecord.missing() : this(stat: const FormattedStat.missing());
}

/// One milestone entry where the user broke their previous PB single.
class PbHistoryEntry {
  final String solveId;
  final int centiseconds;
  final int? deltaCs;
  final DateTime achievedAt;
  final SolvePenalty penalty;

  const PbHistoryEntry({
    required this.solveId,
    required this.centiseconds,
    required this.deltaCs,
    required this.achievedAt,
    required this.penalty,
  });
}

/// One pace bracket inside the auto-scaled time distribution histogram.
class TimeBucket {
  final String label;
  final int count;
  final double fraction;
  final bool isFastest;

  const TimeBucket({
    required this.label,
    required this.count,
    required this.fraction,
    this.isFastest = false,
  });
}

/// Clean milestone tracking whether a Sub-X barrier has been broken.
class SubBarrier {
  final String label;
  final int thresholdCs;
  final bool singleBroken;
  final bool ao5Broken;

  const SubBarrier({
    required this.label,
    required this.thresholdCs,
    required this.singleBroken,
    required this.ao5Broken,
  });
}

/// Consistency, penalty distribution, streak, and total volume metrics.
class ConsistencyStats {
  final int? stdDevCs;
  final int okCount;
  final int plus2Count;
  final int dnfCount;
  final int longestStreakDays;
  final int totalSolvingMs;
  final int mostSolvesInDay;
  final DateTime? mostSolvesDay;

  const ConsistencyStats({
    required this.stdDevCs,
    required this.okCount,
    required this.plus2Count,
    required this.dnfCount,
    required this.longestStreakDays,
    required this.totalSolvingMs,
    required this.mostSolvesInDay,
    required this.mostSolvesDay,
  });

  int get totalCount => okCount + plus2Count + dnfCount;
}

/// Full derived snapshot rendered by `BestsScreen`.
class BestsReport {
  final BestRecord bestSingle;
  final BestRecord bestMo3;
  final BestRecord bestAo5;
  final BestRecord bestAo12;
  final BestRecord bestAo50;
  final BestRecord bestAo100;
  final List<PbHistoryEntry> pbProgressionNewestFirst;
  final List<TimeBucket> distribution;
  final List<SubBarrier> subBarriers;
  final ConsistencyStats consistency;

  const BestsReport({
    required this.bestSingle,
    required this.bestMo3,
    required this.bestAo5,
    required this.bestAo12,
    required this.bestAo50,
    required this.bestAo100,
    required this.pbProgressionNewestFirst,
    required this.distribution,
    required this.subBarriers,
    required this.consistency,
  });
}

/// Pure-Dart integer-centisecond calculator for WCA-style singles and trimmed averages.
class StatsCalculator {
  const StatsCalculator._();

  /// Number of solves trimmed from each end under the common timer convention
  /// (not a WCA rule): 1 for Ao5/Ao12, 3 for Ao50, 5 for Ao100.
  static int trimCountForAverage(int size) {
    return size <= 12 ? 1 : (size + 19) ~/ 20;
  }

  /// Computes the latest trimmed average of [size] from chronological [solves].
  static CurrentAverageResult computeAverage(
    List<StatSolve> solves, {
    required int size,
  }) {
    assert(size >= 3);
    if (solves.length < size) {
      return const CurrentAverageResult(
        stat: FormattedStat.missing(),
        items: [],
      );
    }

    final window = solves.length == size
        ? solves
        : solves.sublist(solves.length - size);

    final trim = trimCountForAverage(size);
    if (trim == 1) {
      final values = List<int?>.generate(
        size,
        (i) => effectiveCentiseconds(window[i].rawMs, window[i].penalty),
      );

      final (bestIndex, worstIndex) = _dropIndices(values);
      final stat = _computeWindowStatFromValues(values, bestIndex, worstIndex);

      final items = List<AverageBreakdownItem>.generate(size, (i) {
        final s = window[i];
        return AverageBreakdownItem(
          display: formatSingle(s.rawMs, s.penalty),
          isDropped: i == bestIndex || i == worstIndex,
        );
      });

      return CurrentAverageResult(stat: stat, items: items);
    }

    final csValues = _toCentisecondsArray(window);
    final scratch = Int32List(size);
    final avgCs = _evalMultiTrimmedWindow(csValues, 0, size, trim, scratch);
    final dropped = _droppedOffsetsMultiTrim(csValues, 0, size, trim);
    final stat =
        avgCs < 0 ? const FormattedStat.dnf() : FormattedStat.value(avgCs);

    final items = List<AverageBreakdownItem>.generate(size, (i) {
      final s = window[i];
      return AverageBreakdownItem(
        display: formatSingle(s.rawMs, s.penalty),
        isDropped: dropped[i],
      );
    });

    return CurrentAverageResult(stat: stat, items: items);
  }

  /// Computes best single, mean, current Ao5/Ao12, and best Ao5/Ao12 from [solvesChronological].
  static StatsSummary computeSummary(List<StatSolve> solvesChronological) {
    final csValues = _toCentisecondsArray(solvesChronological);
    final bestSingle = _computeBestSingleFromCs(csValues);
    final mean = _computeMeanFromCs(csValues);
    final currentAo5 = computeAverage(solvesChronological, size: 5);
    final currentAo12 = computeAverage(solvesChronological, size: 12);
    final bestAo5 = _computeBestAverageFromCs(csValues, size: 5);
    final bestAo12 = _computeBestAverageFromCs(csValues, size: 12);

    return StatsSummary(
      bestSingle: bestSingle,
      mean: mean,
      currentAo5: currentAo5,
      currentAo12: currentAo12,
      bestAo5: bestAo5,
      bestAo12: bestAo12,
    );
  }

  /// Packs effective centiseconds into a flat [Int32List] (`-1` marks DNF) so
  /// sliding-window loops run with zero per-window heap allocations.
  static Int32List _toCentisecondsArray(List<StatSolve> solves) {
    final values = Int32List(solves.length);
    for (int i = 0; i < solves.length; i++) {
      final s = solves[i];
      values[i] = effectiveCentiseconds(s.rawMs, s.penalty) ?? -1;
    }
    return values;
  }

  static Int32List _bestsToCentisecondsArray(List<BestsSolveInput> solves) {
    final values = Int32List(solves.length);
    for (int i = 0; i < solves.length; i++) {
      final s = solves[i];
      values[i] = effectiveCentiseconds(s.rawMs, s.penalty) ?? -1;
    }
    return values;
  }

  static FormattedStat _computeBestSingleFromCs(Int32List csValues) {
    if (csValues.isEmpty) {
      return const FormattedStat.missing();
    }
    int minCs = -1;
    for (int i = 0; i < csValues.length; i++) {
      final cs = csValues[i];
      if (cs < 0) {
        continue;
      }
      if (minCs < 0 || cs < minCs) {
        minCs = cs;
      }
    }
    if (minCs < 0) {
      return const FormattedStat.dnf();
    }
    return FormattedStat.value(minCs);
  }

  static FormattedStat _computeMeanFromCs(Int32List csValues) {
    if (csValues.isEmpty) {
      return const FormattedStat.missing();
    }
    int sum = 0;
    int count = 0;
    for (int i = 0; i < csValues.length; i++) {
      final cs = csValues[i];
      if (cs < 0) {
        continue;
      }
      sum += cs;
      count++;
    }
    if (count == 0) {
      return const FormattedStat.dnf();
    }
    final roundedCs = (sum + count ~/ 2) ~/ count;
    return FormattedStat.value(roundedCs);
  }

  /// Computes the arithmetic mean over all non-DNF solves in integer centiseconds
  /// (rounded half-up). Returns `--` if empty and `DNF` if every solve is DNF.
  static FormattedStat computeSessionMean(List<StatSolve> solves) {
    if (solves.isEmpty) {
      return const FormattedStat.missing();
    }
    int sum = 0;
    int count = 0;
    for (final solve in solves) {
      final cs = effectiveCentiseconds(solve.rawMs, solve.penalty);
      if (cs == null) {
        continue;
      }
      sum += cs;
      count++;
    }
    if (count == 0) {
      return const FormattedStat.dnf();
    }
    final roundedCs = (sum + count ~/ 2) ~/ count;
    return FormattedStat.value(roundedCs);
  }

  /// Returns signed centisecond difference between current Ao5 and previous Ao5,
  /// or `null` if fewer than 6 solves exist or either Ao5 is DNF.
  static int? computeAo5Delta(List<StatSolve> solvesChronological) {
    if (solvesChronological.length < 6) {
      return null;
    }
    final previous = computeAverage(
      solvesChronological.sublist(0, solvesChronological.length - 1),
      size: 5,
    ).stat;
    final current = computeAverage(solvesChronological, size: 5).stat;
    if (previous.centiseconds == null || current.centiseconds == null) {
      return null;
    }
    return current.centiseconds! - previous.centiseconds!;
  }

  /// Calculates consecutive local calendar days with at least one non-deleted solve.
  ///
  /// The streak remains visible throughout today if yesterday had a solve, and
  /// resets to `0` once a full calendar day is missed without a solve.
  static int computeStreakDays(
    List<StreakSolve> solves, {
    DateTime? now,
  }) {
    final activeDays = <DateTime>{};
    for (final solve in solves) {
      if (solve.isDeleted) {
        continue;
      }
      final local = solve.createdAt.toLocal();
      activeDays.add(DateTime(local.year, local.month, local.day));
    }

    if (activeDays.isEmpty) {
      return 0;
    }

    final localNow = (now ?? DateTime.now()).toLocal();
    final today = DateTime(localNow.year, localNow.month, localNow.day);
    final yesterday = DateTime(today.year, today.month, today.day - 1);

    DateTime cursor;
    if (activeDays.contains(today)) {
      cursor = today;
    } else if (activeDays.contains(yesterday)) {
      cursor = yesterday;
    } else {
      return 0;
    }

    var streak = 0;
    while (activeDays.contains(cursor)) {
      streak++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return streak;
  }

  static BestRecord _computeBestSingleRecord(List<BestsSolveInput> solves) {
    if (solves.isEmpty) {
      return const BestRecord.missing();
    }
    int? minCs;
    BestsSolveInput? best;
    for (final solve in solves) {
      final cs = effectiveCentiseconds(solve.rawMs, solve.penalty);
      if (cs == null) {
        continue;
      }
      if (minCs == null || cs < minCs) {
        minCs = cs;
        best = solve;
      }
    }
    if (best == null || minCs == null) {
      return const BestRecord(stat: FormattedStat.dnf());
    }
    return BestRecord(
      stat: FormattedStat.value(minCs, penalty: best.penalty),
      solveId: best.id,
      achievedAt: best.createdAt,
    );
  }

  static BestRecord _computeBestMeanRecord(
    List<BestsSolveInput> solves,
    Int32List csValues, {
    required int size,
  }) {
    if (solves.length < size) {
      return const BestRecord.missing();
    }
    int minMean = -1;
    int bestStart = -1;

    for (int i = 0; i <= csValues.length - size; i++) {
      int sum = 0;
      bool hasDnf = false;
      final end = i + size;
      for (int j = i; j < end; j++) {
        final cs = csValues[j];
        if (cs < 0) {
          hasDnf = true;
          break;
        }
        sum += cs;
      }
      if (hasDnf) {
        continue;
      }
      final rounded = (sum + size ~/ 2) ~/ size;
      if (minMean < 0 || rounded < minMean) {
        minMean = rounded;
        bestStart = i;
      }
    }

    if (minMean < 0 || bestStart < 0) {
      return const BestRecord(stat: FormattedStat.dnf());
    }
    final bestWindow = List<BestWindowItem>.generate(size, (j) {
      final s = solves[bestStart + j];
      return BestWindowItem(
        solveId: s.id,
        display: formatSingle(s.rawMs, s.penalty),
        isDropped: false,
      );
    });
    return BestRecord(
      stat: FormattedStat.value(minMean),
      achievedAt: solves[bestStart + size - 1].createdAt,
      window: bestWindow,
    );
  }

  static BestRecord _computeBestAverageRecord(
    List<BestsSolveInput> solves,
    Int32List csValues, {
    required int size,
  }) {
    if (solves.length < size) {
      return const BestRecord.missing();
    }
    final trim = trimCountForAverage(size);
    if (trim == 1) {
      int minAvg = -1;
      int bestStart = -1;
      int bestDropLow = -1;
      int bestDropHigh = -1;

      for (int i = 0; i <= csValues.length - size; i++) {
        final (bestOffset, worstOffset, avgCs) =
            _evalTrimmedWindow(csValues, i, size);
        if (avgCs >= 0 && (minAvg < 0 || avgCs < minAvg)) {
          minAvg = avgCs;
          bestStart = i;
          bestDropLow = bestOffset;
          bestDropHigh = worstOffset;
        }
      }

      if (minAvg < 0 || bestStart < 0) {
        return const BestRecord(stat: FormattedStat.dnf());
      }
      final bestWindow = List<BestWindowItem>.generate(size, (j) {
        final s = solves[bestStart + j];
        return BestWindowItem(
          solveId: s.id,
          display: formatSingle(s.rawMs, s.penalty),
          isDropped: j == bestDropLow || j == bestDropHigh,
        );
      });
      return BestRecord(
        stat: FormattedStat.value(minAvg),
        achievedAt: solves[bestStart + size - 1].createdAt,
        window: bestWindow,
      );
    }

    int minAvg = -1;
    int bestStart = -1;
    final scratch = Int32List(size);

    for (int i = 0; i <= csValues.length - size; i++) {
      final avgCs = _evalMultiTrimmedWindow(csValues, i, size, trim, scratch);
      if (avgCs >= 0 && (minAvg < 0 || avgCs < minAvg)) {
        minAvg = avgCs;
        bestStart = i;
      }
    }

    if (minAvg < 0 || bestStart < 0) {
      return const BestRecord(stat: FormattedStat.dnf());
    }
    final dropped = _droppedOffsetsMultiTrim(csValues, bestStart, size, trim);
    final bestWindow = List<BestWindowItem>.generate(size, (j) {
      final s = solves[bestStart + j];
      return BestWindowItem(
        solveId: s.id,
        display: formatSingle(s.rawMs, s.penalty),
        isDropped: dropped[j],
      );
    });
    return BestRecord(
      stat: FormattedStat.value(minAvg),
      achievedAt: solves[bestStart + size - 1].createdAt,
      window: bestWindow,
    );
  }

  /// Per-event Sub-X barrier thresholds in centiseconds (FMC hidden until move-count entry exists).
  static const Map<String, List<(String, int)>> subBarrierThresholdsByEvent = {
    '333': [
      ('Sub-30', 3000),
      ('Sub-25', 2500),
      ('Sub-20', 2000),
      ('Sub-15', 1500),
      ('Sub-12', 1200),
      ('Sub-10', 1000),
      ('Sub-8', 800),
    ],
    '222': [
      ('Sub-10', 1000),
      ('Sub-7', 700),
      ('Sub-5', 500),
      ('Sub-4', 400),
      ('Sub-3', 300),
      ('Sub-2', 200),
    ],
    '444': [
      ('Sub-2:00', 12000),
      ('Sub-1:30', 9000),
      ('Sub-1:00', 6000),
      ('Sub-45', 4500),
      ('Sub-35', 3500),
      ('Sub-30', 3000),
    ],
    '555': [
      ('Sub-3:30', 21000),
      ('Sub-2:30', 15000),
      ('Sub-2:00', 12000),
      ('Sub-1:30', 9000),
      ('Sub-1:15', 7500),
      ('Sub-1:00', 6000),
    ],
    '333oh': [
      ('Sub-1:00', 6000),
      ('Sub-45', 4500),
      ('Sub-30', 3000),
      ('Sub-20', 2000),
      ('Sub-15', 1500),
      ('Sub-12', 1200),
    ],
    'pyram': [
      ('Sub-20', 2000),
      ('Sub-15', 1500),
      ('Sub-10', 1000),
      ('Sub-7', 700),
      ('Sub-5', 500),
      ('Sub-3', 300),
    ],
    'skewb': [
      ('Sub-20', 2000),
      ('Sub-15', 1500),
      ('Sub-10', 1000),
      ('Sub-7', 700),
      ('Sub-5', 500),
      ('Sub-3', 300),
    ],
    'minx': [
      ('Sub-3:00', 18000),
      ('Sub-2:00', 12000),
      ('Sub-1:30', 9000),
      ('Sub-1:15', 7500),
      ('Sub-1:00', 6000),
      ('Sub-45', 4500),
    ],
    'sq1': [
      ('Sub-1:00', 6000),
      ('Sub-45', 4500),
      ('Sub-30', 3000),
      ('Sub-20', 2000),
      ('Sub-15', 1500),
      ('Sub-10', 1000),
    ],
    'clock': [
      ('Sub-30', 3000),
      ('Sub-20', 2000),
      ('Sub-15', 1500),
      ('Sub-10', 1000),
      ('Sub-7', 700),
      ('Sub-5', 500),
    ],
    '666': [
      ('Sub-6:00', 36000),
      ('Sub-4:30', 27000),
      ('Sub-3:30', 21000),
      ('Sub-2:45', 16500),
      ('Sub-2:15', 13500),
      ('Sub-1:45', 10500),
    ],
    '777': [
      ('Sub-9:00', 54000),
      ('Sub-7:00', 42000),
      ('Sub-5:30', 33000),
      ('Sub-4:30', 27000),
      ('Sub-3:45', 22500),
      ('Sub-3:00', 18000),
    ],
    '333bf': [
      ('Sub-5:00', 30000),
      ('Sub-3:00', 18000),
      ('Sub-2:00', 12000),
      ('Sub-1:00', 6000),
      ('Sub-45', 4500),
      ('Sub-30', 3000),
    ],
    '444bf': [
      ('Sub-15:00', 90000),
      ('Sub-10:00', 60000),
      ('Sub-7:00', 42000),
      ('Sub-5:00', 30000),
      ('Sub-3:30', 21000),
      ('Sub-2:30', 15000),
    ],
    '555bf': [
      ('Sub-30:00', 180000),
      ('Sub-20:00', 120000),
      ('Sub-15:00', 90000),
      ('Sub-10:00', 60000),
      ('Sub-7:00', 42000),
      ('Sub-5:00', 30000),
    ],
    '333fm': [],
  };

  /// Returns configured Sub-X barriers for [eventId] (`333fm` intentionally empty).
  static List<(String, int)> subBarriersForEvent(String eventId) {
    return subBarrierThresholdsByEvent[eventId] ??
        subBarrierThresholdsByEvent['333']!;
  }

  /// Computes all records, PB progression, distribution buckets, Sub-X barriers,
  /// and consistency metrics from chronological non-deleted [solvesChronological].
  static BestsReport computeBestsReport(
    List<BestsSolveInput> solvesChronological, {
    String event = '333',
  }) {
    final csValues = _bestsToCentisecondsArray(solvesChronological);
    final bestSingle = _computeBestSingleRecord(solvesChronological);
    final bestMo3 =
        _computeBestMeanRecord(solvesChronological, csValues, size: 3);
    final bestAo5 =
        _computeBestAverageRecord(solvesChronological, csValues, size: 5);
    final bestAo12 =
        _computeBestAverageRecord(solvesChronological, csValues, size: 12);
    final bestAo50 =
        _computeBestAverageRecord(solvesChronological, csValues, size: 50);
    final bestAo100 =
        _computeBestAverageRecord(solvesChronological, csValues, size: 100);

    // PB Single progression
    final pbEntries = <PbHistoryEntry>[];
    int? runningBestCs;
    for (final solve in solvesChronological) {
      final cs = effectiveCentiseconds(solve.rawMs, solve.penalty);
      if (cs == null) {
        continue;
      }
      if (runningBestCs == null || cs < runningBestCs) {
        final delta = runningBestCs == null ? null : cs - runningBestCs;
        runningBestCs = cs;
        pbEntries.add(
          PbHistoryEntry(
            solveId: solve.id,
            centiseconds: cs,
            deltaCs: delta,
            achievedAt: solve.createdAt,
            penalty: solve.penalty,
          ),
        );
      }
    }
    final pbNewestFirst = pbEntries.reversed.toList();

    // Consistency, volume, longest streak, best day
    int okCount = 0;
    int plus2Count = 0;
    int dnfCount = 0;
    int totalMs = 0;
    final numericCs = <int>[];
    final countsByDay = <DateTime, int>{};

    for (final solve in solvesChronological) {
      switch (solve.penalty) {
        case SolvePenalty.none:
          okCount++;
        case SolvePenalty.plus2:
          plus2Count++;
        case SolvePenalty.dnf:
          dnfCount++;
      }
      totalMs += solve.rawMs < 0 ? 0 : solve.rawMs;
      final cs = effectiveCentiseconds(solve.rawMs, solve.penalty);
      if (cs != null) {
        numericCs.add(cs);
      }
      final local = solve.createdAt.toLocal();
      final dayKey = DateTime(local.year, local.month, local.day);
      countsByDay[dayKey] = (countsByDay[dayKey] ?? 0) + 1;
    }

    int? stdDevCs;
    if (numericCs.length >= 2) {
      final mean = numericCs.reduce((a, b) => a + b) / numericCs.length;
      final variance = numericCs
              .map((v) => (v - mean) * (v - mean))
              .reduce((a, b) => a + b) /
          numericCs.length;
      stdDevCs = math.sqrt(variance).round();
    }

    final sortedDays = countsByDay.keys.toList()..sort();
    int longestStreak = 0;
    int run = 0;
    DateTime? prevDay;
    DateTime? mostDay;
    int mostCount = 0;

    for (final day in sortedDays) {
      final count = countsByDay[day]!;
      if (count > mostCount) {
        mostCount = count;
        mostDay = day;
      }
      if (prevDay != null &&
          DateTime(prevDay.year, prevDay.month, prevDay.day + 1) == day) {
        run++;
      } else {
        run = 1;
      }
      if (run > longestStreak) {
        longestStreak = run;
      }
      prevDay = day;
    }

    // Time distribution buckets (auto-scaled around actual pace)
    final distribution = _buildDistributionBuckets(numericCs);

    // Sub-X barrier strip (per-event; empty for FMC)
    final thresholds = subBarriersForEvent(event);
    final bestSingleCs = bestSingle.stat.centiseconds;
    final bestAo5Cs = bestAo5.stat.centiseconds;
    final subBarriers = thresholds
        .map(
          (t) => SubBarrier(
            label: t.$1,
            thresholdCs: t.$2,
            singleBroken: bestSingleCs != null && bestSingleCs < t.$2,
            ao5Broken: bestAo5Cs != null && bestAo5Cs < t.$2,
          ),
        )
        .toList();

    return BestsReport(
      bestSingle: bestSingle,
      bestMo3: bestMo3,
      bestAo5: bestAo5,
      bestAo12: bestAo12,
      bestAo50: bestAo50,
      bestAo100: bestAo100,
      pbProgressionNewestFirst: pbNewestFirst,
      distribution: distribution,
      subBarriers: subBarriers,
      consistency: ConsistencyStats(
        stdDevCs: stdDevCs,
        okCount: okCount,
        plus2Count: plus2Count,
        dnfCount: dnfCount,
        longestStreakDays: longestStreak,
        totalSolvingMs: totalMs,
        mostSolvesInDay: mostCount,
        mostSolvesDay: mostDay,
      ),
    );
  }

  static List<TimeBucket> _buildDistributionBuckets(List<int> numericCs) {
    if (numericCs.isEmpty) {
      return const [];
    }
    final sorted = List<int>.from(numericCs)..sort();
    final minSec = sorted.first ~/ 100;
    final maxSec = (sorted.last + 99) ~/ 100;

    if (maxSec <= minSec + 1) {
      return [
        TimeBucket(
          label: '$minSec–${minSec + 2}s',
          count: sorted.length,
          fraction: 1.0,
          isFastest: true,
        ),
      ];
    }

    // Clamp outlier upper tail using p90 so a single bad solve doesn't crush all bars.
    final p90Sec = ((sorted[(sorted.length * 0.9).floor().clamp(0, sorted.length - 1)]) + 99) ~/ 100;
    final effectiveMax = math.max(minSec + 4, math.min(maxSec, p90Sec + 2));
    final span = effectiveMax - minSec;
    final step = span <= 5
        ? 1
        : (span <= 10
            ? 2
            : (span <= 20
                ? 4
                : (span <= 35 ? 5 : 10)));

    final edges = <int>[];
    final start = (minSec ~/ step) * step;
    for (int i = 1; i <= 4; i++) {
      edges.add(start + i * step);
    }

    final counts = List<int>.filled(5, 0);
    for (final cs in sorted) {
      final sec = cs / 100.0;
      if (sec < edges[0]) {
        counts[0]++;
      } else if (sec < edges[1]) {
        counts[1]++;
      } else if (sec < edges[2]) {
        counts[2]++;
      } else if (sec < edges[3]) {
        counts[3]++;
      } else {
        counts[4]++;
      }
    }

    final labels = [
      '< ${edges[0]}s',
      '${edges[0]}–${edges[1]}s',
      '${edges[1]}–${edges[2]}s',
      '${edges[2]}–${edges[3]}s',
      '${edges[3]}s+',
    ];

    final maxCount = counts.reduce((a, b) => a > b ? a : b);
    final firstNonEmpty = counts.indexWhere((c) => c > 0);
    final buckets = <TimeBucket>[];
    for (int i = 0; i < 5; i++) {
      if (counts[i] == 0) {
        continue;
      }
      buckets.add(
        TimeBucket(
          label: labels[i],
          count: counts[i],
          fraction: maxCount == 0 ? 0 : counts[i] / maxCount,
          isFastest: i == firstNonEmpty,
        ),
      );
    }
    return buckets;
  }

  /// Evaluates `[start, start + size)` in [csValues] with zero heap allocations.
  /// Returns `(bestOffset, worstOffset, avgCs)` where `avgCs == -1` indicates DNF.
  static (int, int, int) _evalTrimmedWindow(
    Int32List csValues,
    int start,
    int size,
  ) {
    int bestOffset = 0;
    int bestVal = csValues[start];
    int dnfCount = bestVal < 0 ? 1 : 0;

    for (int j = 1; j < size; j++) {
      final v = csValues[start + j];
      if (v < 0) {
        dnfCount++;
        if (dnfCount >= 2) {
          return (0, 1, -1);
        }
      } else if (bestVal < 0 || v < bestVal) {
        bestVal = v;
        bestOffset = j;
      }
    }

    int worstOffset = bestOffset == 0 ? 1 : 0;
    int worstVal = csValues[start + worstOffset];
    bool worstIsDnf = worstVal < 0;

    int sum = 0;
    int count = 0;
    for (int j = 0; j < size; j++) {
      final v = csValues[start + j];
      if (j != bestOffset) {
        if (v < 0) {
          if (!worstIsDnf) {
            worstOffset = j;
            worstVal = -1;
            worstIsDnf = true;
          }
        } else if (!worstIsDnf && (worstVal < 0 || v > worstVal)) {
          worstOffset = j;
          worstVal = v;
        }
      }
      if (v >= 0) {
        sum += v;
        count++;
      }
    }

    // Remove the two dropped slots mathematically (matches reference order).
    final bestDropped = csValues[start + bestOffset];
    if (bestDropped >= 0) {
      sum -= bestDropped;
      count--;
    }
    final worstDropped = csValues[start + worstOffset];
    if (worstDropped >= 0) {
      sum -= worstDropped;
      count--;
    }

    if (dnfCount >= 2 || count == 0) {
      return (bestOffset, worstOffset, -1);
    }

    return (bestOffset, worstOffset, (sum + count ~/ 2) ~/ count);
  }

  /// Evaluates `[start, start + size)` trimming [trim] solves from each end
  /// (common timer convention: 3 for Ao50, 5 for Ao100). Returns `-1` for DNF
  /// when more than [trim] solves are DNF. Uses [scratch] with zero heap
  /// allocations per window.
  static int _evalMultiTrimmedWindow(
    Int32List csValues,
    int start,
    int size,
    int trim,
    Int32List scratch,
  ) {
    int dnfCount = 0;
    int numericCount = 0;
    final end = start + size;
    for (int i = start; i < end; i++) {
      final v = csValues[i];
      if (v < 0) {
        dnfCount++;
        if (dnfCount > trim) {
          return -1;
        }
      } else {
        scratch[numericCount++] = v;
      }
    }

    // In-place Shell sort over [0, numericCount) — zero allocations.
    for (int gap = numericCount ~/ 2; gap > 0; gap ~/= 2) {
      for (int i = gap; i < numericCount; i++) {
        final temp = scratch[i];
        int j = i;
        while (j >= gap && scratch[j - gap] > temp) {
          scratch[j] = scratch[j - gap];
          j -= gap;
        }
        scratch[j] = temp;
      }
    }

    final keepEnd = numericCount - (trim - dnfCount);
    final keepCount = keepEnd - trim;
    if (keepCount <= 0) {
      return -1;
    }
    int sum = 0;
    for (int k = trim; k < keepEnd; k++) {
      sum += scratch[k];
    }
    return (sum + keepCount ~/ 2) ~/ keepCount;
  }

  /// Marks the [trim] fastest and [trim] slowest (DNFs treated as slowest)
  /// offsets inside `[start, start + size)`.
  static List<bool> _droppedOffsetsMultiTrim(
    Int32List csValues,
    int start,
    int size,
    int trim,
  ) {
    final indices = List<int>.generate(size, (i) => i);
    indices.sort((a, b) {
      final va = csValues[start + a];
      final vb = csValues[start + b];
      if (va < 0 && vb < 0) {
        return a.compareTo(b);
      }
      if (va < 0) {
        return 1;
      }
      if (vb < 0) {
        return -1;
      }
      final cmp = va.compareTo(vb);
      return cmp != 0 ? cmp : a.compareTo(b);
    });
    final dropped = List<bool>.filled(size, false);
    for (int i = 0; i < trim && i < size; i++) {
      dropped[indices[i]] = true;
      dropped[indices[size - 1 - i]] = true;
    }
    return dropped;
  }

  static FormattedStat _computeBestAverageFromCs(
    Int32List csValues, {
    required int size,
  }) {
    if (csValues.length < size) {
      return const FormattedStat.missing();
    }

    int minAvg = -1;
    for (int i = 0; i <= csValues.length - size; i++) {
      final (_, _, avgCs) = _evalTrimmedWindow(csValues, i, size);
      if (avgCs >= 0 && (minAvg < 0 || avgCs < minAvg)) {
        minAvg = avgCs;
      }
    }

    if (minAvg < 0) {
      return const FormattedStat.dnf();
    }
    return FormattedStat.value(minAvg);
  }

  static (int, int) _dropIndices(List<int?> values) {
    int bestIndex = 0;
    int? bestVal = values[0];

    for (int i = 1; i < values.length; i++) {
      final val = values[i];
      if (val != null && (bestVal == null || val < bestVal)) {
        bestVal = val;
        bestIndex = i;
      }
    }

    int worstIndex = bestIndex == 0 ? 1 : 0;
    int? worstVal = values[worstIndex];
    bool worstIsDnf = worstVal == null;

    for (int i = 0; i < values.length; i++) {
      if (i == bestIndex) {
        continue;
      }
      final val = values[i];
      if (val == null) {
        if (!worstIsDnf) {
          worstIndex = i;
          worstVal = null;
          worstIsDnf = true;
        }
      } else if (!worstIsDnf && (worstVal == null || val > worstVal)) {
        worstIndex = i;
        worstVal = val;
      }
    }

    return (bestIndex, worstIndex);
  }

  static FormattedStat _computeWindowStatFromValues(
    List<int?> values,
    int bestIndex,
    int worstIndex,
  ) {
    int dnfCount = 0;
    int sum = 0;
    int count = 0;

    for (int i = 0; i < values.length; i++) {
      final val = values[i];
      if (val == null) {
        dnfCount++;
      }
      if (i == bestIndex || i == worstIndex) {
        continue;
      }
      if (val != null) {
        sum += val;
        count++;
      }
    }

    if (dnfCount >= 2 || count == 0) {
      return const FormattedStat.dnf();
    }

    final roundedCs = (sum + count ~/ 2) ~/ count;
    return FormattedStat.value(roundedCs);
  }
}
