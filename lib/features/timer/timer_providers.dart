import 'dart:async';

import 'package:cornercut/core/utils/feedback_service.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/data/models/solve.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/features/timer/domain/timer_state.dart';
import 'package:cornercut/features/timer/domain/timer_state_machine.dart';
import 'package:cornercut/features/timer/scramble_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

/// Clock source abstraction for deterministic testing of [TimerController].
abstract class TimerClock {
  Duration get elapsed;
  void start();
}

/// Production [TimerClock] backed by Dart's monotonic [Stopwatch].
class StopwatchTimerClock implements TimerClock {
  final Stopwatch _stopwatch = Stopwatch();

  @override
  Duration get elapsed => _stopwatch.elapsed;

  @override
  void start() {
    if (!_stopwatch.isRunning) {
      _stopwatch.start();
    }
  }
}

final feedbackServiceProvider = Provider<FeedbackService>((ref) {
  return const DeviceFeedbackService();
});

final wakelockServiceProvider = Provider<WakelockService>((ref) {
  return const DeviceWakelockService();
});

final timerClockProvider = Provider<TimerClock>((ref) {
  return StopwatchTimerClock();
});

/// Completed solve payload displayed inline on [TimerScreen] (or Keep/Discard prompt).
class StoppedSolvePayload {
  final String? clientId;
  final String event;
  final int rawMs;
  final SolvePenalty penalty;
  final String scramble;
  final bool wasBackgrounded;
  final Solve? savedSolve;
  final Object? saveError;

  const StoppedSolvePayload({
    this.clientId,
    this.event = '333',
    required this.rawMs,
    required this.penalty,
    required this.scramble,
    required this.wasBackgrounded,
    this.savedSolve,
    this.saveError,
  });

  StoppedSolvePayload copyWith({
    String? clientId,
    String? event,
    int? rawMs,
    SolvePenalty? penalty,
    String? scramble,
    bool? wasBackgrounded,
    Solve? savedSolve,
    Object? saveError,
    bool clearSaveError = false,
  }) {
    return StoppedSolvePayload(
      clientId: clientId ?? this.clientId,
      event: event ?? this.event,
      rawMs: rawMs ?? this.rawMs,
      penalty: penalty ?? this.penalty,
      scramble: scramble ?? this.scramble,
      wasBackgrounded: wasBackgrounded ?? this.wasBackgrounded,
      savedSolve: savedSolve ?? this.savedSolve,
      saveError: clearSaveError ? null : (saveError ?? this.saveError),
    );
  }
}

/// Immutable UI snapshot rendered by [TimerScreen] and [TimerReadout].
class TimerViewState {
  final TimerPhase phase;
  final bool inspectionEnabled;
  final bool scrambleReady;
  final int inspectionCountdownSeconds;
  final TimerPenalty inspectionPenalty;
  final InspectionAlert? activeAlert;
  final Duration solveElapsed;
  final StoppedSolvePayload? pendingBackgroundPrompt;
  final StoppedSolvePayload? completedSolve;
  final StoppedSolvePayload? lastSolve;
  final bool shouldNavigateHome;

  const TimerViewState({
    required this.phase,
    required this.inspectionEnabled,
    required this.scrambleReady,
    required this.inspectionCountdownSeconds,
    required this.inspectionPenalty,
    required this.activeAlert,
    required this.solveElapsed,
    this.pendingBackgroundPrompt,
    this.completedSolve,
    this.lastSolve,
    this.shouldNavigateHome = false,
  });

  factory TimerViewState.initial({
    required bool inspectionEnabled,
    required bool scrambleReady,
  }) {
    return TimerViewState(
      phase: TimerPhase.idle,
      inspectionEnabled: inspectionEnabled,
      scrambleReady: scrambleReady,
      inspectionCountdownSeconds: kInspectionPlus2Threshold.inSeconds,
      inspectionPenalty: TimerPenalty.none,
      activeAlert: null,
      solveElapsed: Duration.zero,
    );
  }

  TimerViewState copyWith({
    TimerPhase? phase,
    bool? inspectionEnabled,
    bool? scrambleReady,
    int? inspectionCountdownSeconds,
    TimerPenalty? inspectionPenalty,
    InspectionAlert? activeAlert,
    bool clearActiveAlert = false,
    Duration? solveElapsed,
    StoppedSolvePayload? pendingBackgroundPrompt,
    bool clearPendingBackgroundPrompt = false,
    StoppedSolvePayload? completedSolve,
    bool clearCompletedSolve = false,
    StoppedSolvePayload? lastSolve,
    bool clearLastSolve = false,
    bool? shouldNavigateHome,
  }) {
    return TimerViewState(
      phase: phase ?? this.phase,
      inspectionEnabled: inspectionEnabled ?? this.inspectionEnabled,
      scrambleReady: scrambleReady ?? this.scrambleReady,
      inspectionCountdownSeconds:
          inspectionCountdownSeconds ?? this.inspectionCountdownSeconds,
      inspectionPenalty: inspectionPenalty ?? this.inspectionPenalty,
      activeAlert:
          clearActiveAlert ? null : (activeAlert ?? this.activeAlert),
      solveElapsed: solveElapsed ?? this.solveElapsed,
      pendingBackgroundPrompt: clearPendingBackgroundPrompt
          ? null
          : (pendingBackgroundPrompt ?? this.pendingBackgroundPrompt),
      completedSolve: clearCompletedSolve
          ? null
          : (completedSolve ?? this.completedSolve),
      lastSolve: clearLastSolve ? null : (lastSolve ?? this.lastSolve),
      shouldNavigateHome: shouldNavigateHome ?? this.shouldNavigateHome,
    );
  }
}

/// Bridges [TimerStateMachine], [TimerClock], [WakelockService], and [SolveRepository].
///
/// Results stay inline on [TimerScreen] so cubers can adjust penalties, comment,
/// delete, or immediately start the next solve with zero redundant navigation.
class TimerController extends Notifier<TimerViewState> {
  static const Duration _tickInterval = Duration(milliseconds: 16);
  static const Uuid _uuid = Uuid();

  late TimerStateMachine _machine;
  Timer? _ticker;
  BuildContext? _announcementContext;
  String? _activeScramble;
  final Set<String> _inFlightSaveIds = <String>{};
  final Set<String> _deletedClientIds = <String>{};

  @override
  TimerViewState build() {
    final clock = ref.read(timerClockProvider)..start();
    final settingsAsync = ref.read(settingsStreamProvider);
    final inspectionEnabled = settingsAsync.value?.inspectionEnabled ?? true;
    final scrambleAsync = ref.read(scrambleControllerProvider);
    _activeScramble = scrambleAsync.value;
    final scrambleReady =
        scrambleAsync.hasValue && (_activeScramble?.isNotEmpty ?? false);

    _machine = TimerStateMachine(
      inspectionEnabled: inspectionEnabled,
      scrambleReady: scrambleReady,
    );

    ref.listen(settingsStreamProvider, (_, next) {
      final enabled = next.value?.inspectionEnabled;
      if (enabled != null) {
        _machine.setInspectionEnabled(enabled);
        _syncState(clock.elapsed);
      }
    });

    ref.listen(activeEventProvider, (previous, next) {
      if (previous != null && previous != next) {
        final last = state.lastSolve;
        final hasUnsaved = last != null &&
            (last.saveError != null ||
                (last.clientId != null &&
                    _inFlightSaveIds.contains(last.clientId)));
        if (_machine.phase == TimerPhase.idle && !hasUnsaved) {
          state = state.copyWith(clearLastSolve: true);
        }
      }
    });

    ref.listen(scrambleControllerProvider, (_, next) {
      final ready = next.hasValue && (next.value?.isNotEmpty ?? false);
      if (_machine.phase == TimerPhase.idle) {
        _activeScramble = next.value;
      }
      _machine.setScrambleReady(ready);
      _syncState(clock.elapsed);
    });

    final wakelock = ref.read(wakelockServiceProvider);
    ref.onDispose(() {
      _ticker?.cancel();
      _ticker = null;
      unawaited(wakelock.disable());
    });

    return TimerViewState.initial(
      inspectionEnabled: inspectionEnabled,
      scrambleReady: scrambleReady,
    );
  }

  /// Attaches a mounted [BuildContext] for screen-reader announcements.
  void attachContext(BuildContext context) {
    _announcementContext = context;
  }

  void onPointerDown({
    required int pointerId,
    required bool isSystemEdge,
  }) {
    final now = ref.read(timerClockProvider).elapsed;
    final effects = _machine.onPointerDown(
      pointerId: pointerId,
      now: now,
      isSystemEdge: isSystemEdge,
    );
    _handleEffects(effects, now);
    _ensureTickerState();
    _syncState(now);
  }

  void onPointerUp({required int pointerId}) {
    final now = ref.read(timerClockProvider).elapsed;
    final effects = _machine.onPointerUp(pointerId: pointerId, now: now);
    _handleEffects(effects, now);
    _ensureTickerState();
    _syncState(now);
  }

  void onPointerCancel({required int pointerId}) {
    final now = ref.read(timerClockProvider).elapsed;
    final effects = _machine.onPointerCancel(pointerId: pointerId, now: now);
    _handleEffects(effects, now);
    _ensureTickerState();
    _syncState(now);
  }

  void onBackPressed() {
    final now = ref.read(timerClockProvider).elapsed;
    final effects = _machine.onBackPressed();
    _handleEffects(effects, now);
    _ensureTickerState();
    _syncState(now);
  }

  void onAppBackgrounded() {
    final now = ref.read(timerClockProvider).elapsed;
    final effects = _machine.onAppBackgrounded();
    _handleEffects(effects, now);
    _ensureTickerState();
    _syncState(now);
  }

  /// Requests a fresh scramble when not actively running a solve.
  Future<void> refreshScramble() async {
    if (_machine.phase == TimerPhase.running) {
      return;
    }
    await ref.read(scrambleControllerProvider.notifier).loadNext();
  }

  /// Applies a validated user-provided scramble when not actively running a solve.
  void setCustomScramble(String scramble, {String? svg}) {
    if (_machine.phase == TimerPhase.running) {
      return;
    }
    ref
        .read(scrambleControllerProvider.notifier)
        .setCustomScramble(scramble, svg: svg);
  }

  /// Toggles `+2` or `DNF` on the inline last solve (tapping the active penalty clears to `none`).
  Future<void> toggleLastSolvePenalty(SolvePenalty target) async {
    final current = state.lastSolve;
    if (current == null) {
      return;
    }
    final nextPenalty =
        current.penalty == target ? SolvePenalty.none : target;
    state = state.copyWith(lastSolve: current.copyWith(penalty: nextPenalty));

    final saved = current.savedSolve;
    if (saved == null) {
      if (current.clientId != null &&
          _inFlightSaveIds.contains(current.clientId)) {
        // Initial save is still running; _persistAndFinish will apply nextPenalty.
        return;
      }
      await retryLastSolveSave();
      return;
    }

    try {
      final updated = await ref
          .read(solveRepositoryProvider)
          .updatePenalty(saved.id, nextPenalty);
      if (!ref.mounted) {
        return;
      }
      if (updated != null && state.lastSolve?.savedSolve?.id == saved.id) {
        state = state.copyWith(
          lastSolve: state.lastSolve!.copyWith(
            penalty: updated.penalty,
            savedSolve: updated,
            clearSaveError: true,
          ),
        );
      }
    } catch (error) {
      if (ref.mounted && state.lastSolve?.savedSolve?.id == saved.id) {
        state = state.copyWith(
          lastSolve: state.lastSolve!.copyWith(saveError: error),
        );
      }
    }
  }

  /// Updates (or clears when blank) the note/comment on the inline last solve.
  Future<void> updateLastSolveComment(String? comment) async {
    final current = state.lastSolve;
    final saved = current?.savedSolve;
    if (current == null || saved == null) {
      return;
    }
    final updated = await ref
        .read(solveRepositoryProvider)
        .updateComment(saved.id, comment);
    if (!ref.mounted) {
      return;
    }
    if (updated != null && state.lastSolve?.savedSolve?.id == saved.id) {
      state = state.copyWith(
        lastSolve: state.lastSolve!.copyWith(savedSolve: updated),
      );
    }
  }

  /// Retries persisting the last solve when the initial write failed.
  Future<void> retryLastSolveSave() async {
    final current = state.lastSolve;
    if (current == null) {
      return;
    }
    final clientId = current.clientId ?? _uuid.v4();
    if (_inFlightSaveIds.contains(clientId)) {
      return;
    }

    _inFlightSaveIds.add(clientId);
    final solveRepo = ref.read(solveRepositoryProvider);
    try {
      final saved = await solveRepo.saveSolve(
        id: clientId,
        event: current.event,
        rawMs: current.rawMs,
        penalty: current.penalty,
        scramble: current.scramble,
      );
      final wasDeleted = _deletedClientIds.remove(clientId);
      if (wasDeleted) {
        await solveRepo.softDeleteSolve(saved.id);
        return;
      }
      if (!ref.mounted) {
        return;
      }
      final latest = state.lastSolve;
      final isSame = latest != null &&
          (latest.clientId != null
              ? latest.clientId == clientId
              : identical(latest, current));
      if (!isSame) {
        return;
      }
      Solve resolved = saved;
      final latestPenalty = latest.penalty;
      if (latestPenalty != current.penalty) {
        final updated = await solveRepo.updatePenalty(saved.id, latestPenalty);
        if (updated != null) {
          resolved = updated;
        }
      }
      if (!ref.mounted ||
          (state.lastSolve?.clientId != null &&
              state.lastSolve?.clientId != clientId)) {
        return;
      }
      state = state.copyWith(
        lastSolve: latest.copyWith(
          clientId: clientId,
          penalty: resolved.penalty,
          savedSolve: resolved,
          clearSaveError: true,
        ),
      );
    } catch (error) {
      if (ref.mounted &&
          (state.lastSolve?.clientId == current.clientId ||
              identical(state.lastSolve, current))) {
        state = state.copyWith(
          lastSolve: state.lastSolve!.copyWith(
            clientId: clientId,
            saveError: error,
          ),
        );
      }
    } finally {
      _inFlightSaveIds.remove(clientId);
    }
  }

  /// Soft-deletes the inline last solve and returns it for optional 5 s Undo.
  Future<Solve?> deleteLastSolve() async {
    final current = state.lastSolve;
    if (current == null) {
      return null;
    }
    final saved = current.savedSolve;
    final clientId = current.clientId;
    state = state.copyWith(clearLastSolve: true);
    if (saved == null) {
      if (clientId != null && _inFlightSaveIds.contains(clientId)) {
        _deletedClientIds.add(clientId);
      }
      return null;
    }
    await ref.read(solveRepositoryProvider).softDeleteSolve(saved.id);
    return saved;
  }

  /// Restores a previously deleted solve and shows it inline again.
  Future<void> restoreLastSolve(Solve solve) async {
    await ref.read(solveRepositoryProvider).restoreSolve(solve.id);
    if (!ref.mounted) {
      return;
    }
    state = state.copyWith(
      lastSolve: StoppedSolvePayload(
        clientId: solve.id,
        event: solve.event,
        rawMs: solve.rawMs,
        penalty: solve.penalty,
        scramble: solve.scramble,
        wasBackgrounded: false,
        savedSolve: solve,
      ),
    );
  }

  /// Saves a solve that was flagged for backgrounding when the user taps Keep.
  Future<void> keepBackgroundedSolve() async {
    final pending = state.pendingBackgroundPrompt;
    if (pending == null) {
      return;
    }
    state = state.copyWith(clearPendingBackgroundPrompt: true);
    await _persistAndFinish(pending);
  }

  /// Discards a solve that was flagged for backgrounding and resets to idle.
  void discardBackgroundedSolve() {
    state = state.copyWith(clearPendingBackgroundPrompt: true);
    _machine.onResultSaved();
    unawaited(ref.read(scrambleControllerProvider.notifier).loadNext());
    _syncState(ref.read(timerClockProvider).elapsed);
  }

  /// Clears navigation side-effect tokens once the screen has acted on them.
  void acknowledgeNavigation() {
    state = state.copyWith(
      clearCompletedSolve: true,
      shouldNavigateHome: false,
    );
  }

  void _ensureTickerState() {
    final needsTicker = _machine.phase == TimerPhase.inspection ||
        _machine.phase == TimerPhase.holding ||
        _machine.phase == TimerPhase.ready ||
        _machine.phase == TimerPhase.running;

    if (needsTicker && _ticker == null) {
      _ticker = Timer.periodic(_tickInterval, (_) => _onTick());
    } else if (!needsTicker && _ticker != null) {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  void _onTick() {
    final now = ref.read(timerClockProvider).elapsed;
    final effects = _machine.onTick(now);
    _handleEffects(effects, now);
    _ensureTickerState();
    _syncState(now);
  }

  void _handleEffects(List<TimerEffect> effects, Duration now) {
    if (effects.isEmpty) {
      return;
    }
    final feedback = ref.read(feedbackServiceProvider);
    final wakelock = ref.read(wakelockServiceProvider);
    final ctx = _announcementContext;

    for (final effect in effects) {
      switch (effect) {
        case EnableWakelockEffect():
          unawaited(wakelock.enable());
        case DisableWakelockEffect():
          unawaited(wakelock.disable());
        case VibrateReadyEffect():
          unawaited(feedback.vibrateReady());
        case VibrateStartEffect():
          unawaited(feedback.vibrateStart());
        case VibrateStopEffect():
          unawaited(feedback.vibrateStop());
        case InspectionAlertEffect(:final alert):
          unawaited(feedback.vibrateInspectionAlert());
          if (ctx != null && ctx.mounted) {
            final text = alert == InspectionAlert.eightSeconds
                ? '8 seconds'
                : '12 seconds';
            unawaited(feedback.announce(ctx, text));
          }
        case SaveSolveEffect():
          final penalty = _mapPenalty(effect.inspectionPenalty);
          final scramble = _activeScramble ?? '';
          final eventId = ref.read(activeEventProvider).id;
          final payload = StoppedSolvePayload(
            clientId: _uuid.v4(),
            event: eventId,
            rawMs: effect.elapsed.inMilliseconds,
            penalty: penalty,
            scramble: scramble,
            wasBackgrounded: effect.wasBackgrounded,
          );
          if (ctx != null && ctx.mounted) {
            final formatted = formatSingle(payload.rawMs, payload.penalty);
            unawaited(feedback.announce(ctx, formatted));
          }
          if (effect.wasBackgrounded) {
            state = state.copyWith(pendingBackgroundPrompt: payload);
          } else {
            // Immediately display final time inline while saving asynchronously.
            state = state.copyWith(lastSolve: payload);
            unawaited(_persistAndFinish(payload));
          }
        case NavigateHomeEffect():
          state = state.copyWith(shouldNavigateHome: true);
      }
    }
  }

  Future<void> _persistAndFinish(StoppedSolvePayload payload) async {
    final clientId = payload.clientId ?? _uuid.v4();
    final solveRepo = ref.read(solveRepositoryProvider);
    _inFlightSaveIds.add(clientId);

    Solve? saved;
    Object? saveError;
    try {
      saved = await solveRepo.saveSolve(
        id: clientId,
        event: payload.event,
        rawMs: payload.rawMs,
        penalty: payload.penalty,
        scramble: payload.scramble,
      );
    } catch (error) {
      saveError = error;
    } finally {
      _inFlightSaveIds.remove(clientId);
    }

    var wasDeleted = _deletedClientIds.remove(clientId);
    if (wasDeleted && saved != null) {
      try {
        await solveRepo.softDeleteSolve(saved.id);
      } catch (_) {
        // Leave state cleared even if soft-delete cleanup fails.
      }
    }

    _machine.onResultSaved();

    if (!ref.mounted) {
      return;
    }

    _activeScramble = ref.read(scrambleControllerProvider).value;
    unawaited(ref.read(scrambleControllerProvider.notifier).loadNext());

    if (wasDeleted) {
      _syncState(ref.read(timerClockProvider).elapsed);
      return;
    }

    final latest = state.lastSolve;
    final isSameLast = latest != null && latest.clientId == clientId;
    final effectivePenalty = isSameLast ? latest.penalty : payload.penalty;

    if (saved != null && effectivePenalty != payload.penalty) {
      try {
        final updated = await solveRepo.updatePenalty(
          saved.id,
          effectivePenalty,
        );
        if (updated != null) {
          saved = updated;
        }
      } catch (error) {
        saveError = error;
      }
    }

    // Re-check deletion in case user deleted during the penalty follow-up write.
    wasDeleted = _deletedClientIds.remove(clientId);
    if (wasDeleted) {
      if (saved != null) {
        try {
          await solveRepo.softDeleteSolve(saved.id);
        } catch (_) {}
      }
      if (ref.mounted) {
        _syncState(ref.read(timerClockProvider).elapsed);
      }
      return;
    }

    if (!ref.mounted) {
      return;
    }

    final completed = StoppedSolvePayload(
      clientId: clientId,
      event: payload.event,
      rawMs: payload.rawMs,
      penalty: effectivePenalty,
      scramble: payload.scramble,
      wasBackgrounded: payload.wasBackgrounded,
      savedSolve: saved,
      saveError: saveError,
    );

    final stillSameLast = state.lastSolve?.clientId == clientId;
    state = state.copyWith(
      completedSolve: completed,
      lastSolve: (stillSameLast || payload.wasBackgrounded)
          ? completed
          : state.lastSolve,
    );
    _syncState(ref.read(timerClockProvider).elapsed);
  }

  void _syncState(Duration now) {
    state = state.copyWith(
      phase: _machine.phase,
      inspectionEnabled: _machine.inspectionEnabled,
      scrambleReady: _machine.scrambleReady,
      inspectionCountdownSeconds: _machine.inspectionCountdownSecondsAt(now),
      inspectionPenalty: _machine.inspectionPenaltyAt(now),
      activeAlert: _machine.activeAlert,
      clearActiveAlert: _machine.activeAlert == null,
      solveElapsed: _machine.solveElapsedAt(now),
    );
  }

  static SolvePenalty _mapPenalty(TimerPenalty penalty) {
    return switch (penalty) {
      TimerPenalty.none => SolvePenalty.none,
      TimerPenalty.plus2 => SolvePenalty.plus2,
      TimerPenalty.dnf => SolvePenalty.dnf,
    };
  }
}

final timerControllerProvider =
    NotifierProvider.autoDispose<TimerController, TimerViewState>(
  TimerController.new,
);
