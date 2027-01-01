import 'package:cornercut/core/utils/stats_calculator.dart';
import 'package:cornercut/data/models/solve.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Derived snapshot rendered by [BestsScreen].
class BestsViewData {
  final BestsReport report;
  final int totalSolves;

  const BestsViewData({
    required this.report,
    required this.totalSolves,
  });
}

final bestsViewDataProvider = Provider<BestsViewData>((ref) {
  final activeEvent = ref.watch(activeEventProvider);
  final solvesNewestFirst =
      ref.watch(activeSolvesStreamProvider).value ?? const <Solve>[];
  final chronological = solvesNewestFirst.reversed
      .map(
        (s) => BestsSolveInput(
          id: s.id,
          rawMs: s.rawMs,
          penalty: s.penalty,
          createdAt: s.createdAt,
        ),
      )
      .toList();

  return BestsViewData(
    report: StatsCalculator.computeBestsReport(
      chronological,
      event: activeEvent.id,
    ),
    totalSolves: solvesNewestFirst.length,
  );
});
