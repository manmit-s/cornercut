import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/core/utils/time_formatter.dart';
import 'package:chronospin/data/database/app_database.dart';
import 'package:chronospin/data/repositories/database_providers.dart';
import 'package:chronospin/data/repositories/solve_repository.dart';
import 'package:chronospin/features/home/home_providers.dart';
import 'package:chronospin/features/home/home_screen.dart';
import 'package:chronospin/features/profile/profile_screen.dart';
import 'package:chronospin/features/profile/widgets/solve_detail_sheet.dart';
import 'package:chronospin/features/timer/domain/scramble_service.dart';
import 'package:chronospin/features/timer/scramble_providers.dart';
import 'package:chronospin/features/timer/timer_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pumpHome(
  WidgetTester tester, {
  required AppDatabase db,
  required DateTime now,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        homeNowProvider.overrideWithValue(() => now),
        rawScrambleServiceProvider.overrideWithValue(FakeScrambleService()),
      ],
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        home: const HomeScreen(),
      ),
    ),
  );
  // Allow Drift streams to emit initial values without timing out on looping Lottie.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  late AppDatabase db;
  late SolveRepository repo;
  final now = DateTime(2026, 12, 27, 15, 0);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = SolveRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('empty state shows -- placeholders, 0 streak, Lottie, and Start solving', (
    tester,
  ) async {
    await _pumpHome(tester, db: db, now: now);

    expect(find.text('CornerCut'), findsOneWidget);
    expect(find.text('--'), findsNWidgets(2)); // Current Ao5 + Best single
    expect(find.text('0'), findsOneWidget); // Streak
    expect(
      find.text('No solves yet. Your times will show up here.'),
      findsOneWidget,
    );
    expect(find.text('Start solving'), findsOneWidget);
    expect(find.byType(Lottie), findsNWidgets(2));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('fewer than 5 solves show -- with remaining count, best single, and streak', (
    tester,
  ) async {
    await repo.saveSolve(
      rawMs: 14320,
      penalty: SolvePenalty.none,
      scramble: 'R U',
      createdAt: now.subtract(const Duration(days: 1, hours: 1)),
    );
    await repo.saveSolve(
      rawMs: 12100,
      penalty: SolvePenalty.none,
      scramble: 'L D',
      createdAt: now.subtract(const Duration(minutes: 2)),
    );

    await _pumpHome(tester, db: db, now: now);

    expect(find.text('--'), findsOneWidget); // Current Ao5
    expect(find.text('3 more solves for your first Ao5'), findsOneWidget);
    expect(find.text('12.10'), findsNWidgets(2)); // Best single + recent row
    expect(find.text('14.32'), findsOneWidget);
    expect(find.text('2 min ago'), findsOneWidget);
    expect(find.text('2'), findsOneWidget); // 2-day streak

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('5+ solves show Current Ao5, bracketed breakdown, and at most 5 recent solves', (
    tester,
  ) async {
    final timesMs = [16000, 9000, 10000, 10010, 10010, 15000];
    for (int i = 0; i < timesMs.length; i++) {
      await repo.saveSolve(
        rawMs: timesMs[i],
        penalty: SolvePenalty.none,
        scramble: 'R U$i',
        createdAt: now.subtract(Duration(minutes: 10 - i)),
      );
    }

    await _pumpHome(tester, db: db, now: now);

    expect(find.text('10.01'), findsNWidgets(3)); // Current Ao5 + 2 recent rows
    expect(find.text('(9.00) 10.00 10.01 10.01 (15.00)'), findsOneWidget);
    expect(find.text('9.00'), findsNWidgets(2)); // Best single + recent row
    // Oldest solve (16.00) is 6th, so not in the 5 recent solves list
    expect(find.text('16.00'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('5+ solves with 2 DNFs show DNF for Current Ao5 instead of --', (
    tester,
  ) async {
    final penalties = [
      SolvePenalty.none,
      SolvePenalty.none,
      SolvePenalty.none,
      SolvePenalty.dnf,
      SolvePenalty.dnf,
    ];
    for (int i = 0; i < penalties.length; i++) {
      await repo.saveSolve(
        rawMs: 11000 + i * 500,
        penalty: penalties[i],
        scramble: 'R U$i',
        createdAt: now.subtract(Duration(minutes: 5 - i)),
      );
    }

    await _pumpHome(tester, db: db, now: now);

    expect(find.text('DNF'), findsNWidgets(3)); // Hero Ao5 + 2 recent DNF rows
    expect(find.text('--'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('tapping recent solve opens SolveDetailSheet for penalty update and delete-undo', (
    tester,
  ) async {
    await repo.saveSolve(
      rawMs: 10000,
      penalty: SolvePenalty.none,
      scramble: "R U2 F' L D",
      createdAt: now.subtract(const Duration(minutes: 2)),
    );

    await _pumpHome(tester, db: db, now: now);

    await tester.tap(find.text('10.00').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(SolveDetailSheet), findsOneWidget);
    expect(find.text("R U2 F' L D"), findsOneWidget);

    await tester.tap(find.text('+2'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('12.00+'), findsWidgets);

    await tester.tap(find.text('Delete solve'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(SolveDetailSheet), findsNothing);
    expect(find.text('Solve deleted'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
    expect(
      find.text('No solves yet. Your times will show up here.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Undo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('12.00+'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('Start solving opens TimerScreen and avatar opens ProfileScreen', (
    tester,
  ) async {
    await _pumpHome(tester, db: db, now: now);

    await tester.tap(find.bySemanticsLabel('Profile'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(ProfileScreen), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    await tester.tap(find.text('Start solving'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(TimerScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });
}
