import 'dart:async';

import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/utils/feedback_service.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/models/solve.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/data/repositories/settings_repository.dart';
import 'package:cornercut/data/repositories/solve_repository.dart';
import 'package:cornercut/features/history/history_screen.dart';
import 'package:cornercut/features/home/home_providers.dart';
import 'package:cornercut/features/home/widgets/streak_splash_overlay.dart';
import 'package:cornercut/features/timer/domain/scramble_service.dart';
import 'package:cornercut/features/timer/scramble_providers.dart';
import 'package:cornercut/features/timer/timer_providers.dart';
import 'package:cornercut/features/timer/timer_screen.dart';
import 'package:cornercut/features/timer/widgets/scramble_banner.dart';
import 'package:cornercut/features/timer/widgets/scramble_net.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeClock implements TimerClock {
  Duration _elapsed = Duration.zero;

  @override
  Duration get elapsed => _elapsed;

  @override
  void start() {}

  void advance(Duration delta) {
    _elapsed += delta;
  }
}

class _FakeFeedbackService implements FeedbackService {
  int readyCount = 0;
  int startCount = 0;
  int stopCount = 0;
  int alertCount = 0;
  final List<String> announcements = [];

  @override
  Future<void> vibrateReady() async => readyCount++;

  @override
  Future<void> vibrateStart() async => startCount++;

  @override
  Future<void> vibrateStop() async => stopCount++;

  @override
  Future<void> vibrateInspectionAlert() async => alertCount++;

  @override
  Future<void> announce(BuildContext context, String message) async {
    announcements.add(message);
  }
}

class _FakeWakelockService implements WakelockService {
  bool enabled = false;
  int enableCalls = 0;
  int disableCalls = 0;

  @override
  Future<void> enable() async {
    enabled = true;
    enableCalls++;
  }

  @override
  Future<void> disable() async {
    enabled = false;
    disableCalls++;
  }
}

class _PendingScrambleService implements ScrambleService {
  final Completer<String> completer = Completer<String>();

  @override
  Future<String> next3x3() => completer.future;
}

class _FailingOnceSolveRepository extends SolveRepository {
  bool shouldFail = true;

  _FailingOnceSolveRepository(super.db);

  @override
  Future<Solve> saveSolve({
    String? id,
    String event = '333',
    required int rawMs,
    required SolvePenalty penalty,
    required String scramble,
    String? comment,
    DateTime? createdAt,
  }) async {
    if (shouldFail) {
      throw StateError('Simulated disk write failure');
    }
    return super.saveSolve(
      id: id,
      event: event,
      rawMs: rawMs,
      penalty: penalty,
      scramble: scramble,
      comment: comment,
      createdAt: createdAt,
    );
  }
}

Future<void> _pumpTimerHarness(
  WidgetTester tester, {
  required AppDatabase db,
  required _FakeClock clock,
  required _FakeFeedbackService feedback,
  required _FakeWakelockService wakelock,
  ScrambleService? scrambleService,
  SolveRepository? solveRepoOverride,
  DateTime Function()? nowProviderOverride,
  EdgeInsets systemGestureInsets = EdgeInsets.zero,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        if (solveRepoOverride != null)
          solveRepositoryProvider.overrideWithValue(solveRepoOverride),
        if (nowProviderOverride != null)
          homeNowProvider.overrideWithValue(nowProviderOverride),
        timerClockProvider.overrideWithValue(clock),
        feedbackServiceProvider.overrideWithValue(feedback),
        wakelockServiceProvider.overrideWithValue(wakelock),
        rawScrambleServiceProvider.overrideWithValue(
          scrambleService ?? FakeScrambleService(),
        ),
      ],
      child: MediaQuery(
        data: MediaQueryData(
          size: const Size(360, 720),
          systemGestureInsets: systemGestureInsets,
        ),
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const TimerScreen(),
                      ),
                    );
                  },
                  child: const Text('Open Timer'),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('Open Timer'));
  await tester.pumpAndSettle();
}

void main() {
  late AppDatabase db;
  late _FakeClock clock;
  late _FakeFeedbackService feedback;
  late _FakeWakelockService wakelock;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    clock = _FakeClock();
    feedback = _FakeFeedbackService();
    wakelock = _FakeWakelockService();
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('full-screen tap to inspect, early release, 300ms ready, run, and stop inline on Timer', (
    tester,
  ) async {
    await _pumpTimerHarness(
      tester,
      db: db,
      clock: clock,
      feedback: feedback,
      wakelock: wakelock,
    );

    expect(find.text('0.00'), findsOneWidget);
    expect(find.text('Tap to inspect'), findsOneWidget);
    expect(find.text('Swipe left for history'), findsOneWidget);
    expect(find.byType(ScrambleNet), findsOneWidget);
    expect(find.text('AO5'), findsOneWidget);
    expect(find.text('AO12'), findsOneWidget);
    expect(find.text('BEST'), findsOneWidget);
    expect(find.text('MEAN'), findsOneWidget);
    expect(find.text('SOLVES'), findsOneWidget);

    // Refresh scramble button works without entering inspection
    await tester.tap(find.bySemanticsLabel('Refresh scramble'));
    await tester.pumpAndSettle();
    expect(find.text('Tap to inspect'), findsOneWidget);

    // Tap anywhere to enter inspection
    final tap1 = await tester.startGesture(const Offset(180, 360));
    await tester.pump();
    await tap1.up();
    await tester.pump();

    expect(find.text('15'), findsOneWidget);
    expect(find.text('Touch and hold'), findsOneWidget);
    // Swipe hint fades out cleanly over chromeExitDuration.
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.text('Swipe left for history'), findsNothing);
    expect(wakelock.enabled, isTrue);

    // Hold < 300 ms and release -> back to inspection
    final hold1 = await tester.startGesture(const Offset(180, 500));
    await tester.pump();
    expect(find.text('Keep holding'), findsOneWidget);
    expect(find.text('15'), findsOneWidget);

    clock.advance(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 16));
    await hold1.up();
    await tester.pump();
    expect(find.text('Touch and hold'), findsOneWidget);

    // Hold >= 300 ms -> ready -> release -> running
    final hold2 = await tester.startGesture(const Offset(180, 500));
    await tester.pump();
    clock.advance(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 20));

    expect(find.text('Release'), findsOneWidget);
    expect(feedback.readyCount, 1);

    await hold2.up();
    await tester.pump();
    expect(feedback.startCount, 1);

    // While running, digits update at 0 ms and chrome fades out over chromeExitDuration.
    clock.advance(const Duration(milliseconds: 4320));
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.text('4.32'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.text('Release'), findsNothing);
    expect(find.byType(ScrambleBanner), findsNothing);
    expect(find.byType(ScrambleNet), findsNothing);
    expect(find.text('AO5'), findsNothing);
    expect(find.text('SOLVES'), findsNothing);

    // Touch down stops immediately and shows result inline on TimerScreen
    final stopTouch = await tester.startGesture(const Offset(100, 200));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await stopTouch.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));

    expect(feedback.stopCount, 1);
    expect(wakelock.enabled, isFalse);
    expect(find.byType(TimerScreen), findsOneWidget);
    expect(find.text('4.32'), findsWidgets); // inline time + session stats
    expect(find.text('New best'), findsOneWidget);
    expect(find.text('+2'), findsOneWidget);
    expect(find.text('DNF'), findsOneWidget);

    // First solve of the day triggers the streak ignition splash right after save;
    // allow it to finish before interacting with inline penalty controls.
    await tester.pump(const Duration(milliseconds: 1950));
    expect(find.byType(StreakSplashOverlay), findsNothing);

    // Toggle +2 inline
    await tester.tap(find.text('+2'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('6.32+'), findsWidgets);

    // Add a comment inline
    await tester.tap(find.bySemanticsLabel('Add comment'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.enterText(find.byType(TextField), 'PLL skip');
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('"PLL skip"'), findsOneWidget);

    final savedSolves = await db.select(db.solves).get();
    expect(savedSolves.length, 1);
    expect(savedSolves.single.rawMs, 4320);
    expect(savedSolves.single.comment, 'PLL skip');

    // Delete inline with 5s Undo snackbar
    await tester.tap(find.bySemanticsLabel('Delete solve'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Solve deleted'), findsOneWidget);
    expect(find.text('0.00'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('6.32+'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('inspection off shows 0.00 during holding/ready and Hold to start in idle', (
    tester,
  ) async {
    await SettingsRepository(db).setInspectionEnabled(false);

    await _pumpTimerHarness(
      tester,
      db: db,
      clock: clock,
      feedback: feedback,
      wakelock: wakelock,
    );

    expect(find.text('0.00'), findsOneWidget);
    expect(find.text('Hold to start'), findsOneWidget);

    final g = await tester.startGesture(const Offset(180, 360));
    await tester.pump();
    expect(find.text('Keep holding'), findsOneWidget);
    expect(find.text('0.00'), findsOneWidget);

    clock.advance(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.text('Release'), findsOneWidget);
    expect(find.text('0.00'), findsOneWidget);

    await g.up();
    await tester.pump();
    clock.advance(const Duration(milliseconds: 1250));
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.text('1.25'), findsOneWidget);

    final stop = await tester.startGesture(const Offset(180, 360));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await stop.up();
    await tester.pump();
    expect(find.byType(TimerScreen), findsOneWidget);
    expect(find.text('1.25'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('multi-finger hold waits for last finger to lift before running', (
    tester,
  ) async {
    await SettingsRepository(db).setInspectionEnabled(false);

    await _pumpTimerHarness(
      tester,
      db: db,
      clock: clock,
      feedback: feedback,
      wakelock: wakelock,
    );

    final f1 = await tester.startGesture(const Offset(120, 360));
    await tester.pump();
    final f2 = await tester.startGesture(const Offset(240, 360));
    await tester.pump();

    clock.advance(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.text('Release'), findsOneWidget);

    // Lift first finger -> still ready, not running yet
    await f1.up();
    await tester.pump();
    expect(find.text('Release'), findsOneWidget);
    expect(feedback.startCount, 0);

    // Lift second finger -> starts running
    await f2.up();
    await tester.pump();
    expect(feedback.startCount, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('system edge touches are ignored before running, but stop when running', (
    tester,
  ) async {
    await _pumpTimerHarness(
      tester,
      db: db,
      clock: clock,
      feedback: feedback,
      wakelock: wakelock,
      systemGestureInsets: const EdgeInsets.symmetric(horizontal: 24),
    );

    // Edge touch ignored in idle
    final edgeTap = await tester.startGesture(const Offset(10, 360));
    await tester.pump();
    await edgeTap.up();
    await tester.pump();
    expect(find.text('Tap to inspect'), findsOneWidget);

    // Start inspection and solve normally
    final tap = await tester.startGesture(const Offset(180, 360));
    await tester.pump();
    await tap.up();
    await tester.pump();

    final hold = await tester.startGesture(const Offset(180, 360));
    await tester.pump();
    clock.advance(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 20));
    await hold.up();
    await tester.pump();
    expect(feedback.startCount, 1);

    // Edge touch stops timer when running
    clock.advance(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 20));
    final edgeStop = await tester.startGesture(const Offset(10, 360));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await edgeStop.up();
    await tester.pump();

    expect(find.byType(TimerScreen), findsOneWidget);
    expect(find.text('2.00'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('blocks touch-to-start while scramble is loading', (tester) async {
    final pending = _PendingScrambleService();
    await _pumpTimerHarness(
      tester,
      db: db,
      clock: clock,
      feedback: feedback,
      wakelock: wakelock,
      scrambleService: pending,
    );

    expect(find.text('Getting scramble…'), findsOneWidget);
    final tap = await tester.startGesture(const Offset(180, 360));
    await tester.pump();
    await tap.up();
    await tester.pump();
    expect(find.text('Tap to inspect'), findsOneWidget);

    pending.completer.complete("R U2 F' L D");
    await tester.pumpAndSettle();

    final tapReady = await tester.startGesture(const Offset(180, 360));
    await tester.pump();
    await tapReady.up();
    await tester.pump();
    expect(find.text('Touch and hold'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('back during inspection stops timer keeping scramble; back in idle returns Home; blocked while running', (
    tester,
  ) async {
    await _pumpTimerHarness(
      tester,
      db: db,
      clock: clock,
      feedback: feedback,
      wakelock: wakelock,
    );

    final scrambleText = tester
        .widgetList<Text>(find.descendant(
          of: find.byType(ScrambleBanner),
          matching: find.byType(Text),
        ))
        .single
        .data;

    // Enter inspection then press system back -> stops inspection, stays on Timer, keeps scramble
    final tap = await tester.startGesture(const Offset(180, 360));
    await tester.pump();
    await tap.up();
    await tester.pump();
    expect(find.text('Touch and hold'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(TimerScreen), findsOneWidget);
    expect(find.text('Tap to inspect'), findsOneWidget);
    expect(wakelock.enabled, isFalse);

    final scrambleAfterBack = tester
        .widgetList<Text>(find.descendant(
          of: find.byType(ScrambleBanner),
          matching: find.byType(Text),
        ))
        .single
        .data;
    expect(scrambleAfterBack, scrambleText);

    // Back again from idle -> returns Home
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Open Timer'), findsOneWidget);

    // Re-open, start running, try system back -> blocked
    await tester.tap(find.text('Open Timer'));
    await tester.pumpAndSettle();

    final tap2 = await tester.startGesture(const Offset(180, 360));
    await tester.pump();
    await tap2.up();
    await tester.pump();

    final hold = await tester.startGesture(const Offset(180, 360));
    await tester.pump();
    clock.advance(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 20));
    await hold.up();
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(TimerScreen), findsOneWidget);
    expect(find.text('Open Timer'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('backgrounded during inspection cancels to idle; during running prompts Keep or Discard', (
    tester,
  ) async {
    await _pumpTimerHarness(
      tester,
      db: db,
      clock: clock,
      feedback: feedback,
      wakelock: wakelock,
    );

    // Background during inspection cancels to idle
    final tap = await tester.startGesture(const Offset(180, 360));
    await tester.pump();
    await tap.up();
    await tester.pump();
    expect(find.text('Touch and hold'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(wakelock.enabled, isFalse);

    // Resume and verify UI returned to idle
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('Tap to inspect'), findsOneWidget);

    final tap2 = await tester.startGesture(const Offset(180, 360));
    await tester.pump();
    await tap2.up();
    await tester.pump();

    final hold = await tester.startGesture(const Offset(180, 360));
    await tester.pump();
    clock.advance(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 20));
    await hold.up();
    await tester.pump();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    clock.advance(const Duration(seconds: 5));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 20));

    final stop = await tester.startGesture(const Offset(180, 360));
    await tester.pumpAndSettle();
    await stop.up();

    expect(find.text('Solve interrupted'), findsOneWidget);
    expect(find.text('Discard'), findsOneWidget);
    expect(find.text('Keep'), findsOneWidget);

    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();

    expect(find.byType(TimerScreen), findsOneWidget);
    expect(find.text('Tap to inspect'), findsOneWidget);
    expect(await db.select(db.solves).get(), isEmpty);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('8s and 12s inspection alerts and +2 / DNF display past 15s and 17s', (
    tester,
  ) async {
    await _pumpTimerHarness(
      tester,
      db: db,
      clock: clock,
      feedback: feedback,
      wakelock: wakelock,
    );

    final tap = await tester.startGesture(const Offset(180, 360));
    await tester.pump();
    await tap.up();
    await tester.pump();

    clock.advance(const Duration(seconds: 8));
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.text('8 seconds'), findsOneWidget);
    expect(feedback.alertCount, 1);

    clock.advance(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.text('12 seconds'), findsOneWidget);
    expect(feedback.alertCount, 2);

    clock.advance(const Duration(milliseconds: 3010)); // 15.01s
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.text('+2'), findsOneWidget);

    clock.advance(const Duration(seconds: 2)); // 17.01s
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.text('DNF'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('Edit scramble dialog validates input and applies valid custom scramble', (
    tester,
  ) async {
    await _pumpTimerHarness(
      tester,
      db: db,
      clock: clock,
      feedback: feedback,
      wakelock: wakelock,
    );

    await tester.tap(find.bySemanticsLabel('Edit scramble'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Edit scramble'), findsOneWidget);

    // Invalid token displays error and keeps dialog open
    await tester.enterText(find.byType(TextField), "R Z U'");
    await tester.tap(find.text('Apply'));
    await tester.pump();
    expect(find.textContaining('Invalid move "Z"'), findsOneWidget);

    // Valid custom scramble normalizes and updates TimerScreen
    await tester.enterText(find.byType(TextField), "r u2 f' l d");
    await tester.tap(find.text('Apply'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Edit scramble'), findsNothing);
    expect(find.text("R U2 F' L D"), findsOneWidget);
    expect(find.text('Custom scramble loaded'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  group('left swipe to open History', () {
    test('isLeftSwipeGesture distinguishes clear left swipes from noise', () {
      expect(
        isLeftSwipeGesture(
          start: const Offset(260, 360),
          current: const Offset(160, 365),
        ),
        isTrue,
      );
      // Too short
      expect(
        isLeftSwipeGesture(
          start: const Offset(260, 360),
          current: const Offset(210, 360),
        ),
        isFalse,
      );
      // Right swipe
      expect(
        isLeftSwipeGesture(
          start: const Offset(120, 360),
          current: const Offset(260, 360),
        ),
        isFalse,
      );
      // Mostly vertical
      expect(
        isLeftSwipeGesture(
          start: const Offset(260, 360),
          current: const Offset(180, 260),
        ),
        isFalse,
      );
    });

    testWidgets('left swipe in idle (inspection on) opens History without entering inspection and keeps scramble on return', (
      tester,
    ) async {
      await _pumpTimerHarness(
        tester,
        db: db,
        clock: clock,
        feedback: feedback,
        wakelock: wakelock,
      );

      final scrambleBefore = tester
          .widgetList<Text>(find.descendant(
            of: find.byType(ScrambleBanner),
            matching: find.byType(Text),
          ))
          .single
          .data;

      final swipe = await tester.startGesture(const Offset(290, 380));
      await tester.pump();
      await swipe.moveBy(const Offset(-120, 0));
      await tester.pump();
      await swipe.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 280));

      expect(find.byType(HistoryScreen), findsOneWidget);
      expect(wakelock.enabled, isFalse);

      // Right swipe on History returns to TimerScreen in idle with the same scramble.
      final returnSwipe = await tester.startGesture(const Offset(100, 380));
      await tester.pump();
      await returnSwipe.moveBy(const Offset(120, 0));
      await tester.pump();
      await returnSwipe.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 280));

      expect(find.byType(TimerScreen), findsOneWidget);
      expect(find.text('Tap to inspect'), findsOneWidget);
      final scrambleAfter = tester
          .widgetList<Text>(find.descendant(
            of: find.byType(ScrambleBanner),
            matching: find.byType(Text),
          ))
          .single
          .data;
      expect(scrambleAfter, scrambleBefore);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    });

    testWidgets('left swipe in idle (inspection off) cancels hold and opens History', (
      tester,
    ) async {
      await SettingsRepository(db).setInspectionEnabled(false);
      await _pumpTimerHarness(
        tester,
        db: db,
        clock: clock,
        feedback: feedback,
        wakelock: wakelock,
      );

      final swipe = await tester.startGesture(const Offset(290, 380));
      await tester.pump();
      await swipe.moveBy(const Offset(-120, 0));
      await tester.pump();
      await swipe.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 280));

      expect(find.byType(HistoryScreen), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 280));

      expect(find.byType(TimerScreen), findsOneWidget);
      expect(find.text('Hold to start'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    });

    testWidgets('left swipe during inspection does not open History', (
      tester,
    ) async {
      await _pumpTimerHarness(
        tester,
        db: db,
        clock: clock,
        feedback: feedback,
        wakelock: wakelock,
      );

      final tap = await tester.startGesture(const Offset(180, 360));
      await tester.pump();
      await tap.up();
      await tester.pump();
      expect(find.text('Touch and hold'), findsOneWidget);

      final swipe = await tester.startGesture(const Offset(290, 380));
      await tester.pump();
      await swipe.moveBy(const Offset(-120, 0));
      await tester.pump();
      await swipe.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 280));

      expect(find.byType(HistoryScreen), findsNothing);
      expect(find.byType(TimerScreen), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    });

    testWidgets('right swipe and system-edge left swipe do not open History', (
      tester,
    ) async {
      await _pumpTimerHarness(
        tester,
        db: db,
        clock: clock,
        feedback: feedback,
        wakelock: wakelock,
        systemGestureInsets: const EdgeInsets.symmetric(horizontal: 24),
      );

      // Right swipe
      final rightSwipe = await tester.startGesture(const Offset(100, 380));
      await tester.pump();
      await rightSwipe.moveBy(const Offset(140, 0));
      await tester.pump();
      await rightSwipe.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 280));
      expect(find.byType(HistoryScreen), findsNothing);

      // Return to idle if inspection was started by the non-left swipe
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Right-edge left swipe (Android Back gesture zone)
      final screenWidth = tester.getSize(find.byType(TimerScreen)).width;
      final edgeSwipe =
          await tester.startGesture(Offset(screenWidth - 10, 380));
      await tester.pump();
      await edgeSwipe.moveBy(const Offset(-140, 0));
      await tester.pump();
      await edgeSwipe.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 280));
      expect(find.byType(HistoryScreen), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    });
  });

  group('inline result coverage migrated from ResultScreen', () {
    testWidgets('shows Ao5 delta and updates to DNF when toggled inline', (
      tester,
    ) async {
      await SettingsRepository(db).setInspectionEnabled(false);
      final repo = SolveRepository(db);
      final baseTime = DateTime.utc(2026, 12, 27, 10, 0);
      // Prior: [15, 10, 12, 11, 13] -> Ao5 = 12.00, best = 10.00.
      final priorMs = [15000, 10000, 12000, 11000, 13000];
      for (int i = 0; i < priorMs.length; i++) {
        await repo.saveSolve(
          rawMs: priorMs[i],
          penalty: SolvePenalty.none,
          scramble: 'R U$i',
          createdAt: baseTime.add(Duration(minutes: i)),
        );
      }

      await _pumpTimerHarness(
        tester,
        db: db,
        clock: clock,
        feedback: feedback,
        wakelock: wakelock,
      );

      // Complete a 9.00s solve -> window [10, 12, 11, 13, 9] -> Ao5 = 11.00 (-1.00 delta).
      final hold = await tester.startGesture(const Offset(180, 500));
      await tester.pump();
      clock.advance(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 20));
      await hold.up();
      await tester.pump();
      clock.advance(const Duration(milliseconds: 9000));
      await tester.pump(const Duration(milliseconds: 20));
      final stop = await tester.startGesture(const Offset(180, 500));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      await stop.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.text('9.00'), findsWidgets);
      expect(find.text('-1.00 vs prev Ao5'), findsOneWidget);
      expect(find.text('New best'), findsOneWidget);

      // Wait for the post-solve streak splash to dismiss before toggling DNF.
      await tester.pump(const Duration(milliseconds: 1950));
      expect(find.byType(StreakSplashOverlay), findsNothing);

      await tester.tap(find.text('DNF'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('DNF'), findsNWidgets(2));
      expect(find.text('New best'), findsNothing);
      final saved = await repo.getActiveSolves();
      expect(saved.first.penalty, SolvePenalty.dnf);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    });

    testWidgets('save failure shows retry banner and saves on tap', (
      tester,
    ) async {
      await SettingsRepository(db).setInspectionEnabled(false);
      final flakyRepo = _FailingOnceSolveRepository(db);

      await _pumpTimerHarness(
        tester,
        db: db,
        clock: clock,
        feedback: feedback,
        wakelock: wakelock,
        solveRepoOverride: flakyRepo,
      );

      final hold = await tester.startGesture(const Offset(180, 500));
      await tester.pump();
      clock.advance(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 20));
      await hold.up();
      await tester.pump();
      clock.advance(const Duration(milliseconds: 14320));
      await tester.pump(const Duration(milliseconds: 20));
      final stop = await tester.startGesture(const Offset(180, 500));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      await stop.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.text("Couldn't save solve. Tap to retry."), findsOneWidget);
      expect(await SolveRepository(db).getActiveSolves(), isEmpty);

      flakyRepo.shouldFail = false;
      await tester.tap(find.text("Couldn't save solve. Tap to retry."));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.text("Couldn't save solve. Tap to retry."), findsNothing);
      expect((await SolveRepository(db).getActiveSolves()).length, 1);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    });
  });

  testWidgets('shows StreakSplashOverlay right after a solve extends the streak', (
    tester,
  ) async {
    await SettingsRepository(db).setInspectionEnabled(false);
    final fixedNow = DateTime(2026, 12, 30, 12, 30);

    await _pumpTimerHarness(
      tester,
      db: db,
      clock: clock,
      feedback: feedback,
      wakelock: wakelock,
      solveRepoOverride: SolveRepository(db, now: () => fixedNow),
      nowProviderOverride: () => fixedNow,
    );

    expect(find.byType(StreakSplashOverlay), findsNothing);

    final hold = await tester.startGesture(const Offset(180, 500));
    await tester.pump();
    clock.advance(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 20));
    await hold.up();
    await tester.pump();
    clock.advance(const Duration(milliseconds: 11230));
    await tester.pump(const Duration(milliseconds: 20));
    final stop = await tester.startGesture(const Offset(180, 500));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await stop.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.byType(StreakSplashOverlay), findsOneWidget);
    final settings = await db.select(db.settings).getSingle();
    expect(settings.lastStreakCelebratedDate, localDateKey(fixedNow));
    expect(settings.lastStreakCelebratedCount, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });
}
