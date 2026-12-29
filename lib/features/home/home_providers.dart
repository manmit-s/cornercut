import 'package:cornercut/core/models/wca_event.dart';
import 'package:cornercut/core/utils/stats_calculator.dart';
import 'package:cornercut/data/models/profile.dart';
import 'package:cornercut/data/models/solve.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Clock function for daily goal and streak calculation (overridable in tests).
final homeNowProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Default daily solve target shown in the Daily Focus card on Home.
const int kDailySolveGoal = 25;

/// Derived snapshot rendered by [HomeScreen].
class HomeViewData {
  final Profile profile;
  final WcaEvent focusEvent;
  final StatsSummary summary;
  final int streakDays;
  final List<Solve> recentSolves;
  final int totalSolves;
  final int todaySolves;
  final int dailyGoal;

  const HomeViewData({
    required this.profile,
    this.focusEvent = WcaEvent.three33,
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
  final allSolvesNewestFirst =
      ref.watch(allActiveSolvesStreamProvider).value ?? const <Solve>[];
  final focusEvent = ref.watch(focusEventProvider);
  final profile = ref.watch(profileStreamProvider).value ??
      const Profile(id: 'default', displayName: 'Cuber');
  final now = ref.watch(homeNowProvider)();

  // Streak and Daily Focus stay unified across ALL WCA events.
  final allChronological = allSolvesNewestFirst.reversed.toList();
  final streakDays = StatsCalculator.computeStreakDays(
    allChronological.map((s) => s.toStreakSolve()).toList(),
    now: now,
  );
  final todaySolves = allSolvesNewestFirst
      .where((s) => _isSameLocalDay(s.createdAt, now))
      .length;

  // Featured PB on Home ("Ready to chase …?") is scoped strictly to focusEvent.
  final focusChronological =
      allChronological.where((s) => s.event == focusEvent.id).toList();
  final summary = StatsCalculator.computeSummary(
    focusChronological.map((s) => s.toStatSolve()).toList(),
  );

  return HomeViewData(
    profile: profile,
    focusEvent: focusEvent,
    summary: summary,
    streakDays: streakDays,
    recentSolves: allSolvesNewestFirst.take(5).toList(),
    totalSolves: allSolvesNewestFirst.length,
    todaySolves: todaySolves,
  );
});
