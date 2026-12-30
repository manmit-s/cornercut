import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/data/repositories/solve_repository.dart';
import 'package:cornercut/features/bests/bests_screen.dart';
import 'package:cornercut/features/home/home_providers.dart';
import 'package:cornercut/features/profile/profile_screen.dart';
import 'package:cornercut/features/profile/widgets/solve_detail_sheet.dart';
import 'package:cornercut/features/shell/app_shell.dart';
import 'package:cornercut/features/timer/domain/scramble_service.dart';
import 'package:cornercut/features/timer/scramble_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pumpBests(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        rawScrambleServiceProvider.overrideWithValue(FakeScrambleService()),
      ],
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        home: const BestsScreen(),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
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

  testWidgets('empty state prompts user to start solving', (tester) async {
    await _pumpBests(tester, db);

    expect(find.text('Bests'), findsOneWidget);
    expect(find.text('No records yet'), findsOneWidget);
    expect(find.text('Start solving'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('renders records, barriers, distribution, progression, consistency, and opens popups', (
    tester,
  ) async {
    final base = DateTime.utc(2026, 12, 20, 12);
    final times = [18000, 15000, 14500, 13000, 12200, 11400, 13500];
    for (int i = 0; i < times.length; i++) {
      await repo.saveSolve(
        rawMs: times[i],
        penalty: i == 6 ? SolvePenalty.plus2 : SolvePenalty.none,
        scramble: 'R U R\' U\'',
        createdAt: base.add(Duration(hours: i)),
      );
    }

    await _pumpBests(tester, db);

    expect(find.text('PERSONAL RECORDS'), findsOneWidget);
    expect(find.text('BEST SINGLE'), findsOneWidget);
    expect(find.text('11.40'), findsWidgets);
    expect(find.text('BEST AO5'), findsOneWidget);
    expect(find.text('BEST MO3'), findsOneWidget);
    expect(find.text('BEST AO12'), findsOneWidget);
    expect(find.text('BEST AO50'), findsOneWidget);
    expect(find.text('BEST AO100'), findsOneWidget);
    expect(find.text('SUB-X BARRIERS'), findsOneWidget);
    expect(find.text('TIME DISTRIBUTION'), findsOneWidget);
    expect(find.text('PB PROGRESSION'), findsOneWidget);
    expect(find.text('CONSISTENCY & VOLUME'), findsOneWidget);
    expect(find.text('CLEAN RATE'), findsOneWidget);

    // Tapping BEST SINGLE opens SolveDetailSheet popup
    await tester.tap(find.text('BEST SINGLE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(SolveDetailSheet), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    // Tapping BEST AO5 opens average window popup
    await tester.tap(find.text('BEST AO5'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('BEST AO5 WINDOW'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('Stats tab Bests segment shows BestsScreen instead of ProfileScreen', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          homeNowProvider.overrideWithValue(() => DateTime(2026, 12, 29, 10)),
          rawScrambleServiceProvider.overrideWithValue(FakeScrambleService()),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const AppShell(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.tap(find.bySemanticsLabel('Stats'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Bests'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(BestsScreen), findsOneWidget);
    expect(find.byType(ProfileScreen), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });
}
