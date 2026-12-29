import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/data/repositories/solve_repository.dart';
import 'package:cornercut/features/home/home_providers.dart';
import 'package:cornercut/features/home/home_screen.dart';
import 'package:cornercut/features/home/widgets/self_solving_cube.dart';
import 'package:cornercut/features/home/widgets/streak_splash_overlay.dart';
import 'package:cornercut/features/launch/launch_splash_overlay.dart';
import 'package:cornercut/features/timer/domain/scramble_service.dart';
import 'package:cornercut/features/timer/scramble_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('Sexy Move physics & math', () {
    test('magneticQuarterTurnCurve anticipates, overshoots, and locks at 1.0', () {
      expect(magneticQuarterTurnCurve(0.0), closeTo(0.0, 1e-6));
      expect(magneticQuarterTurnCurve(0.08), lessThan(0.0)); // anticipation dip
      expect(magneticQuarterTurnCurve(0.60), greaterThan(1.05)); // overshoot
      expect(magneticQuarterTurnCurve(1.0), closeTo(1.0, 1e-6)); // exact lock
    });

    test('(R U R\' U\') has order 6 and returns cube to solved state', () {
      final solved = buildCornerCutSolvedStickers();
      var state = solved;
      for (int i = 0; i < 6; i++) {
        state = applyMoves(state, kSexyMoves);
        if (i < 5) {
          final stillSolved = List.generate(
            solved.length,
            (j) =>
                state[j].pos == solved[j].pos &&
                state[j].normal == solved[j].normal,
          ).every((ok) => ok);
          expect(stillSolved, isFalse);
        }
      }
      // After 6 cycles every sticker is back in its exact original slot.
      for (int j = 0; j < solved.length; j++) {
        expect(state[j].pos, solved[j].pos);
        expect(state[j].normal, solved[j].normal);
        expect(state[j].color, solved[j].color);
      }
    });
  });

  testWidgets('plays 3s You Are + R U R\' U\' splash and unmounts when complete', (
    tester,
  ) async {
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: LaunchSplashOverlay(
          enableHaptics: false,
          onFinished: () => finished = true,
        ),
      ),
    );

    // During sequence: headline, 3D cube, and all 4 move pills visible.
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('You Are'), findsOneWidget);
    expect(find.byType(SexyMoveCubeMark), findsOneWidget);
    expect(find.text('R'), findsOneWidget);
    expect(find.text('U'), findsOneWidget);
    expect(find.text("R'"), findsOneWidget);
    expect(find.text("U'"), findsOneWidget);
    expect(finished, isFalse);

    // Locked solved at ~2.3 s: CornerCut. mark fades in.
    await tester.pump(const Duration(milliseconds: 1450)); // 2350 ms
    expect(find.textContaining('CornerCut'), findsOneWidget);
    expect(finished, isFalse);

    // Total 3.0 s reached -> finishes cleanly.
    await tester.pump(const Duration(milliseconds: 750)); // 3100 ms
    expect(finished, isTrue);
  });

  testWidgets('tap-to-skip ignores immediate taps and dismisses after 255 ms', (
    tester,
  ) async {
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: LaunchSplashOverlay(
          enableHaptics: false,
          onFinished: () => finished = true,
        ),
      ),
    );

    // Too early (< 255 ms) -> ignored.
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tap(find.byType(LaunchSplashOverlay));
    await tester.pump();
    expect(finished, isFalse);

    // Past 255 ms -> skips cleanly.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byType(LaunchSplashOverlay));
    await tester.pump();
    expect(finished, isTrue);
  });

  testWidgets('bypasses animation cleanly under reduced motion', (
    tester,
  ) async {
    var finished = false;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: LaunchSplashOverlay(
            enableHaptics: false,
            onFinished: () => finished = true,
          ),
        ),
      ),
    );

    await tester.pump();
    expect(finished, isTrue);
  });

  testWidgets('LaunchSplashGate defers StreakSplashOverlay until launch finishes', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final repo = SolveRepository(db);
    final now = DateTime(2026, 12, 29, 15, 0);
    await repo.saveSolve(
      rawMs: 12000,
      penalty: SolvePenalty.none,
      scramble: 'R U',
      createdAt: now.subtract(const Duration(minutes: 5)),
    );

    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            homeNowProvider.overrideWithValue(() => now),
            rawScrambleServiceProvider.overrideWithValue(FakeScrambleService()),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const LaunchSplashGate(child: HomeScreen()),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(LaunchSplashOverlay), findsOneWidget);
      expect(find.byType(StreakSplashOverlay), findsNothing);

      // Finish 3.0 s launch splash -> HomeScreen revealed and streak splash fires.
      await tester.pump(const Duration(milliseconds: 2600));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(LaunchSplashOverlay), findsNothing);
      expect(find.byType(StreakSplashOverlay), findsOneWidget);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
      await db.close();
    }
  });

  testWidgets('renders cleanly without overflow on 360dp compact screen with 2.0x text scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 640),
          textScaler: TextScaler.linear(2.0),
        ),
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: LaunchSplashOverlay(
            enableHaptics: false,
            onFinished: () {},
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 1800));
    expect(tester.takeException(), isNull);
  });
}
