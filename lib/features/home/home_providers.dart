import 'package:chronospin/core/utils/stats_calculator.dart';
import 'package:chronospin/data/models/profile.dart';
import 'package:chronospin/data/models/solve.dart';
import 'package:chronospin/data/repositories/database_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Clock function for relative timestamps and streak calculation (overridable in tests).
final homeNowProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Derived snapshot rendered by [HomeScreen].
class HomeViewData {
  final Profile profile;
  final StatsSummary summary;
  final int streakDays;
  final List<Solve> recentSolves;
  final int totalSolves;

  const HomeViewData({
    required this.profile,
    required this.summary,
    required this.streakDays,
    required this.recentSolves,
    required this.totalSolves,
  });
}

final homeViewDataProvider = Provider<HomeViewData>((ref) {
  final solvesNewestFirst =
      ref.watch(activeSolvesStreamProvider).value ?? const <Solve>[];
  final profile = ref.watch(profileStreamProvider).value ??
      const Profile(id: 'default', displayName: 'Cuber');
  final now = ref.watch(homeNowProvider)();

  final chronological = solvesNewestFirst.reversed.toList();
  final summary = StatsCalculator.computeSummary(
    chronological.map((s) => s.toStatSolve()).toList(),
  );
  final streakDays = StatsCalculator.computeStreakDays(
    chronological.map((s) => s.toStreakSolve()).toList(),
    now: now,
  );

  return HomeViewData(
    profile: profile,
    summary: summary,
    streakDays: streakDays,
    recentSolves: solvesNewestFirst.take(5).toList(),
    totalSolves: solvesNewestFirst.length,
  );
});
