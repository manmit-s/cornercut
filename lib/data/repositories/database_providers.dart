import 'package:cornercut/core/models/wca_event.dart';
import 'package:cornercut/core/utils/stats_calculator.dart';
import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/models/app_settings.dart';
import 'package:cornercut/data/models/profile.dart';
import 'package:cornercut/data/models/solve.dart';
import 'package:cornercut/data/repositories/alg_repository.dart';
import 'package:cornercut/data/repositories/profile_repository.dart';
import 'package:cornercut/data/repositories/settings_repository.dart';
import 'package:cornercut/data/repositories/solve_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Singleton Drift database provider, closed automatically when the container disposes.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final solveRepositoryProvider = Provider<SolveRepository>((ref) {
  return SolveRepository(ref.watch(appDatabaseProvider));
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(ref.watch(appDatabaseProvider));
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(appDatabaseProvider));
});

final algRepositoryProvider = Provider<AlgRepository>((ref) {
  return AlgRepository(ref.watch(appDatabaseProvider));
});

final settingsStreamProvider = StreamProvider<AppSettings>((ref) {
  return ref.watch(settingsRepositoryProvider).watchSettings();
});

/// Currently selected WCA puzzle event, persisted in [Settings.activeEvent].
final activeEventProvider = Provider<WcaEvent>((ref) {
  final settings = ref.watch(settingsStreamProvider).value;
  return WcaEvent.fromId(settings?.activeEvent);
});

/// Puzzle event whose PB is featured on Home ("Ready to chase …?").
final focusEventProvider = Provider<WcaEvent>((ref) {
  final settings = ref.watch(settingsStreamProvider).value;
  return WcaEvent.fromId(settings?.focusEvent);
});

/// Active (non-deleted) solves scoped strictly to [activeEventProvider].
final activeSolvesStreamProvider = StreamProvider<List<Solve>>((ref) {
  final event = ref.watch(activeEventProvider);
  return ref.watch(solveRepositoryProvider).watchActiveSolves(event: event.id);
});

/// Cached [StatsSummary] for [activeSolvesStreamProvider], recomputed only when
/// the active solve list updates (not on every timer tick or widget rebuild).
final activeStatsSummaryProvider = Provider<StatsSummary>((ref) {
  final solvesNewestFirst =
      ref.watch(activeSolvesStreamProvider).value ?? const <Solve>[];
  return StatsCalculator.computeSummary(
    solvesNewestFirst.reversed.map((s) => s.toStatSolve()).toList(),
  );
});

/// Active (non-deleted) solves across **all** events (used for Home Daily Focus & Streak).
final allActiveSolvesStreamProvider = StreamProvider<List<Solve>>((ref) {
  return ref.watch(solveRepositoryProvider).watchAllActiveSolves();
});

/// Live count of active solves per WCA event ID.
final eventCountsStreamProvider = StreamProvider<Map<String, int>>((ref) {
  return ref.watch(solveRepositoryProvider).watchEventCounts();
});

final profileStreamProvider = StreamProvider<Profile>((ref) {
  return ref.watch(profileRepositoryProvider).watchProfile();
});
