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
  final CurrentAverageResult currentAo5;
  final CurrentAverageResult currentAo12;
  final FormattedStat bestAo5;
  final FormattedStat bestAo12;

  const StatsSummary({
    required this.bestSingle,
    required this.currentAo5,
    required this.currentAo12,
    required this.bestAo5,
    required this.bestAo12,
  });
}

/// Pure-Dart integer-centisecond calculator for WCA-style singles and trimmed averages.
class StatsCalculator {
  const StatsCalculator._();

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

  /// Computes best single, current Ao5/Ao12, and best Ao5/Ao12 from [solvesChronological].
  static StatsSummary computeSummary(List<StatSolve> solvesChronological) {
    final bestSingle = _computeBestSingle(solvesChronological);
    final currentAo5 = computeAverage(solvesChronological, size: 5);
    final currentAo12 = computeAverage(solvesChronological, size: 12);
    final bestAo5 = _computeBestAverage(solvesChronological, size: 5);
    final bestAo12 = _computeBestAverage(solvesChronological, size: 12);

    return StatsSummary(
      bestSingle: bestSingle,
      currentAo5: currentAo5,
      currentAo12: currentAo12,
      bestAo5: bestAo5,
      bestAo12: bestAo12,
    );
  }

  static FormattedStat _computeBestSingle(List<StatSolve> solves) {
    if (solves.isEmpty) {
      return const FormattedStat.missing();
    }

    int? minCs;
    SolvePenalty? bestPenalty;

    for (final solve in solves) {
      final cs = effectiveCentiseconds(solve.rawMs, solve.penalty);
      if (cs == null) {
        continue;
      }
      if (minCs == null || cs < minCs) {
        minCs = cs;
        bestPenalty = solve.penalty;
      }
    }

    if (minCs == null) {
      return const FormattedStat.dnf();
    }
    return FormattedStat.value(minCs, penalty: bestPenalty);
  }

  static FormattedStat _computeBestAverage(
    List<StatSolve> solves, {
    required int size,
  }) {
    if (solves.length < size) {
      return const FormattedStat.missing();
    }

    int? minAvg;
    for (int i = 0; i <= solves.length - size; i++) {
      final stat = _computeWindowStat(solves.sublist(i, i + size));
      if (!stat.isDnf && stat.centiseconds != null) {
        if (minAvg == null || stat.centiseconds! < minAvg) {
          minAvg = stat.centiseconds;
        }
      }
    }

    if (minAvg == null) {
      return const FormattedStat.dnf();
    }
    return FormattedStat.value(minAvg);
  }

  static FormattedStat _computeWindowStat(List<StatSolve> window) {
    final values = List<int?>.generate(
      window.length,
      (i) => effectiveCentiseconds(window[i].rawMs, window[i].penalty),
    );
    final (bestIndex, worstIndex) = _dropIndices(values);
    return _computeWindowStatFromValues(values, bestIndex, worstIndex);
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
