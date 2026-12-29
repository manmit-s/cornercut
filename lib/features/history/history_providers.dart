import 'package:cornercut/core/utils/stats_calculator.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/data/models/solve.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Parses a user-entered time cutoff in seconds (`12.5`) or `m:ss(.xx)`
/// (`1:05.50`) into positive integer milliseconds up to 1 hour, or `null`
/// if invalid / non-finite (`NaN`, `Infinity`, negative, zero, `>= 60` s part).
int? parseTimeFilterMs(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return null;
  }

  double totalSeconds;
  if (trimmed.contains(':')) {
    final parts = trimmed.split(':');
    if (parts.length != 2) {
      return null;
    }
    final minutes = int.tryParse(parts[0]);
    final seconds = double.tryParse(parts[1]);
    if (minutes == null ||
        minutes < 0 ||
        seconds == null ||
        !seconds.isFinite ||
        seconds < 0 ||
        seconds >= 60) {
      return null;
    }
    totalSeconds = minutes * 60 + seconds;
  } else {
    final seconds = double.tryParse(trimmed);
    if (seconds == null || !seconds.isFinite) {
      return null;
    }
    totalSeconds = seconds;
  }

  if (!totalSeconds.isFinite || totalSeconds <= 0 || totalSeconds > 3600) {
    return null;
  }
  return (totalSeconds * 1000).round();
}

/// Filter chips available on [HistoryScreen].
enum HistoryFilter {
  all,
  pb,
  plus2,
  dnf,
  commented,
}

/// Comparison operator for numeric time filtering (`< X` or `> X`).
enum HistoryTimeOperator {
  lessThan,
  greaterThan,
}

/// Sort options for [HistoryScreen].
enum HistorySort {
  newest,
  fastest,
}

/// Display layouts for [HistoryScreen].
enum HistoryViewMode {
  grid,
  list,
}

/// A single local-day group of solves with its daily summary.
class HistoryDaySection {
  final String label;
  final List<Solve> solves;
  final FormattedStat mean;

  const HistoryDaySection({
    required this.label,
    required this.solves,
    required this.mean,
  });
}

/// Immutable filter/search/sort state for [HistoryScreen].
class HistoryFilterState {
  final String query;
  final HistoryFilter filter;
  final HistoryTimeOperator timeOperator;
  final int? timeThresholdMs;
  final HistorySort sort;
  final HistoryViewMode viewMode;

  const HistoryFilterState({
    this.query = '',
    this.filter = HistoryFilter.all,
    this.timeOperator = HistoryTimeOperator.lessThan,
    this.timeThresholdMs,
    this.sort = HistorySort.newest,
    this.viewMode = HistoryViewMode.grid,
  });

  bool get hasTimeFilter => timeThresholdMs != null;

  bool get hasActiveFilter =>
      query.trim().isNotEmpty ||
      filter != HistoryFilter.all ||
      timeThresholdMs != null;

  /// Formatted pill label such as `< 12.00` or `> 15.50`.
  String? get timeFilterLabel {
    final ms = timeThresholdMs;
    if (ms == null) {
      return null;
    }
    final op = timeOperator == HistoryTimeOperator.lessThan ? '<' : '>';
    final cs = ms ~/ 10;
    return '$op ${formatCentiseconds(cs)}';
  }

  HistoryFilterState copyWith({
    String? query,
    HistoryFilter? filter,
    HistoryTimeOperator? timeOperator,
    int? timeThresholdMs,
    bool clearTimeThreshold = false,
    HistorySort? sort,
    HistoryViewMode? viewMode,
  }) {
    return HistoryFilterState(
      query: query ?? this.query,
      filter: filter ?? this.filter,
      timeOperator: timeOperator ?? this.timeOperator,
      timeThresholdMs: clearTimeThreshold
          ? null
          : (timeThresholdMs ?? this.timeThresholdMs),
      sort: sort ?? this.sort,
      viewMode: viewMode ?? this.viewMode,
    );
  }
}

class HistoryFilterController extends Notifier<HistoryFilterState> {
  @override
  HistoryFilterState build() => const HistoryFilterState();

  void setQuery(String query) {
    state = state.copyWith(query: query);
  }

  void setFilter(HistoryFilter filter) {
    state = state.copyWith(filter: filter);
  }

  void setTimeFilter({
    required HistoryTimeOperator operator,
    required int? thresholdMs,
  }) {
    state = state.copyWith(
      timeOperator: operator,
      timeThresholdMs: thresholdMs,
      clearTimeThreshold: thresholdMs == null,
    );
  }

  void clearTimeFilter() {
    state = state.copyWith(clearTimeThreshold: true);
  }

  void toggleSort() {
    state = state.copyWith(
      sort: state.sort == HistorySort.newest
          ? HistorySort.fastest
          : HistorySort.newest,
    );
  }

  void toggleViewMode() {
    state = state.copyWith(
      viewMode: state.viewMode == HistoryViewMode.grid
          ? HistoryViewMode.list
          : HistoryViewMode.grid,
    );
  }

  void clearFilters() {
    state = state.copyWith(
      query: '',
      filter: HistoryFilter.all,
      clearTimeThreshold: true,
    );
  }
}

final historyFilterProvider =
    NotifierProvider.autoDispose<HistoryFilterController, HistoryFilterState>(
  HistoryFilterController.new,
);

/// Derived data snapshot rendered by [HistoryScreen].
class HistoryViewData {
  final int totalSolves;
  final List<Solve> filteredSolves;
  final List<HistoryDaySection> daySections;
  final StatsSummary allSummary;
  final StatsSummary filteredSummary;
  final int? bestSingleCs;
  final List<Solve> trendSolvesChronological;
  final HistoryFilterState filterState;

  const HistoryViewData({
    required this.totalSolves,
    required this.filteredSolves,
    required this.daySections,
    required this.allSummary,
    required this.filteredSummary,
    required this.bestSingleCs,
    required this.trendSolvesChronological,
    required this.filterState,
  });
}

String _dayHeaderLabel(DateTime localDay, DateTime today) {
  final yesterday = DateTime(today.year, today.month, today.day - 1);
  if (localDay == today) {
    return 'TODAY';
  }
  if (localDay == yesterday) {
    return 'YESTERDAY';
  }
  if (localDay.year == today.year) {
    return DateFormat('EEE, d MMM').format(localDay).toUpperCase();
  }
  return DateFormat('d MMM yyyy').format(localDay).toUpperCase();
}

final historyViewDataProvider = Provider.autoDispose<HistoryViewData>((ref) {
  final solvesNewestFirst =
      ref.watch(activeSolvesStreamProvider).value ?? const <Solve>[];
  final filterState = ref.watch(historyFilterProvider);

  final allChronological = solvesNewestFirst.reversed.toList();
  final allSummary = StatsCalculator.computeSummary(
    allChronological.map((s) => s.toStatSolve()).toList(),
  );
  final bestSingleCs = allSummary.bestSingle.centiseconds;

  final normalizedQuery = filterState.query.trim().toLowerCase();
  final thresholdCs = filterState.timeThresholdMs == null
      ? null
      : filterState.timeThresholdMs! ~/ 10;

  bool matchesFilter(Solve solve) {
    if (normalizedQuery.isNotEmpty) {
      final commentMatch =
          solve.comment?.toLowerCase().contains(normalizedQuery) ?? false;
      final scrambleMatch =
          solve.scramble.toLowerCase().contains(normalizedQuery);
      if (!commentMatch && !scrambleMatch) {
        return false;
      }
    }

    if (thresholdCs != null) {
      final solveCs = effectiveCentiseconds(solve.rawMs, solve.penalty);
      if (solveCs == null) {
        return false;
      }
      final ok = filterState.timeOperator == HistoryTimeOperator.lessThan
          ? solveCs < thresholdCs
          : solveCs > thresholdCs;
      if (!ok) {
        return false;
      }
    }

    return switch (filterState.filter) {
      HistoryFilter.all => true,
      HistoryFilter.pb => bestSingleCs != null &&
          effectiveCentiseconds(solve.rawMs, solve.penalty) == bestSingleCs,
      HistoryFilter.plus2 => solve.penalty == SolvePenalty.plus2,
      HistoryFilter.dnf => solve.penalty == SolvePenalty.dnf,
      HistoryFilter.commented =>
        solve.comment != null && solve.comment!.trim().isNotEmpty,
    };
  }

  final filtered = solvesNewestFirst.where(matchesFilter).toList();

  if (filterState.sort == HistorySort.fastest) {
    filtered.sort((a, b) {
      final aCs = effectiveCentiseconds(a.rawMs, a.penalty);
      final bCs = effectiveCentiseconds(b.rawMs, b.penalty);
      if (aCs == null && bCs == null) {
        return b.createdAt.compareTo(a.createdAt);
      }
      if (aCs == null) {
        return 1;
      }
      if (bCs == null) {
        return -1;
      }
      final cmp = aCs.compareTo(bCs);
      return cmp != 0 ? cmp : b.createdAt.compareTo(a.createdAt);
    });
  }

  final filteredChronological = filterState.sort == HistorySort.newest
      ? filtered.reversed.toList()
      : (List<Solve>.from(filtered)
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt)));

  final filteredSummary = StatsCalculator.computeSummary(
    filteredChronological.map((s) => s.toStatSolve()).toList(),
  );

  // Build day sections when browsing newest-first.
  final daySections = <HistoryDaySection>[];
  if (filterState.sort == HistorySort.newest) {
    final nowLocal = DateTime.now().toLocal();
    final today = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
    final grouped = <DateTime, List<Solve>>{};
    for (final solve in filtered) {
      final local = solve.createdAt.toLocal();
      final dayKey = DateTime(local.year, local.month, local.day);
      grouped.putIfAbsent(dayKey, () => <Solve>[]).add(solve);
    }
    for (final entry in grouped.entries) {
      final mean = StatsCalculator.computeSessionMean(
        entry.value.map((s) => s.toStatSolve()).toList(),
      );
      daySections.add(
        HistoryDaySection(
          label: _dayHeaderLabel(entry.key, today),
          solves: entry.value,
          mean: mean,
        ),
      );
    }
  }

  // Last 30 filtered solves chronologically for the live trend sparkline.
  final trendSolves = filteredChronological.length > 30
      ? filteredChronological.sublist(filteredChronological.length - 30)
      : filteredChronological;

  return HistoryViewData(
    totalSolves: solvesNewestFirst.length,
    filteredSolves: filtered,
    daySections: daySections,
    allSummary: allSummary,
    filteredSummary: filteredSummary,
    bestSingleCs: bestSingleCs,
    trendSolvesChronological: trendSolves,
    filterState: filterState,
  );
});
