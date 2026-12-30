import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/data/repositories/settings_repository.dart';
import 'package:cornercut/data/repositories/solve_repository.dart';
import 'package:cornercut/features/history/history_screen.dart';
import 'package:cornercut/features/home/home_providers.dart';
import 'package:cornercut/features/home/home_screen.dart';
import 'package:cornercut/features/home/widgets/streak_splash_overlay.dart';
import 'package:cornercut/features/profile/profile_screen.dart';
import 'package:cornercut/features/timer/domain/scramble_service.dart';
import 'package:cornercut/features/timer/scramble_providers.dart';
import 'package:cornercut/features/timer/timer_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pumpHome(
  WidgetTester tester, {
  required AppDatabase db,
  required DateTime now,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        homeNowProvider.overrideWithValue(() => now),
        rawScrambleServiceProvider.overrideWithValue(FakeScrambleService()),
      ],
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        home: const HomeScreen(),
      ),
    ),
  );
  // Allow Drift streams to emit initial values without timing out on looping Lottie.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  late AppDatabase db;
  late SolveRepository repo;
  final now = DateTime(2026, 12, 27, 15, 0);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = SolveRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('empty state shows Cuber header, Daily Focus 0/25, Lottie, and quick access', (
    tester,
  ) async {
    await _pumpHome(tester, db: db, now: now);

    expect(find.text('GOOD AFTERNOON'), findsOneWidget);
    expect(find.text('Cuber.'), findsOneWidget);
    expect(find.text('0 day streak'), findsOneWidget);
    expect(find.text('DAILY FOCUS'), findsOneWidget);
    expect(find.text('0 / 25'), findsOneWidget);
    expect(find.text('0 total solves'), findsOneWidget);
    expect(find.text('Start solving'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Bests'), findsOneWidget);
    expect(find.text('Duels'), findsOneWidget);
    expect(find.text('SOON'), findsOneWidget);
    expect(find.byType(Lottie), findsNWidgets(2));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('does not show raw solve times directly on Home and tracks daily progress + streak', (
    tester,
  ) async {
    await repo.saveSolve(
      rawMs: 14320,
      penalty: SolvePenalty.none,
      scramble: 'R U',
      createdAt: now.subtract(const Duration(days: 1, hours: 1)),
    );
    await repo.saveSolve(
      rawMs: 12100,
      penalty: SolvePenalty.none,
      scramble: 'L D',
      createdAt: now.subtract(const Duration(minutes: 2)),
    );

    await _pumpHome(tester, db: db, now: now);

    expect(find.text('2 day streak'), findsOneWidget);
    expect(find.text('1 / 25'), findsOneWidget);
    expect(find.text('2 total solves'), findsOneWidget);
    // Raw solve times stay off Home (shown inside Profile / History).
    expect(find.text('14.32'), findsNothing);
    expect(find.text('12.10'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('shows goal reached state when daily solves meet the goal', (
    tester,
  ) async {
    for (int i = 0; i < kDailySolveGoal; i++) {
      await repo.saveSolve(
        rawMs: 11000 + i * 100,
        penalty: SolvePenalty.none,
        scramble: 'R U$i',
        createdAt: now.subtract(Duration(minutes: i)),
      );
    }

    await _pumpHome(tester, db: db, now: now);

    expect(find.text('25 / 25'), findsOneWidget);
    expect(
      find.text('Daily goal reached. Keep the momentum going.'),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('Start solving opens TimerScreen, History opens HistoryScreen, Avatar opens ProfileScreen, and Duels shows notice', (
    tester,
  ) async {
    await _pumpHome(tester, db: db, now: now);

    await tester.tap(find.bySemanticsLabel('Profile'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(ProfileScreen), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    await tester.ensureVisible(find.text('History'));
    await tester.pump();
    await tester.tap(find.text('History'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(HistoryScreen), findsOneWidget);
    expect(find.byType(ProfileScreen), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    await tester.ensureVisible(find.text('Duels'));
    await tester.pump();
    await tester.tap(find.text('Duels'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('1v1 Duels arrive in the next phase.'), findsOneWidget);

    await tester.ensureVisible(find.text('Start solving'));
    await tester.pump();
    await tester.tap(find.text('Start solving'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(TimerScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('defers streak splash until HomeScreen is visible again after solving on TimerScreen', (
    tester,
  ) async {
    try {
      await _pumpHome(tester, db: db, now: now);

      // Navigate to TimerScreen covering HomeScreen.
      await tester.ensureVisible(find.text('Start solving'));
      await tester.pump();
      await tester.tap(find.text('Start solving'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(TimerScreen), findsOneWidget);

      // Save a solve today while HomeScreen is covered by TimerScreen.
      await repo.saveSolve(
        rawMs: 11500,
        penalty: SolvePenalty.none,
        scramble: 'R U',
        createdAt: now.subtract(const Duration(minutes: 1)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      // Splash must NOT launch or mark itself celebrated behind TimerScreen.
      expect(find.byType(StreakSplashOverlay), findsNothing);
      final settingsWhileCovered = await db.select(db.settings).getSingle();
      expect(settingsWhileCovered.lastStreakCelebratedDate, isNull);

      // Pop back to HomeScreen -> splash must now play and persist.
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(StreakSplashOverlay), findsOneWidget);

      final settingsAfterReturn = await db.select(db.settings).getSingle();
      expect(settingsAfterReturn.lastStreakCelebratedDate, localDateKey(now));
      expect(settingsAfterReturn.lastStreakCelebratedCount, 1);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    }
  });

  testWidgets('tapping streak pill replays StreakSplashOverlay when streak > 0', (
    tester,
  ) async {
    try {
      await repo.saveSolve(
        rawMs: 12000,
        penalty: SolvePenalty.none,
        scramble: 'R U',
        createdAt: now.subtract(const Duration(minutes: 5)),
      );
      await SettingsRepository(db).markStreakCelebrated(localDateKey(now), 1);

      await _pumpHome(tester, db: db, now: now);
      expect(find.byType(StreakSplashOverlay), findsNothing);

      await tester.tap(find.text('1 day streak'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(StreakSplashOverlay), findsOneWidget);

      // Tap to skip once past initial guard.
      await tester.pump(const Duration(milliseconds: 450));
      await tester.tap(find.byType(StreakSplashOverlay));
      await tester.pump();
      expect(find.byType(StreakSplashOverlay), findsNothing);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    }
  });

  testWidgets('tapping streak pill at 0 days shows gentle toast instead of splash', (
    tester,
  ) async {
    try {
      await _pumpHome(tester, db: db, now: now);
      expect(find.byType(StreakSplashOverlay), findsNothing);

      await tester.tap(find.text('0 day streak'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(StreakSplashOverlay), findsNothing);
      expect(find.text('Complete a solve to light your streak.'), findsOneWidget);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    }
  });
}
