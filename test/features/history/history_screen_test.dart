import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/data/repositories/solve_repository.dart';
import 'package:cornercut/features/history/history_screen.dart';
import 'package:cornercut/features/profile/widgets/solve_detail_sheet.dart';
import 'package:cornercut/features/timer/domain/scramble_service.dart';
import 'package:cornercut/features/timer/scramble_providers.dart';
import 'package:cornercut/features/timer/widgets/scramble_net.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pumpHistory(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        rawScrambleServiceProvider.overrideWithValue(FakeScrambleService()),
      ],
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        home: const HistoryScreen(),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 80));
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

  testWidgets('empty state renders Start solving prompt', (tester) async {
    await _pumpHistory(tester, db);
    expect(find.text('No solves yet'), findsOneWidget);
    expect(find.text('Start solving'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('renders summary strip, sparkline, 3-col grid, search, filters, list mode, and detail sheet', (
    tester,
  ) async {
    final now = DateTime.now();
    await repo.saveSolve(
      rawMs: 14000,
      penalty: SolvePenalty.none,
      scramble: 'R U',
      comment: 'slow cross',
      createdAt: now.subtract(const Duration(minutes: 10)),
    );
    await repo.saveSolve(
      rawMs: 9500,
      penalty: SolvePenalty.none,
      scramble: 'F R U',
      comment: 'PLL skip',
      createdAt: now.subtract(const Duration(minutes: 8)),
    );
    await repo.saveSolve(
      rawMs: 11200,
      penalty: SolvePenalty.plus2,
      scramble: 'L D',
      createdAt: now.subtract(const Duration(minutes: 5)),
    );
    await repo.saveSolve(
      rawMs: 12500,
      penalty: SolvePenalty.dnf,
      scramble: 'B2 U',
      createdAt: now.subtract(const Duration(minutes: 2)),
    );

    await _pumpHistory(tester, db);

    expect(find.text('AO5'), findsOneWidget);
    expect(find.text('AO12'), findsOneWidget);
    expect(find.text('BEST'), findsOneWidget);
    expect(find.text('MEAN'), findsOneWidget);
    expect(find.text('SOLVES'), findsOneWidget);
    expect(find.text('TREND · LAST 4'), findsOneWidget);
    expect(find.text('9.50'), findsWidgets);
    expect(find.text('13.20+'), findsOneWidget);
    expect(find.text('DNF'), findsWidgets);

    // Search comment
    await tester.enterText(find.byType(TextField), 'PLL skip');
    await tester.pump();
    expect(find.text('9.50'), findsWidgets);
    expect(find.text('14.00'), findsNothing);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();
    expect(find.text('14.00'), findsOneWidget);

    // Filter by Notes
    await tester.tap(find.text('Notes'));
    await tester.pump();
    expect(find.text('9.50'), findsWidgets);
    expect(find.text('14.00'), findsOneWidget);
    expect(find.text('13.20+'), findsNothing);

    // Top-right AppBar now hosts the puzzle event selector instead of view/sort/select icons
    expect(find.byTooltip('List view'), findsNothing);
    expect(find.bySemanticsLabel('Select puzzle event: 3×3'), findsOneWidget);

    // Reset to All and open SolveDetailSheet (verifies 2D net + comment + copy button)
    await tester.tap(find.text('All'));
    await tester.pump();
    await tester.tap(find.text('9.50').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SolveDetailSheet), findsOneWidget);
    expect(find.byType(ScrambleNet), findsOneWidget);
    expect(find.bySemanticsLabel('Copy scramble'), findsOneWidget);
    expect(find.text('PERSONAL BEST'), findsOneWidget);
    expect(find.text('PLL skip'), findsWidgets);

    // Edit note inside popup
    await tester.tap(find.text('PLL skip').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.enterText(find.byType(TextField).last, 'fast cross + PLL skip');
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('fast cross + PLL skip'), findsWidgets);

    await tester.tap(find.text('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('time filter filters less-than and greater-than cutoffs and clears cleanly', (
    tester,
  ) async {
    final now = DateTime.now();
    await repo.saveSolve(
      rawMs: 9500,
      penalty: SolvePenalty.none,
      scramble: 'R U',
      createdAt: now.subtract(const Duration(minutes: 6)),
    );
    await repo.saveSolve(
      rawMs: 11200,
      penalty: SolvePenalty.plus2, // 13.20+
      scramble: 'L D',
      createdAt: now.subtract(const Duration(minutes: 4)),
    );
    await repo.saveSolve(
      rawMs: 15500,
      penalty: SolvePenalty.none,
      scramble: 'F R',
      createdAt: now.subtract(const Duration(minutes: 2)),
    );
    await repo.saveSolve(
      rawMs: 10000,
      penalty: SolvePenalty.dnf,
      scramble: 'B2 U',
      createdAt: now.subtract(const Duration(minutes: 1)),
    );

    await _pumpHistory(tester, db);

    // Filter < 12s (using preset chip) -> keeps 9.50 only
    await tester.tap(find.text('Time'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text('12s'));
    await tester.pump();
    await tester.tap(find.text('Apply'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('< 12.00'), findsOneWidget);
    expect(find.text('9.50'), findsWidgets);
    expect(find.text('13.20+'), findsNothing);
    expect(find.text('15.50'), findsNothing);
    expect(find.text('DNF'), findsOneWidget); // filter chip only (solve excluded)

    // Switch to > 12.5s -> keeps 13.20+ and 15.50
    await tester.tap(find.text('< 12.00'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text('> Slower than'));
    await tester.pump();
    await tester.enterText(find.byType(TextField).last, '12.5');
    await tester.tap(find.text('Apply'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('> 12.50'), findsOneWidget);
    expect(find.text('13.20+'), findsWidgets); // telemetry BEST + solve tile
    expect(find.text('15.50'), findsOneWidget);
    expect(find.text('9.50'), findsNothing);
    expect(find.text('DNF'), findsOneWidget); // filter chip only (solve excluded)

    // Clear via inline X button
    await tester.tap(find.bySemanticsLabel('Clear time filter'));
    await tester.pump();
    expect(find.text('Time'), findsOneWidget);
    expect(find.text('9.50'), findsWidgets);
    expect(find.text('DNF'), findsNWidgets(2)); // filter chip + DNF solve tile

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('multi-select via long-press and Select all bulk deletes with Undo', (
    tester,
  ) async {
    final now = DateTime.now();
    await repo.saveSolve(
      rawMs: 10100,
      penalty: SolvePenalty.none,
      scramble: 'R U',
      createdAt: now.subtract(const Duration(minutes: 6)),
    );
    await repo.saveSolve(
      rawMs: 11200,
      penalty: SolvePenalty.none,
      scramble: 'L D',
      createdAt: now.subtract(const Duration(minutes: 4)),
    );
    await repo.saveSolve(
      rawMs: 12300,
      penalty: SolvePenalty.none,
      scramble: 'F R',
      createdAt: now.subtract(const Duration(minutes: 2)),
    );

    await _pumpHistory(tester, db);

    // Long-press first tile to enter selection mode
    await tester.longPress(find.text('11.20').last);
    await tester.pump();
    expect(find.text('1 selected'), findsOneWidget);
    expect(find.text('1 solve selected'), findsOneWidget);

    // Tap second tile to add it to selection
    await tester.tap(find.text('12.30'));
    await tester.pump();
    expect(find.text('2 selected'), findsOneWidget);
    expect(find.text('2 solves selected'), findsOneWidget);

    // Delete both at once
    await tester.tap(find.text('Delete'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('2 solves deleted'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
    expect((await repo.getActiveSolves()).length, 1);

    // Undo restores both solves
    await tester.tap(find.text('Undo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect((await repo.getActiveSolves()).length, 3);

    // Enter selection via long-press and Select all
    await tester.longPress(find.text('11.20').last);
    await tester.pump();
    await tester.tap(find.byTooltip('Select all'));
    await tester.pump();
    expect(find.text('3 selected'), findsOneWidget);

    await tester.tap(find.text('Delete'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('3 solves deleted'), findsOneWidget);
    expect(await repo.getActiveSolves(), isEmpty);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('time filter rejects NaN/Infinity without crashing and accepts mm:ss.xx input', (
    tester,
  ) async {
    final now = DateTime.now();
    await repo.saveSolve(
      rawMs: 55000,
      penalty: SolvePenalty.none,
      scramble: 'R U',
      createdAt: now.subtract(const Duration(minutes: 4)),
    );
    await repo.saveSolve(
      rawMs: 72500, // 1:12.50
      penalty: SolvePenalty.none,
      scramble: 'L D',
      createdAt: now.subtract(const Duration(minutes: 2)),
    );

    try {
      await _pumpHistory(tester, db);

      await tester.tap(find.text('Time'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      for (final bad in const ['NaN', 'Infinity', '-Infinity', '1:75', '0']) {
        await tester.enterText(find.byType(TextField).last, bad);
        await tester.tap(find.text('Apply'));
        await tester.pump();
        expect(find.textContaining('Enter a valid time'), findsOneWidget);
      }

      await tester.enterText(find.byType(TextField).last, '1:05.50');
      await tester.tap(find.text('Apply'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('< 1:05.50'), findsOneWidget);
      expect(find.text('55.00'), findsWidgets);
      expect(find.text('1:12.50'), findsNothing);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    }
  });

  testWidgets('multi-select prunes hidden solves when filters change so Delete never removes unseen solves', (
    tester,
  ) async {
    final now = DateTime.now();
    await repo.saveSolve(
      rawMs: 10100, // PB
      penalty: SolvePenalty.none,
      scramble: 'R U',
      createdAt: now.subtract(const Duration(minutes: 6)),
    );
    await repo.saveSolve(
      rawMs: 11200,
      penalty: SolvePenalty.none,
      scramble: 'L D',
      createdAt: now.subtract(const Duration(minutes: 4)),
    );
    await repo.saveSolve(
      rawMs: 12300,
      penalty: SolvePenalty.none,
      scramble: 'F R',
      createdAt: now.subtract(const Duration(minutes: 2)),
    );

    try {
      await _pumpHistory(tester, db);

      // Select two non-PB solves.
      await tester.longPress(find.text('11.20').last);
      await tester.pump();
      await tester.tap(find.text('12.30'));
      await tester.pump();
      expect(find.text('2 selected'), findsOneWidget);

      // Filter down to PB only -> 11.20 and 12.30 are no longer visible.
      await tester.tap(find.text('PB'));
      await tester.pump();
      expect(find.text('0 selected'), findsOneWidget);
      expect(find.text('0 solves selected'), findsOneWidget);

      // Select visible PB and delete -> only 10.10 must be deleted.
      await tester.tap(find.text('10.10').last);
      await tester.pump();
      expect(find.text('1 selected'), findsOneWidget);

      await tester.tap(find.text('Delete'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('1 solve deleted'), findsOneWidget);

      final remaining = await repo.getActiveSolves();
      expect(remaining.length, 2);
      expect(remaining.map((s) => s.rawMs).toSet(), {11200, 12300});
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    }
  });
}
