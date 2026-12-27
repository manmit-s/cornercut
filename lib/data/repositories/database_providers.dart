import 'package:chronospin/data/database/app_database.dart';
import 'package:chronospin/data/models/app_settings.dart';
import 'package:chronospin/data/models/profile.dart';
import 'package:chronospin/data/models/solve.dart';
import 'package:chronospin/data/repositories/profile_repository.dart';
import 'package:chronospin/data/repositories/settings_repository.dart';
import 'package:chronospin/data/repositories/solve_repository.dart';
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

final activeSolvesStreamProvider = StreamProvider<List<Solve>>((ref) {
  return ref.watch(solveRepositoryProvider).watchActiveSolves();
});

final profileStreamProvider = StreamProvider<Profile>((ref) {
  return ref.watch(profileRepositoryProvider).watchProfile();
});

final settingsStreamProvider = StreamProvider<AppSettings>((ref) {
  return ref.watch(settingsRepositoryProvider).watchSettings();
});
