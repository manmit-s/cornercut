import 'dart:async';

import 'package:cornercut/core/utils/feedback_service.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/models/solve.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/data/repositories/settings_repository.dart';
import 'package:cornercut/data/repositories/solve_repository.dart';
import 'package:cornercut/features/timer/domain/scramble_service.dart';
import 'package:cornercut/features/timer/scramble_providers.dart';
import 'package:cornercut/features/timer/timer_providers.dart';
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

  void advance(Duration delta) => _elapsed += delta;
}

class _NoopFeedback implements FeedbackService {
  @override
  Future<void> vibrateReady() async {}

  @override
  Future<void> vibrateStart() async {}

  @override
  Future<void> vibrateStop() async {}

  @override
  Future<void> vibrateInspectionAlert() async {}

  @override
  Future<void> announce(BuildContext context, String message) async {}
}

class _NoopWakelock implements WakelockService {
  @override
  Future<void> enable() async {}

  @override
  Future<void> disable() async {}
}

class _ControlledSolveRepository extends SolveRepository {
  _ControlledSolveRepository(super.db);

  final List<({String? id, String event, int rawMs, SolvePenalty penalty, String scramble, Completer<Solve> gate})>
      saveCalls = [];
  final List<({String id, SolvePenalty penalty})> updatePenaltyCalls = [];
  final List<String> softDeleteCalls = [];
  bool failNextSave = false;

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
    final gate = Completer<Solve>();
    saveCalls.add((
      id: id,
      event: event,
      rawMs: rawMs,
      penalty: penalty,
      scramble: scramble,
      gate: gate,
    ));
    if (failNextSave) {
      failNextSave = false;
      throw StateError('disk full');
    }
    final solve = await gate.future;
    return super.saveSolve(
      id: solve.id,
      event: solve.event,
      rawMs: solve.rawMs,
      penalty: solve.penalty,
      scramble: solve.scramble,
      comment: comment,
      createdAt: solve.createdAt,
    );
  }

  @override
  Future<Solve?> updatePenalty(String id, SolvePenalty penalty) {
    updatePenaltyCalls.add((id: id, penalty: penalty));
    return super.updatePenalty(id, penalty);
  }

  @override
  Future<void> softDeleteSolve(String id) {
    softDeleteCalls.add(id);
    return super.softDeleteSolve(id);
  }

  void completeSave(int index) {
    final call = saveCalls[index];
    final now = DateTime.now().toUtc();
    call.gate.complete(
      Solve(
        id: call.id ?? 'solve-$index',
        event: call.event,
        rawMs: call.rawMs,
        penalty: call.penalty,
        scramble: call.scramble,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }
}

Future<void> _runAndStopSolve(
  TimerController controller,
  _FakeClock clock, {
  required int durationMs,
}) async {
  // Start hold (inspection disabled for crisp flow)
  controller.onPointerDown(pointerId: 1, isSystemEdge: false);
  clock.advance(const Duration(milliseconds: 300));
  controller.onPointerUp(pointerId: 1);
  // Running
  clock.advance(Duration(milliseconds: durationMs));
  controller.onPointerDown(pointerId: 2, isSystemEdge: false);
  controller.onPointerUp(pointerId: 2);
}

Future<void> _flushMicrotasks() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

void main() {
  late AppDatabase db;
  late _FakeClock clock;
  late _ControlledSolveRepository repo;
  late SettingsRepository settingsRepo;
  late ProviderContainer container;
  ProviderSubscription<TimerViewState>? timerSub;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = _ControlledSolveRepository(db);
    settingsRepo = SettingsRepository(db);
    await settingsRepo.setInspectionEnabled(false);
    clock = _FakeClock();

    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        solveRepositoryProvider.overrideWithValue(repo),
        timerClockProvider.overrideWithValue(clock),
        feedbackServiceProvider.overrideWithValue(_NoopFeedback()),
        wakelockServiceProvider.overrideWithValue(_NoopWakelock()),
        rawScrambleServiceProvider.overrideWithValue(FakeScrambleService()),
      ],
    );

    // Keep streams and controllers active during the test.
    container.listen(settingsStreamProvider, (_, _) {});
    container.listen(activeEventProvider, (_, _) {});
    await container.read(settingsStreamProvider.future).timeout(const Duration(seconds: 3));
    await container.read(scrambleControllerProvider.future).timeout(const Duration(seconds: 3));
    timerSub = container.listen(timerControllerProvider, (_, _) {});
    await _flushMicrotasks();
  });

  tearDown(() async {
    timerSub?.close();
    container.dispose();
    await db.close();
  });

  test('toggling +2 while initial save is in flight avoids duplicates and keeps +2', () async {
    final controller = container.read(timerControllerProvider.notifier);
    await _runAndStopSolve(controller, clock, durationMs: 8450);

    expect(repo.saveCalls.length, 1);

    // User immediately taps +2 before initial DB write returns.
    final toggleFuture = controller.toggleLastSolvePenalty(SolvePenalty.plus2);
    await _flushMicrotasks();

    // Must NOT trigger a second duplicate saveSolve while initial save is in flight.
    expect(repo.saveCalls.length, 1);
    expect(container.read(timerControllerProvider).lastSolve?.penalty, SolvePenalty.plus2);

    // Initial write finally resolves.
    repo.completeSave(0);
    await toggleFuture;
    await _flushMicrotasks();

    final last = container.read(timerControllerProvider).lastSolve;
    expect(last, isNotNull);
    expect(last!.penalty, SolvePenalty.plus2);
    expect(last.savedSolve?.penalty, SolvePenalty.plus2);

    final rows = await repo.getAllActiveSolves();
    expect(rows.length, 1);
    expect(rows.single.penalty, SolvePenalty.plus2);
  });

  test('deleting lastSolve while initial save is in flight does not resurrect and soft-deletes once saved', () async {
    final controller = container.read(timerControllerProvider.notifier);
    await _runAndStopSolve(controller, clock, durationMs: 9100);

    expect(repo.saveCalls.length, 1);

    await controller.deleteLastSolve();
    expect(container.read(timerControllerProvider).lastSolve, isNull);

    // Initial save finishes after user already deleted the solve.
    repo.completeSave(0);
    await _flushMicrotasks();

    expect(container.read(timerControllerProvider).lastSolve, isNull);
    expect(repo.softDeleteCalls.length, 1);
    expect(await repo.getAllActiveSolves(), isEmpty);
  });

  test('saves under the original event even if activeEvent changes while saving or before retry', () async {
    final controller = container.read(timerControllerProvider.notifier);
    repo.failNextSave = true;

    await _runAndStopSolve(controller, clock, durationMs: 11200);
    await _flushMicrotasks();

    expect(repo.saveCalls.length, 1);
    expect(repo.saveCalls[0].event, '333');
    expect(container.read(timerControllerProvider).lastSolve?.saveError, isNotNull);

    // User switches event to 2x2 before tapping retry.
    await settingsRepo.setActiveEvent('222');
    await _flushMicrotasks();
    expect(container.read(activeEventProvider).id, '222');

    // Retry must still save under '333'.
    final retryFuture = controller.retryLastSolveSave();
    await _flushMicrotasks();
    expect(repo.saveCalls.length, 2);
    expect(repo.saveCalls[1].event, '333');

    repo.completeSave(1);
    await retryFuture;
    await _flushMicrotasks();

    final rows = await repo.getAllActiveSolves();
    expect(rows.length, 1);
    expect(rows.single.event, '333');
  });

  test('scramble changes during a running solve do not overwrite the solve scramble', () async {
    final controller = container.read(timerControllerProvider.notifier);
    final originalScramble = await container.read(scrambleControllerProvider.future);

    controller.onPointerDown(pointerId: 1, isSystemEdge: false);
    clock.advance(const Duration(milliseconds: 300));
    controller.onPointerUp(pointerId: 1);

    // Simulate an external scramble refresh / event change while timer is running.
    await container.read(scrambleControllerProvider.notifier).loadNext();
    await _flushMicrotasks();

    clock.advance(const Duration(milliseconds: 7300));
    controller.onPointerDown(pointerId: 2, isSystemEdge: false);
    controller.onPointerUp(pointerId: 2);

    expect(repo.saveCalls.length, 1);
    expect(repo.saveCalls[0].scramble, originalScramble);

    repo.completeSave(0);
    await _flushMicrotasks();
  });

  test('disposing TimerController while save is in flight does not throw', () async {
    final controller = container.read(timerControllerProvider.notifier);
    await _runAndStopSolve(controller, clock, durationMs: 6500);
    expect(repo.saveCalls.length, 1);

    // Dispose controller before save completes.
    timerSub?.close();
    timerSub = null;
    container.invalidate(timerControllerProvider);
    await _flushMicrotasks();

    repo.completeSave(0);
    await _flushMicrotasks();
  });
}
