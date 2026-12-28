import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/core/utils/feedback_service.dart';
import 'package:chronospin/core/utils/time_formatter.dart';
import 'package:chronospin/data/database/app_database.dart';
import 'package:chronospin/data/models/solve.dart';
import 'package:chronospin/data/repositories/database_providers.dart';
import 'package:chronospin/data/repositories/solve_repository.dart';
import 'package:chronospin/features/timer/domain/scramble_service.dart';
import 'package:chronospin/features/timer/result_screen.dart';
import 'package:chronospin/features/timer/scramble_providers.dart';
import 'package:chronospin/features/timer/timer_providers.dart';
import 'package:chronospin/features/timer/timer_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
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

Future<void> _pumpResultScreen(
  WidgetTester tester, {
  required AppDatabase db,
  required StoppedSolvePayload payload,
  SolveRepository? solveRepoOverride,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        if (solveRepoOverride != null)
          solveRepositoryProvider.overrideWithValue(solveRepoOverride),
        rawScrambleServiceProvider.overrideWithValue(FakeScrambleService()),
        feedbackServiceProvider.overrideWithValue(_NoopFeedback()),
        wakelockServiceProvider.overrideWithValue(_NoopWakelock()),
      ],
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ResultScreen(solvePayload: payload),
                    ),
                  );
                },
                child: const Text('Open Result'),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('Open Result'));
  await tester.pumpAndSettle();
}

void main() {
  late AppDatabase db;
  late SolveRepository repo;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = SolveRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('displays new best badge, Ao5 delta, Ao5/Ao12, and updates penalty live', (
    tester,
  ) async {
    // Seed 5 prior solves: 10, 12, 11, 10, 15 -> Ao5 = 11.00, best = 10.00
    final baseTime = DateTime.utc(2026, 12, 27, 10, 0);
    final priorMs = [10000, 12000, 11000, 10000, 15000];
    for (int i = 0; i < priorMs.length; i++) {
      await repo.saveSolve(
        rawMs: priorMs[i],
        penalty: SolvePenalty.none,
        scramble: 'R U$i',
        createdAt: baseTime.add(Duration(minutes: i)),
      );
    }

    // 6th solve: 9.00s -> new best single!
    // Window [12, 11, 10, 15, 9] -> drop 9 and 15 -> avg(12, 11, 10) = 11.00 (delta 0.00)
    // Wait: use 12, 11, 10, 15, 9 -> let's use 10, 12, 11, 13, 15 (Ao5=12.00) or test 9.00 -> let's seed 12,11,10,15,9:
    // Actually let's verify exact math: prior = [10,12,11,10,15] Ao5=11.00; 6th = 9.00 -> window [12,11,10,15,9] -> 11.00 -> delta 0.00!
    // Better: prior = [10, 12, 11, 13, 15] -> Ao5 = 12.00; 6th = 9.00 -> window [12, 11, 13, 15, 9] -> 12.00!
    // Let's seed a solve where Ao5 improves:
    // Let's replace with rawMs 9740 after prior [15000, 10000, 12000, 11000, 13000] (Ao5 = 12.00):
    // Here prior was [10000, 12000, 11000, 10000, 15000] -> wait, window slides off first 10000:
    // If prior[0] = 15000, prior = [15, 10, 12, 11, 13] -> Ao5 = 12.00, best = 10.00.
    // 6th = 9.00 -> window [10, 12, 11, 13, 9] -> drop 9, 13 -> avg(10, 12, 11) = 11.00 -> delta = -1.00!
    final db2 = AppDatabase.forTesting(NativeDatabase.memory());
    final repo2 = SolveRepository(db2);
    final prior2 = [15000, 10000, 12000, 11000, 13000];
    for (int i = 0; i < prior2.length; i++) {
      await repo2.saveSolve(
        rawMs: prior2[i],
        penalty: SolvePenalty.none,
        scramble: 'R U$i',
        createdAt: baseTime.add(Duration(minutes: i)),
      );
    }
    final latest = await repo2.saveSolve(
      rawMs: 9000,
      penalty: SolvePenalty.none,
      scramble: "R U2 F' L D",
      createdAt: baseTime.add(const Duration(minutes: 6)),
    );

    await _pumpResultScreen(
      tester,
      db: db2,
      payload: StoppedSolvePayload(
        rawMs: latest.rawMs,
        penalty: latest.penalty,
        scramble: latest.scramble,
        wasBackgrounded: false,
        savedSolve: latest,
      ),
    );

    expect(find.text('9.00'), findsOneWidget);
    expect(find.text('New best'), findsOneWidget);
    expect(find.byType(Lottie), findsOneWidget);
    expect(find.text('-1.00 vs prev Ao5'), findsOneWidget);
    expect(find.text('11.00'), findsOneWidget); // current Ao5
    expect(find.text('--'), findsOneWidget); // Ao12 (< 12 solves)

    // Toggle +2 -> 11.00+ (no longer new best vs 10.00)
    await tester.tap(find.text('+2'));
    await tester.pumpAndSettle();

    expect(find.text('11.00+'), findsOneWidget);
    expect(find.text('New best'), findsNothing);
    // Window [10, 12, 11, 13, 11] -> drop 10, 13 -> avg(12, 11, 11) = 11.33 -> delta -0.67
    expect(find.text('-0.67 vs prev Ao5'), findsOneWidget);

    // Toggle DNF -> DNF
    await tester.tap(find.text('DNF'));
    await tester.pumpAndSettle();
    expect(find.text('DNF'), findsNWidgets(2)); // main result + DNF button

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await db2.close();
  });

  testWidgets('preselects inspection penalty, deletes with 5s Undo, and restores on Undo', (
    tester,
  ) async {
    final saved = await repo.saveSolve(
      rawMs: 12345,
      penalty: SolvePenalty.plus2,
      scramble: "F R U' R' F'",
    );

    await _pumpResultScreen(
      tester,
      db: db,
      payload: StoppedSolvePayload(
        rawMs: saved.rawMs,
        penalty: saved.penalty,
        scramble: saved.scramble,
        wasBackgrounded: false,
        savedSolve: saved,
      ),
    );

    expect(find.text('14.34+'), findsOneWidget);

    await tester.tap(find.text('Delete solve'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Returned to parent route and showing animated Undo toast
    expect(find.text('Open Result'), findsOneWidget);
    expect(find.text('Solve deleted'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
    expect(await repo.getActiveSolves(), isEmpty);

    await tester.tap(find.text('Undo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final restored = await repo.getActiveSolves();
    expect(restored.length, 1);
    expect(restored.single.id, saved.id);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('save failure shows error message and retries successfully', (
    tester,
  ) async {
    final flakyRepo = _FailingOnceSolveRepository(db);

    await _pumpResultScreen(
      tester,
      db: db,
      solveRepoOverride: flakyRepo,
      payload: StoppedSolvePayload(
        rawMs: 14320,
        penalty: SolvePenalty.none,
        scramble: "R U2 F' L D",
        wasBackgrounded: false,
        saveError: StateError('Simulated disk write failure'),
      ),
    );

    expect(find.text("Couldn't save this solve. Try again."), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);

    flakyRepo.shouldFail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't save this solve. Try again."), findsNothing);
    expect((await repo.getActiveSolves()).length, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('Next solve navigates to TimerScreen and Done pops back', (
    tester,
  ) async {
    final saved = await repo.saveSolve(
      rawMs: 10500,
      penalty: SolvePenalty.none,
      scramble: 'R U',
    );

    await _pumpResultScreen(
      tester,
      db: db,
      payload: StoppedSolvePayload(
        rawMs: saved.rawMs,
        penalty: saved.penalty,
        scramble: saved.scramble,
        wasBackgrounded: false,
        savedSolve: saved,
      ),
    );

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Open Result'), findsOneWidget);

    // Reopen and tap Next solve -> TimerScreen
    await tester.tap(find.text('Open Result'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next solve'));
    await tester.pumpAndSettle();

    expect(find.byType(TimerScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });
}
