import 'timer_state.dart';

/// Pure-Dart state machine for the full-screen touch speedcubing timer.
///
/// Time is injected via monotonic [Duration] timestamps (`now`) so all
/// transitions, multi-finger holds, and inspection thresholds are deterministic
/// and testable without Flutter widgets or wall-clock timers.
class TimerStateMachine {
  TimerPhase _phase = TimerPhase.idle;
  bool _inspectionEnabled;
  bool _scrambleReady;

  Duration? _inspectionStartedAt;
  Duration? _holdingStartedAt;
  Duration? _solveStartedAt;
  Duration _lastSolveElapsed = Duration.zero;
  TimerPenalty _lockedInspectionPenalty = TimerPenalty.none;

  bool _eightSecondAlertFired = false;
  bool _twelveSecondAlertFired = false;
  InspectionAlert? _activeAlert;
  bool _wasBackgroundedDuringSolve = false;
  bool _wakelockActive = false;

  final Set<int> _activePointers = <int>{};
  final Set<int> _pendingTapPointers = <int>{};
  final Set<int> _ignoredPointers = <int>{};
  final Set<int> _suppressedPointers = <int>{};

  /// Creates a timer state machine with the given initial configuration.
  TimerStateMachine({
    bool inspectionEnabled = true,
    bool scrambleReady = true,
  })  : _inspectionEnabled = inspectionEnabled,
        _scrambleReady = scrambleReady;

  TimerPhase get phase => _phase;
  bool get inspectionEnabled => _inspectionEnabled;
  bool get scrambleReady => _scrambleReady;
  InspectionAlert? get activeAlert => _activeAlert;
  bool get wasBackgroundedDuringSolve => _wasBackgroundedDuringSolve;

  /// Updates whether WCA inspection is enabled (effective from `idle`).
  void setInspectionEnabled(bool enabled) {
    _inspectionEnabled = enabled;
  }

  /// Updates whether a scramble is ready for starting a solve.
  void setScrambleReady(bool ready) {
    _scrambleReady = ready;
  }

  /// Handles a pointer down event anywhere on the timer screen.
  List<TimerEffect> onPointerDown({
    required int pointerId,
    required Duration now,
    bool isSystemEdge = false,
  }) {
    if (_phase == TimerPhase.running) {
      _suppressedPointers.add(pointerId);
      return _stopSolve(now);
    }

    if (isSystemEdge) {
      _ignoredPointers.add(pointerId);
      return const [];
    }

    if (_phase == TimerPhase.stopped) {
      _suppressedPointers.add(pointerId);
      return const [];
    }

    if (_phase == TimerPhase.idle && !_scrambleReady) {
      _ignoredPointers.add(pointerId);
      return const [];
    }

    if (_phase == TimerPhase.idle && _inspectionEnabled) {
      _activePointers.add(pointerId);
      _pendingTapPointers.add(pointerId);
      return const [];
    }

    if (_phase == TimerPhase.inspection ||
        (_phase == TimerPhase.idle && !_inspectionEnabled)) {
      final effects = <TimerEffect>[];
      _activePointers.add(pointerId);
      _holdingStartedAt = now;
      _transitionTo(TimerPhase.holding);
      if (_inspectionStartedAt != null) {
        _advanceInspection(now, effects);
      }
      return effects;
    }

    if (_phase == TimerPhase.holding || _phase == TimerPhase.ready) {
      _activePointers.add(pointerId);
      return const [];
    }

    return const [];
  }

  /// Handles a pointer up event anywhere on the timer screen.
  List<TimerEffect> onPointerUp({
    required int pointerId,
    required Duration now,
  }) {
    if (_suppressedPointers.remove(pointerId)) {
      return const [];
    }
    if (_ignoredPointers.remove(pointerId)) {
      return const [];
    }

    final effects = <TimerEffect>[];

    if (_phase == TimerPhase.holding || _phase == TimerPhase.inspection) {
      _advanceTimers(now, effects);
    }

    final wasActive = _activePointers.remove(pointerId);
    final wasPendingTap = _pendingTapPointers.remove(pointerId);

    if (_phase == TimerPhase.idle &&
        _inspectionEnabled &&
        wasPendingTap &&
        _activePointers.isEmpty &&
        _scrambleReady) {
      _pendingTapPointers.clear();
      _startInspection(now, effects);
      return effects;
    }

    if (!wasActive || _activePointers.isNotEmpty) {
      return effects;
    }

    if (_phase == TimerPhase.holding) {
      _holdingStartedAt = null;
      _transitionTo(
        _inspectionStartedAt != null ? TimerPhase.inspection : TimerPhase.idle,
      );
      return effects;
    }

    if (_phase == TimerPhase.ready) {
      _startSolve(now, effects);
      return effects;
    }

    return effects;
  }

  /// Handles a pointer cancel event (e.g. OS gesture interception).
  List<TimerEffect> onPointerCancel({
    required int pointerId,
    required Duration now,
  }) {
    if (_suppressedPointers.remove(pointerId)) {
      return const [];
    }
    if (_ignoredPointers.remove(pointerId)) {
      return const [];
    }

    _pendingTapPointers.remove(pointerId);
    final wasActive = _activePointers.remove(pointerId);

    if (!wasActive || _activePointers.isNotEmpty) {
      return const [];
    }

    if (_phase == TimerPhase.holding || _phase == TimerPhase.ready) {
      _holdingStartedAt = null;
      _transitionTo(
        _inspectionStartedAt != null ? TimerPhase.inspection : TimerPhase.idle,
      );
    }

    return const [];
  }

  /// Advances hold and inspection thresholds up to [now].
  List<TimerEffect> onTick(Duration now) {
    final effects = <TimerEffect>[];
    _advanceTimers(now, effects);
    return effects;
  }

  /// Completes the stopped phase once the solve has been saved.
  void onResultSaved() {
    if (_phase != TimerPhase.stopped) {
      return;
    }
    _resetSessionState(clearSuppressedPointers: false);
    _transitionTo(TimerPhase.idle);
  }

  /// Handles a system back action:
  /// - blocked while running
  /// - during inspection (or holding/ready with active inspection): cancels back
  ///   to idle while staying on the Timer screen and keeping the current scramble
  /// - otherwise: cancels and navigates Home
  List<TimerEffect> onBackPressed() {
    if (_phase == TimerPhase.running) {
      return const [];
    }

    final effects = <TimerEffect>[];
    final cancellingInspection =
        _inspectionStartedAt != null || _phase == TimerPhase.inspection;
    _disableWakelockIfNeeded(effects);
    _resetSessionState(clearSuppressedPointers: true);
    _transitionTo(TimerPhase.idle);
    if (!cancellingInspection) {
      effects.add(const NavigateHomeEffect());
    }
    return effects;
  }

  /// Handles app backgrounding; keeps running if solving, otherwise cancels to idle.
  List<TimerEffect> onAppBackgrounded() {
    if (_phase == TimerPhase.running) {
      _wasBackgroundedDuringSolve = true;
      return const [];
    }

    if (_phase == TimerPhase.idle || _phase == TimerPhase.stopped) {
      return const [];
    }

    final effects = <TimerEffect>[];
    _disableWakelockIfNeeded(effects);
    _resetSessionState(clearSuppressedPointers: true);
    _transitionTo(TimerPhase.idle);
    return effects;
  }

  /// Returns the active inspection penalty at [now] (or locked penalty once started).
  TimerPenalty inspectionPenaltyAt(Duration now) {
    if (_phase == TimerPhase.running || _phase == TimerPhase.stopped) {
      return _lockedInspectionPenalty;
    }
    final startedAt = _inspectionStartedAt;
    if (startedAt == null) {
      return TimerPenalty.none;
    }
    final elapsed = now - startedAt;
    if (elapsed > kInspectionDnfThreshold) {
      return TimerPenalty.dnf;
    }
    if (elapsed > kInspectionPlus2Threshold) {
      return TimerPenalty.plus2;
    }
    return TimerPenalty.none;
  }

  /// Returns remaining whole seconds (`15` down to `0`) while within 15.00 s inspection.
  int inspectionCountdownSecondsAt(Duration now) {
    final startedAt = _inspectionStartedAt;
    if (startedAt == null) {
      return kInspectionPlus2Threshold.inSeconds;
    }
    final remainingMs =
        kInspectionPlus2Threshold.inMilliseconds - (now - startedAt).inMilliseconds;
    if (remainingMs <= 0) {
      return 0;
    }
    return (remainingMs + 999) ~/ 1000;
  }

  /// Returns elapsed solve time at [now] while running, or the final elapsed time when stopped.
  Duration solveElapsedAt(Duration now) {
    if (_phase == TimerPhase.running && _solveStartedAt != null) {
      final elapsed = now - _solveStartedAt!;
      return elapsed.isNegative ? Duration.zero : elapsed;
    }
    if (_phase == TimerPhase.stopped) {
      return _lastSolveElapsed;
    }
    return Duration.zero;
  }

  void _startInspection(Duration now, List<TimerEffect> effects) {
    _inspectionStartedAt = now;
    _eightSecondAlertFired = false;
    _twelveSecondAlertFired = false;
    _lockedInspectionPenalty = TimerPenalty.none;
    _transitionTo(TimerPhase.inspection);
    _enableWakelockIfNeeded(effects);
  }

  void _startSolve(Duration now, List<TimerEffect> effects) {
    _lockedInspectionPenalty = inspectionPenaltyAt(now);
    _inspectionStartedAt = null;
    _holdingStartedAt = null;
    _solveStartedAt = now;
    _lastSolveElapsed = Duration.zero;
    _wasBackgroundedDuringSolve = false;
    _transitionTo(TimerPhase.running);
    _enableWakelockIfNeeded(effects);
    effects.add(const VibrateStartEffect());
  }

  List<TimerEffect> _stopSolve(Duration now) {
    final startedAt = _solveStartedAt;
    final elapsed = startedAt != null ? (now - startedAt) : Duration.zero;
    _lastSolveElapsed = elapsed.isNegative ? Duration.zero : elapsed;
    _activePointers.clear();
    _pendingTapPointers.clear();
    _ignoredPointers.clear();
    _transitionTo(TimerPhase.stopped);

    final effects = <TimerEffect>[
      const VibrateStopEffect(),
    ];
    _disableWakelockIfNeeded(effects);
    effects.add(
      SaveSolveEffect(
        elapsed: _lastSolveElapsed,
        inspectionPenalty: _lockedInspectionPenalty,
        wasBackgrounded: _wasBackgroundedDuringSolve,
      ),
    );
    return effects;
  }

  void _advanceTimers(Duration now, List<TimerEffect> effects) {
    if (_inspectionStartedAt != null &&
        (_phase == TimerPhase.inspection ||
            _phase == TimerPhase.holding ||
            _phase == TimerPhase.ready)) {
      _advanceInspection(now, effects);
    }

    if (_phase == TimerPhase.holding && _holdingStartedAt != null) {
      if (now - _holdingStartedAt! >= kHoldThreshold) {
        _transitionTo(TimerPhase.ready);
        effects.add(const VibrateReadyEffect());
      }
    }
  }

  void _advanceInspection(Duration now, List<TimerEffect> effects) {
    final startedAt = _inspectionStartedAt;
    if (startedAt == null) {
      return;
    }
    final elapsed = now - startedAt;

    if (!_eightSecondAlertFired && elapsed >= kInspectionAlertFirst) {
      _eightSecondAlertFired = true;
      _activeAlert = InspectionAlert.eightSeconds;
      effects.add(const InspectionAlertEffect(InspectionAlert.eightSeconds));
    }

    if (!_twelveSecondAlertFired && elapsed >= kInspectionAlertSecond) {
      _twelveSecondAlertFired = true;
      _activeAlert = InspectionAlert.twelveSeconds;
      effects.add(const InspectionAlertEffect(InspectionAlert.twelveSeconds));
    }
  }

  void _transitionTo(TimerPhase next) {
    if (_phase != next) {
      _phase = next;
      _activeAlert = null;
    }
  }

  void _enableWakelockIfNeeded(List<TimerEffect> effects) {
    if (!_wakelockActive) {
      _wakelockActive = true;
      effects.add(const EnableWakelockEffect());
    }
  }

  void _disableWakelockIfNeeded(List<TimerEffect> effects) {
    if (_wakelockActive) {
      _wakelockActive = false;
      effects.add(const DisableWakelockEffect());
    }
  }

  void _resetSessionState({required bool clearSuppressedPointers}) {
    _inspectionStartedAt = null;
    _holdingStartedAt = null;
    _solveStartedAt = null;
    _lastSolveElapsed = Duration.zero;
    _lockedInspectionPenalty = TimerPenalty.none;
    _eightSecondAlertFired = false;
    _twelveSecondAlertFired = false;
    _activeAlert = null;
    _wasBackgroundedDuringSolve = false;
    _activePointers.clear();
    _pendingTapPointers.clear();
    _ignoredPointers.clear();
    if (clearSuppressedPointers) {
      _suppressedPointers.clear();
    }
  }
}
