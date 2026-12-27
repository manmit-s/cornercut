import 'dart:async';

import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/core/utils/feedback_service.dart';
import 'package:chronospin/data/database/app_database.dart';
import 'package:chronospin/data/repositories/database_providers.dart';
import 'package:chronospin/data/repositories/settings_repository.dart';
import 'package:chronospin/features/timer/domain/scramble_service.dart';
import 'package:chronospin/features/timer/result_screen.dart';
import 'package:chronospin/features/timer/scramble_providers.dart';
import 'package:chronospin/features/timer/timer_providers.dart';
import 'package:chronospin/features/timer/timer_screen.dart';
import 'package:chronospin/features/timer/widgets/scramble_banner.dart';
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

Future<void> _pumpTimerHarness(
  WidgetTester tester, {
  required AppDatabase db,
  required _FakeClock clock,
  required _FakeFeedbackService feedback,
  required _FakeWakelockService wakelock,
  ScrambleService? scrambleService,
  EdgeInsets systemGestureInsets = EdgeInsets.zero,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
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

  testWidgets('full-screen tap to inspect, early release, 300ms ready, run, and stop to Result', (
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

    // Tap anywhere to enter inspection
    final tap1 = await tester.startGesture(const Offset(180, 360));
    await tester.pump();
    await tap1.up();
    await tester.pump();

    expect(find.text('15'), findsOneWidget);
    expect(find.text('Touch and hold'), findsOneWidget);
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

    // While running, show only the time (no hint, no scramble)
    clock.advance(const Duration(milliseconds: 4320));
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.text('4.32'), findsOneWidget);
    expect(find.text('Release'), findsNothing);
    expect(find.byType(ScrambleBanner), findsNothing);

    // Touch down stops immediately and navigates to ResultScreen
    final stopTouch = await tester.startGesture(const Offset(100, 200));
    await tester.pumpAndSettle();
    await stopTouch.up();
    await tester.pump();

    expect(feedback.stopCount, 1);
    expect(wakelock.enabled, isFalse);
    expect(find.byType(ResultScreen), findsOneWidget);
    expect(find.text('4.32'), findsOneWidget);

    final savedSolves = await db.select(db.solves).get();
    expect(savedSolves.length, 1);
    expect(savedSolves.single.rawMs, 4320);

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
    await tester.pumpAndSettle();
    await stop.up();
    expect(find.byType(ResultScreen), findsOneWidget);
    expect(find.text('1.25'), findsOneWidget);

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
    await tester.pumpAndSettle();
    await edgeStop.up();

    expect(find.byType(ResultScreen), findsOneWidget);
    expect(find.text('2.00'), findsOneWidget);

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

  testWidgets('back cancels before running and returns Home; blocked while running', (
    tester,
  ) async {
    await _pumpTimerHarness(
      tester,
      db: db,
      clock: clock,
      feedback: feedback,
      wakelock: wakelock,
    );

    // Enter inspection then press system back
    final tap = await tester.startGesture(const Offset(180, 360));
    await tester.pump();
    await tap.up();
    await tester.pump();
    expect(find.text('Touch and hold'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Open Timer'), findsOneWidget);
    expect(wakelock.enabled, isFalse);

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
}
