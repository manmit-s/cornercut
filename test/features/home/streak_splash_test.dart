import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/repositories/settings_repository.dart';
import 'package:cornercut/features/home/widgets/streak_splash_overlay.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('shouldCelebrateStreak', () {
    test('does not celebrate when streak is 0 or no solve happened today', () {
      expect(
        shouldCelebrateStreak(
          streakDays: 0,
          todaySolves: 3,
          todayKey: '2026-12-29',
          lastCelebratedDate: null,
          lastCelebratedCount: 0,
        ),
        isFalse,
      );
      expect(
        shouldCelebrateStreak(
          streakDays: 5,
          todaySolves: 0,
          todayKey: '2026-12-29',
          lastCelebratedDate: '2026-12-28',
          lastCelebratedCount: 5,
        ),
        isFalse,
      );
    });

    test('celebrates once on a new day after the first solve extends the streak', () {
      expect(
        shouldCelebrateStreak(
          streakDays: 6,
          todaySolves: 1,
          todayKey: '2026-12-29',
          lastCelebratedDate: '2026-12-28',
          lastCelebratedCount: 5,
        ),
        isTrue,
      );

      // Already celebrated this streak count today -> do not repeat.
      expect(
        shouldCelebrateStreak(
          streakDays: 6,
          todaySolves: 4,
          todayKey: '2026-12-29',
          lastCelebratedDate: '2026-12-29',
          lastCelebratedCount: 6,
        ),
        isFalse,
      );
    });

    test('celebrates fresh streak start at day 1 on first solve', () {
      expect(
        shouldCelebrateStreak(
          streakDays: 1,
          todaySolves: 1,
          todayKey: '2026-12-29',
          lastCelebratedDate: null,
          lastCelebratedCount: 0,
        ),
        isTrue,
      );
    });

    test('localDateKey formats YYYY-MM-DD with zero padding', () {
      expect(localDateKey(DateTime(2026, 1, 5, 23, 59)), '2026-01-05');
      expect(localDateKey(DateTime(2026, 12, 29, 8, 5)), '2026-12-29');
    });
  });

  group('SettingsRepository streak persistence', () {
    late AppDatabase db;
    late SettingsRepository repo;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      repo = SettingsRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('persists and reads last celebrated streak date and count', () async {
      final initial = await repo.getSettings();
      expect(initial.lastStreakCelebratedDate, isNull);
      expect(initial.lastStreakCelebratedCount, 0);

      await repo.markStreakCelebrated('2026-12-29', 7);
      final updated = await repo.getSettings();
      expect(updated.lastStreakCelebratedDate, '2026-12-29');
      expect(updated.lastStreakCelebratedCount, 7);
    });
  });

  group('StreakSplashOverlay widget', () {
    testWidgets('shows streak number, subtitle, and calls onDismissed when tapped after delay', (
      tester,
    ) async {
      var dismissed = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: StreakSplashOverlay(
              streakDays: 7,
              onDismissed: () => dismissed = true,
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('7'), findsOneWidget);
      expect(find.text('DAY STREAK'), findsOneWidget);

      await tester.tap(find.byType(StreakSplashOverlay));
      await tester.pump(const Duration(milliseconds: 400));
      expect(dismissed, isTrue);
    });

    testWidgets('bypasses animation cleanly under reduced motion', (
      tester,
    ) async {
      var dismissed = false;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: StreakSplashOverlay(
                streakDays: 1,
                onDismissed: () => dismissed = true,
              ),
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('1'), findsOneWidget);
      expect(find.text('First spark lit.'), findsOneWidget);
      await tester.tap(find.byType(StreakSplashOverlay));
      await tester.pump();
      expect(dismissed, isTrue);
    });
  });
}
