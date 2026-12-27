/// Hold duration required before the timer becomes ready to start.
const Duration kHoldThreshold = Duration(milliseconds: 300);

/// Inspection elapsed threshold for the first alert ("8 seconds").
const Duration kInspectionAlertFirst = Duration(seconds: 8);

/// Inspection elapsed threshold for the second alert ("12 seconds").
const Duration kInspectionAlertSecond = Duration(seconds: 12);

/// Inspection elapsed limit before incurring a +2 penalty.
const Duration kInspectionPlus2Threshold = Duration(seconds: 15);

/// Inspection elapsed limit before incurring a DNF penalty.
const Duration kInspectionDnfThreshold = Duration(seconds: 17);

/// Phases of the full-screen touch timer state machine.
enum TimerPhase {
  idle,
  inspection,
  holding,
  ready,
  running,
  stopped,
}

/// Inspection-derived penalty applied to a solve.
enum TimerPenalty {
  none,
  plus2,
  dnf,
}

/// Timed alerts emitted during WCA-style inspection.
enum InspectionAlert {
  eightSeconds,
  twelveSeconds,
}

/// Side effects emitted by [TimerStateMachine] for the presentation layer to execute.
sealed class TimerEffect {
  const TimerEffect();
}

/// Keep the device screen awake during inspection and solving.
final class EnableWakelockEffect extends TimerEffect {
  const EnableWakelockEffect();
}

/// Allow the device screen to sleep again once timing ends or cancels.
final class DisableWakelockEffect extends TimerEffect {
  const DisableWakelockEffect();
}

/// Trigger a single haptic pulse when the 300 ms hold threshold completes.
final class VibrateReadyEffect extends TimerEffect {
  const VibrateReadyEffect();
}

/// Trigger a single haptic pulse when the solve timer starts.
final class VibrateStartEffect extends TimerEffect {
  const VibrateStartEffect();
}

/// Trigger a single haptic pulse when the solve timer stops.
final class VibrateStopEffect extends TimerEffect {
  const VibrateStopEffect();
}

/// Trigger an inspection alert vibration and banner at 8 s or 12 s.
final class InspectionAlertEffect extends TimerEffect {
  final InspectionAlert alert;

  const InspectionAlertEffect(this.alert);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InspectionAlertEffect && other.alert == alert;

  @override
  int get hashCode => alert.hashCode;
}

/// Persist the completed solve and open the Result screen.
final class SaveSolveEffect extends TimerEffect {
  final Duration elapsed;
  final TimerPenalty inspectionPenalty;
  final bool wasBackgrounded;

  const SaveSolveEffect({
    required this.elapsed,
    required this.inspectionPenalty,
    required this.wasBackgrounded,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SaveSolveEffect &&
          other.elapsed == elapsed &&
          other.inspectionPenalty == inspectionPenalty &&
          other.wasBackgrounded == wasBackgrounded;

  @override
  int get hashCode =>
      Object.hash(elapsed, inspectionPenalty, wasBackgrounded);
}

/// Navigate back to the Home screen after cancelling before running.
final class NavigateHomeEffect extends TimerEffect {
  const NavigateHomeEffect();
}
