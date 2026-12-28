import 'package:chronospin/features/timer/domain/timer_state.dart';
import 'package:chronospin/features/timer/domain/timer_state_machine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TimerStateMachine — inspection enabled (default)', () {
    late TimerStateMachine machine;

    setUp(() {
      machine = TimerStateMachine(inspectionEnabled: true);
    });

    test('starts in idle with inspection enabled and scramble ready', () {
      expect(machine.phase, TimerPhase.idle);
      expect(machine.inspectionEnabled, isTrue);
      expect(machine.scrambleReady, isTrue);
      expect(machine.activeAlert, isNull);
      expect(machine.wasBackgroundedDuringSolve, isFalse);
    });

    test('idle -> inspection on tap (pointer down then up), without triggering holding', () {
      final downEffects = machine.onPointerDown(
        pointerId: 1,
        now: const Duration(milliseconds: 100),
      );
      expect(machine.phase, TimerPhase.idle);
      expect(downEffects, isEmpty);

      final upEffects = machine.onPointerUp(
        pointerId: 1,
        now: const Duration(milliseconds: 150),
      );
      expect(machine.phase, TimerPhase.inspection);
      expect(upEffects, contains(const EnableWakelockEffect()));
      expect(
        machine.inspectionCountdownSecondsAt(const Duration(milliseconds: 150)),
        15,
      );
    });

    test('inspection -> holding -> inspection when lifted before 300 ms', () {
      machine.onPointerDown(pointerId: 1, now: Duration.zero);
      machine.onPointerUp(pointerId: 1, now: const Duration(milliseconds: 50));
      expect(machine.phase, TimerPhase.inspection);

      machine.onPointerDown(
        pointerId: 2,
        now: const Duration(milliseconds: 1000),
      );
      expect(machine.phase, TimerPhase.holding);

      final upEffects = machine.onPointerUp(
        pointerId: 2,
        now: const Duration(milliseconds: 1299),
      );
      expect(machine.phase, TimerPhase.inspection);
      expect(upEffects, isEmpty);
    });

    test('holding -> ready at 300 ms, then ready -> running on lift, then running -> stopped -> idle', () {
      machine.onPointerDown(pointerId: 1, now: Duration.zero);
      machine.onPointerUp(pointerId: 1, now: const Duration(milliseconds: 50));

      machine.onPointerDown(
        pointerId: 2,
        now: const Duration(milliseconds: 1000),
      );
      expect(machine.phase, TimerPhase.holding);

      // Just before 300 ms
      final preEffects = machine.onTick(const Duration(milliseconds: 1299));
      expect(machine.phase, TimerPhase.holding);
      expect(preEffects, isEmpty);

      // Exactly 300 ms elapsed
      final readyEffects = machine.onTick(const Duration(milliseconds: 1300));
      expect(machine.phase, TimerPhase.ready);
      expect(readyEffects, contains(const VibrateReadyEffect()));

      // Release starts running
      final startEffects = machine.onPointerUp(
        pointerId: 2,
        now: const Duration(milliseconds: 1400),
      );
      expect(machine.phase, TimerPhase.running);
      expect(startEffects, contains(const VibrateStartEffect()));

      // Stop on finger down (not wait for finger up)
      final stopEffects = machine.onPointerDown(
        pointerId: 3,
        now: const Duration(milliseconds: 11400),
      );
      expect(machine.phase, TimerPhase.stopped);
      expect(stopEffects, contains(const VibrateStopEffect()));
      expect(stopEffects, contains(const DisableWakelockEffect()));
      expect(
        stopEffects,
        contains(
          const SaveSolveEffect(
            elapsed: Duration(seconds: 10),
            inspectionPenalty: TimerPenalty.none,
            wasBackgrounded: false,
          ),
        ),
      );

      // Result saved -> idle
      machine.onResultSaved();
      expect(machine.phase, TimerPhase.idle);

      // Lifting the stop finger MUST NOT trigger inspection
      final stopLiftEffects = machine.onPointerUp(
        pointerId: 3,
        now: const Duration(milliseconds: 11500),
      );
      expect(machine.phase, TimerPhase.idle);
      expect(stopLiftEffects, isEmpty);
    });

    test('multi-finger hold counts release only when last finger lifts', () {
      machine.onPointerDown(pointerId: 1, now: Duration.zero);
      machine.onPointerUp(pointerId: 1, now: const Duration(milliseconds: 50));

      machine.onPointerDown(
        pointerId: 10,
        now: const Duration(milliseconds: 500),
      );
      expect(machine.phase, TimerPhase.holding);

      machine.onPointerDown(
        pointerId: 11,
        now: const Duration(milliseconds: 600),
      );
      expect(machine.phase, TimerPhase.holding);

      // First finger lifts before 300 ms while second stays down
      machine.onPointerUp(
        pointerId: 10,
        now: const Duration(milliseconds: 700),
      );
      expect(machine.phase, TimerPhase.holding);

      // Reaches 300 ms from first pointer down while second finger is still down
      machine.onTick(const Duration(milliseconds: 800));
      expect(machine.phase, TimerPhase.ready);

      // Add a third finger in ready, lift second -> still ready
      machine.onPointerDown(
        pointerId: 12,
        now: const Duration(milliseconds: 850),
      );
      machine.onPointerUp(
        pointerId: 11,
        now: const Duration(milliseconds: 900),
      );
      expect(machine.phase, TimerPhase.ready);

      // Last finger lifts -> running
      final startEffects = machine.onPointerUp(
        pointerId: 12,
        now: const Duration(milliseconds: 950),
      );
      expect(machine.phase, TimerPhase.running);
      expect(startEffects, contains(const VibrateStartEffect()));
    });

    test('system edge / back button gestures are ignored except while running', () {
      // Ignored in idle
      machine.onPointerDown(
        pointerId: 1,
        now: Duration.zero,
        isSystemEdge: true,
      );
      machine.onPointerUp(
        pointerId: 1,
        now: const Duration(milliseconds: 50),
      );
      expect(machine.phase, TimerPhase.idle);

      // Start inspection normally
      machine.onPointerDown(pointerId: 2, now: const Duration(milliseconds: 100));
      machine.onPointerUp(pointerId: 2, now: const Duration(milliseconds: 150));
      expect(machine.phase, TimerPhase.inspection);

      // System edge ignored in inspection
      machine.onPointerDown(
        pointerId: 3,
        now: const Duration(milliseconds: 300),
        isSystemEdge: true,
      );
      expect(machine.phase, TimerPhase.inspection);
      machine.onPointerUp(
        pointerId: 3,
        now: const Duration(milliseconds: 700),
      );
      expect(machine.phase, TimerPhase.inspection);

      // Hold and start running
      machine.onPointerDown(pointerId: 4, now: const Duration(milliseconds: 1000));
      machine.onTick(const Duration(milliseconds: 1300));
      machine.onPointerUp(pointerId: 4, now: const Duration(milliseconds: 1400));
      expect(machine.phase, TimerPhase.running);

      // Even a system edge touch stops the timer while running
      final stopEffects = machine.onPointerDown(
        pointerId: 5,
        now: const Duration(milliseconds: 5400),
        isSystemEdge: true,
      );
      expect(machine.phase, TimerPhase.stopped);
      expect(stopEffects, contains(const VibrateStopEffect()));
    });

    test('inspection keeps counting during holding and ready, firing 8s and 12s alerts once', () {
      machine.onPointerDown(pointerId: 1, now: Duration.zero);
      machine.onPointerUp(pointerId: 1, now: const Duration(milliseconds: 100));
      // inspectionStartedAt = 100 ms

      // Hold across 8s mark
      machine.onPointerDown(
        pointerId: 2,
        now: const Duration(milliseconds: 7900),
      );
      expect(machine.phase, TimerPhase.holding);
      expect(machine.activeAlert, isNull);

      final alert8Effects = machine.onTick(const Duration(milliseconds: 8100));
      expect(
        alert8Effects,
        contains(const InspectionAlertEffect(InspectionAlert.eightSeconds)),
      );
      expect(machine.activeAlert, InspectionAlert.eightSeconds);

      // State change to ready clears alert text, does not re-fire 8s
      final readyEffects = machine.onTick(const Duration(milliseconds: 8200));
      expect(machine.phase, TimerPhase.ready);
      expect(machine.activeAlert, isNull);
      expect(readyEffects, [const VibrateReadyEffect()]);

      // Abort back to inspection before 12s -> does not re-fire 8s
      machine.onPointerCancel(
        pointerId: 2,
        now: const Duration(milliseconds: 8500),
      );
      expect(machine.phase, TimerPhase.inspection);
      expect(
        machine.onTick(const Duration(milliseconds: 9000)),
        isEmpty,
      );

      // 12s alert fires once
      final alert12Effects = machine.onTick(const Duration(milliseconds: 12100));
      expect(
        alert12Effects,
        [const InspectionAlertEffect(InspectionAlert.twelveSeconds)],
      );
      expect(machine.activeAlert, InspectionAlert.twelveSeconds);
      expect(
        machine.onTick(const Duration(milliseconds: 13000)),
        isEmpty,
      );
    });

    test('inspection penalty thresholds: 15.00s -> none, 15.01s -> +2, 17.01s -> DNF', () {
      Duration? inspectStart;

      TimerPenalty runWithInspectionElapsed(Duration inspectionDuration) {
        final m = TimerStateMachine(inspectionEnabled: true);
        m.onPointerDown(pointerId: 1, now: Duration.zero);
        m.onPointerUp(pointerId: 1, now: const Duration(milliseconds: 50));
        inspectStart = const Duration(milliseconds: 50);

        final holdStart = inspectStart! + inspectionDuration - kHoldThreshold;
        m.onPointerDown(pointerId: 2, now: holdStart);
        m.onTick(inspectStart! + inspectionDuration);
        expect(m.phase, TimerPhase.ready);
        m.onPointerUp(
          pointerId: 2,
          now: inspectStart! + inspectionDuration,
        );
        expect(m.phase, TimerPhase.running);
        final stopEffects = m.onPointerDown(
          pointerId: 3,
          now: inspectStart! + inspectionDuration + const Duration(seconds: 5),
        );
        final save = stopEffects.whereType<SaveSolveEffect>().single;
        return save.inspectionPenalty;
      }

      expect(
        runWithInspectionElapsed(const Duration(milliseconds: 15000)),
        TimerPenalty.none,
      );
      expect(
        runWithInspectionElapsed(const Duration(milliseconds: 15010)),
        TimerPenalty.plus2,
      );
      expect(
        runWithInspectionElapsed(const Duration(milliseconds: 17000)),
        TimerPenalty.plus2,
      );
      expect(
        runWithInspectionElapsed(const Duration(milliseconds: 17010)),
        TimerPenalty.dnf,
      );
    });

    test('past 17s stays in inspection showing DNF and solve still starts and saves as DNF', () {
      machine.onPointerDown(pointerId: 1, now: Duration.zero);
      machine.onPointerUp(pointerId: 1, now: Duration.zero);

      machine.onTick(const Duration(milliseconds: 17500));
      expect(machine.phase, TimerPhase.inspection);
      expect(
        machine.inspectionPenaltyAt(const Duration(milliseconds: 17500)),
        TimerPenalty.dnf,
      );

      machine.onPointerDown(
        pointerId: 2,
        now: const Duration(milliseconds: 18000),
      );
      machine.onTick(const Duration(milliseconds: 18300));
      expect(machine.phase, TimerPhase.ready);
      machine.onPointerUp(
        pointerId: 2,
        now: const Duration(milliseconds: 18400),
      );
      expect(machine.phase, TimerPhase.running);

      final stopEffects = machine.onPointerDown(
        pointerId: 3,
        now: const Duration(milliseconds: 22400),
      );
      expect(
        stopEffects,
        contains(
          const SaveSolveEffect(
            elapsed: Duration(seconds: 4),
            inspectionPenalty: TimerPenalty.dnf,
            wasBackgrounded: false,
          ),
        ),
      );
    });

    test('blocks touch-to-start while scramble is loading', () {
      machine.setScrambleReady(false);
      machine.onPointerDown(pointerId: 1, now: Duration.zero);
      machine.onPointerUp(pointerId: 1, now: const Duration(milliseconds: 50));
      expect(machine.phase, TimerPhase.idle);

      machine.setScrambleReady(true);
      machine.onPointerDown(pointerId: 2, now: const Duration(milliseconds: 100));
      machine.onPointerUp(pointerId: 2, now: const Duration(milliseconds: 150));
      expect(machine.phase, TimerPhase.inspection);
    });

    test('back pressed during inspection cancels to idle; in idle goes Home; blocked while running', () {
      machine.onPointerDown(pointerId: 1, now: Duration.zero);
      machine.onPointerUp(pointerId: 1, now: const Duration(milliseconds: 50));
      expect(machine.phase, TimerPhase.inspection);

      // First back during inspection cancels back to idle without leaving Timer
      final cancelInspectionEffects = machine.onBackPressed();
      expect(machine.phase, TimerPhase.idle);
      expect(cancelInspectionEffects, contains(const DisableWakelockEffect()));
      expect(cancelInspectionEffects.whereType<NavigateHomeEffect>(), isEmpty);
      expect(cancelInspectionEffects.whereType<SaveSolveEffect>(), isEmpty);

      // Back from idle navigates Home
      final homeEffects = machine.onBackPressed();
      expect(machine.phase, TimerPhase.idle);
      expect(homeEffects, contains(const NavigateHomeEffect()));

      // Back while holding/ready during inspection also cancels to idle
      machine.onPointerDown(pointerId: 10, now: const Duration(milliseconds: 60));
      machine.onPointerUp(pointerId: 10, now: const Duration(milliseconds: 70));
      machine.onPointerDown(pointerId: 11, now: const Duration(milliseconds: 80));
      expect(machine.phase, TimerPhase.holding);
      final cancelHoldingEffects = machine.onBackPressed();
      expect(machine.phase, TimerPhase.idle);
      expect(cancelHoldingEffects.whereType<NavigateHomeEffect>(), isEmpty);

      // Start running
      machine.onPointerDown(pointerId: 2, now: const Duration(milliseconds: 100));
      machine.onPointerUp(pointerId: 2, now: const Duration(milliseconds: 150));
      machine.onPointerDown(pointerId: 3, now: const Duration(milliseconds: 200));
      machine.onTick(const Duration(milliseconds: 500));
      machine.onPointerUp(pointerId: 3, now: const Duration(milliseconds: 550));
      expect(machine.phase, TimerPhase.running);

      final blockedEffects = machine.onBackPressed();
      expect(machine.phase, TimerPhase.running);
      expect(blockedEffects, isEmpty);
    });

    test('backgrounded before running cancels to idle; backgrounded while running keeps timing and flags solve', () {
      // Background during inspection -> cancels to idle
      machine.onPointerDown(pointerId: 1, now: Duration.zero);
      machine.onPointerUp(pointerId: 1, now: const Duration(milliseconds: 50));
      expect(machine.phase, TimerPhase.inspection);

      final bgInspectionEffects = machine.onAppBackgrounded();
      expect(machine.phase, TimerPhase.idle);
      expect(bgInspectionEffects, contains(const DisableWakelockEffect()));
      expect(bgInspectionEffects.whereType<SaveSolveEffect>(), isEmpty);

      // Background during running -> keeps running & flags
      machine.onPointerDown(pointerId: 2, now: const Duration(milliseconds: 100));
      machine.onPointerUp(pointerId: 2, now: const Duration(milliseconds: 150));
      machine.onPointerDown(pointerId: 3, now: const Duration(milliseconds: 200));
      machine.onTick(const Duration(milliseconds: 500));
      machine.onPointerUp(pointerId: 3, now: const Duration(milliseconds: 550));
      expect(machine.phase, TimerPhase.running);

      final bgRunningEffects = machine.onAppBackgrounded();
      expect(machine.phase, TimerPhase.running);
      expect(machine.wasBackgroundedDuringSolve, isTrue);
      expect(bgRunningEffects, isEmpty);

      final stopEffects = machine.onPointerDown(
        pointerId: 4,
        now: const Duration(milliseconds: 10550),
      );
      expect(
        stopEffects,
        contains(
          const SaveSolveEffect(
            elapsed: Duration(seconds: 10),
            inspectionPenalty: TimerPenalty.none,
            wasBackgrounded: true,
          ),
        ),
      );
    });
  });

  group('TimerStateMachine — inspection disabled', () {
    late TimerStateMachine machine;

    setUp(() {
      machine = TimerStateMachine(inspectionEnabled: false);
    });

    test('idle -> holding on finger down, early release returns to idle', () {
      final downEffects = machine.onPointerDown(pointerId: 1, now: Duration.zero);
      expect(machine.phase, TimerPhase.holding);
      expect(downEffects, isEmpty);

      final upEffects = machine.onPointerUp(
        pointerId: 1,
        now: const Duration(milliseconds: 299),
      );
      expect(machine.phase, TimerPhase.idle);
      expect(upEffects, isEmpty);
    });

    test('idle -> holding -> ready at 300 ms -> running on release -> stopped on finger down', () {
      machine.onPointerDown(pointerId: 1, now: Duration.zero);
      expect(machine.phase, TimerPhase.holding);

      final readyEffects = machine.onTick(const Duration(milliseconds: 300));
      expect(machine.phase, TimerPhase.ready);
      expect(readyEffects, contains(const VibrateReadyEffect()));

      final startEffects = machine.onPointerUp(
        pointerId: 1,
        now: const Duration(milliseconds: 350),
      );
      expect(machine.phase, TimerPhase.running);
      expect(startEffects, contains(const EnableWakelockEffect()));
      expect(startEffects, contains(const VibrateStartEffect()));

      final stopEffects = machine.onPointerDown(
        pointerId: 2,
        now: const Duration(milliseconds: 8350),
      );
      expect(machine.phase, TimerPhase.stopped);
      expect(stopEffects, contains(const VibrateStopEffect()));
      expect(stopEffects, contains(const DisableWakelockEffect()));
      expect(
        stopEffects,
        contains(
          const SaveSolveEffect(
            elapsed: Duration(seconds: 8),
            inspectionPenalty: TimerPenalty.none,
            wasBackgrounded: false,
          ),
        ),
      );
    });

    test('backgrounded during holding/ready cancels to idle', () {
      machine.onPointerDown(pointerId: 1, now: Duration.zero);
      machine.onTick(const Duration(milliseconds: 300));
      expect(machine.phase, TimerPhase.ready);

      machine.onAppBackgrounded();
      expect(machine.phase, TimerPhase.idle);
    });

    test('finger lift after stop does nothing during stopped or after onResultSaved', () {
      machine.onPointerDown(pointerId: 1, now: Duration.zero);
      machine.onTick(const Duration(milliseconds: 300));
      machine.onPointerUp(pointerId: 1, now: const Duration(milliseconds: 350));
      expect(machine.phase, TimerPhase.running);

      // Stop with finger 2
      machine.onPointerDown(
        pointerId: 2,
        now: const Duration(milliseconds: 5350),
      );
      expect(machine.phase, TimerPhase.stopped);

      // Touching another finger while stopped does nothing
      final extraDown = machine.onPointerDown(
        pointerId: 3,
        now: const Duration(milliseconds: 5380),
      );
      expect(machine.phase, TimerPhase.stopped);
      expect(extraDown, isEmpty);

      // Lifting finger 2 while still stopped does nothing
      final liftWhileStopped = machine.onPointerUp(
        pointerId: 2,
        now: const Duration(milliseconds: 5400),
      );
      expect(machine.phase, TimerPhase.stopped);
      expect(liftWhileStopped, isEmpty);

      // Result saved while finger 3 is still down -> idle; lifting finger 3 does nothing
      machine.onResultSaved();
      expect(machine.phase, TimerPhase.idle);
      final liftAfterSave = machine.onPointerUp(
        pointerId: 3,
        now: const Duration(milliseconds: 5450),
      );
      expect(machine.phase, TimerPhase.idle);
      expect(liftAfterSave, isEmpty);
    });
  });
}
