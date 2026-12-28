import 'package:chronospin/core/utils/stats_calculator.dart';
import 'package:chronospin/data/models/profile.dart';
import 'package:chronospin/data/models/solve.dart';
import 'package:chronospin/data/repositories/database_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Clock function for daily goal and streak calculation (overridable in tests).
final homeNowProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Default daily solve target shown in the Daily Focus card on Home.
const int kDailySolveGoal = 25;

/// Derived snapshot rendered by [HomeScreen].
class HomeViewData {
  final Profile profile;
  final StatsSummary summary;
  final int streakDays;
  final List<Solve> recentSolves;
  final int totalSolves;
  final int todaySolves;
  final int dailyGoal;

  const HomeViewData({
    required this.profile,
    required this.summary,
    required this.streakDays,
    required this.recentSolves,
    required this.totalSolves,
    required this.todaySolves,
    this.dailyGoal = kDailySolveGoal,
  });
}

bool _isSameLocalDay(DateTime a, DateTime b) {
  final al = a.toLocal();
  final bl = b.toLocal();
  return al.year == bl.year && al.month == bl.month && al.day == bl.day;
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
  final todaySolves = solvesNewestFirst
      .where((s) => _isSameLocalDay(s.createdAt, now))
      .length;

  return HomeViewData(
    profile: profile,
    summary: summary,
    streakDays: streakDays,
    recentSolves: solvesNewestFirst.take(5).toList(),
    totalSolves: solvesNewestFirst.length,
    todaySolves: todaySolves,
  );
});
