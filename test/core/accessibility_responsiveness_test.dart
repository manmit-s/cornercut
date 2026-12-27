import 'package:chronospin/app.dart';
import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/core/utils/feedback_service.dart';
import 'package:chronospin/core/utils/time_formatter.dart';
import 'package:chronospin/data/database/app_database.dart';
import 'package:chronospin/data/repositories/database_providers.dart';
import 'package:chronospin/data/repositories/solve_repository.dart';
import 'package:chronospin/features/home/home_providers.dart';
import 'package:chronospin/features/home/home_screen.dart';
import 'package:chronospin/features/profile/profile_screen.dart';
import 'package:chronospin/features/profile/widgets/solve_detail_sheet.dart';
import 'package:chronospin/features/timer/domain/scramble_service.dart';
import 'package:chronospin/features/timer/result_screen.dart';
import 'package:chronospin/features/timer/scramble_providers.dart';
import 'package:chronospin/features/timer/timer_providers.dart';
import 'package:chronospin/features/timer/timer_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _NoopFeedback implements FeedbackService {
  @override
  Future<void> announce(BuildContext context, String message) async {}
  @override
  Future<void> vibrateInspectionAlert() async {}
  @override
  Future<void> vibrateReady() async {}
  @override
  Future<void> vibrateStart() async {}
  @override
  Future<void> vibrateStop() async {}
}

class _NoopWakelock implements WakelockService {
  @override
  Future<void> disable() async {}
  @override
  Future<void> enable() async {}
}

Future<void> _pumpWithViewport(
  WidgetTester tester, {
  required AppDatabase db,
  required Size size,
  required double textScale,
  required bool disableAnimations,
  required Widget child,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        homeNowProvider.overrideWithValue(() => DateTime(2026, 12, 27, 15, 0)),
        rawScrambleServiceProvider.overrideWithValue(FakeScrambleService()),
        feedbackServiceProvider.overrideWithValue(_NoopFeedback()),
        wakelockServiceProvider.overrideWithValue(_NoopWakelock()),
      ],
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        builder: (context, widget) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            size: size,
            textScaler: TextScaler.linear(textScale),
            disableAnimations: disableAnimations,
          ),
          child: widget!,
        ),
        home: child,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  late AppDatabase db;
  late SolveRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = SolveRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  for (final config in [
    (label: '360dp compact + 2.0x text + reduced motion', size: const Size(360, 640), scale: 2.0, reduced: true),
    (label: '412dp large phone + 1.0x text', size: const Size(412, 915), scale: 1.0, reduced: false),
  ]) {
    testWidgets('all screens render without overflow on ${config.label}', (
      tester,
    ) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = DateTime(2026, 12, 27, 15, 0);
      for (int i = 0; i < 6; i++) {
        await repo.saveSolve(
          rawMs: 10000 + i * 500,
          penalty: i == 5 ? SolvePenalty.plus2 : SolvePenalty.none,
          scramble: "R U2 F' L D B2 R' U F2 D' L2 B U' R2 F D2 L' U2 B' R",
          createdAt: now.subtract(Duration(minutes: 6 - i)),
        );
      }
      final latest = (await repo.getActiveSolves()).first;

      // 1. HomeScreen
      await _pumpWithViewport(
        tester,
        db: db,
        size: config.size,
        textScale: config.scale,
        disableAnimations: config.reduced,
        child: const HomeScreen(),
      );
      expect(tester.takeException(), isNull);

      // 2. TimerScreen
      await _pumpWithViewport(
        tester,
        db: db,
        size: config.size,
        textScale: config.scale,
        disableAnimations: config.reduced,
        child: const TimerScreen(),
      );
      expect(tester.takeException(), isNull);

      // 3. ResultScreen
      await _pumpWithViewport(
        tester,
        db: db,
        size: config.size,
        textScale: config.scale,
        disableAnimations: config.reduced,
        child: ResultScreen(
          solvePayload: StoppedSolvePayload(
            rawMs: latest.rawMs,
            penalty: latest.penalty,
            scramble: latest.scramble,
            wasBackgrounded: false,
            savedSolve: latest,
          ),
        ),
      );
      expect(tester.takeException(), isNull);

      // 4. ProfileScreen
      await _pumpWithViewport(
        tester,
        db: db,
        size: config.size,
        textScale: config.scale,
        disableAnimations: config.reduced,
        child: const ProfileScreen(),
      );
      expect(tester.takeException(), isNull);

      // 5. SolveDetailSheet
      await _pumpWithViewport(
        tester,
        db: db,
        size: config.size,
        textScale: config.scale,
        disableAnimations: config.reduced,
        child: Scaffold(body: SolveDetailSheet(solveId: latest.id)),
      );
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    });
  }

  testWidgets('buildAppRoute skips FadeTransition when disableAnimations is true', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () {
                Navigator.of(context).push(
                  buildAppRoute(const Scaffold(body: Text('Next'))),
                );
              },
              child: const Text('Go'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Go'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Next'), findsOneWidget);
    expect(
      find.ancestor(
        of: find.text('Next'),
        matching: find.byType(FadeTransition),
      ),
      findsNothing,
    );
  });
}
