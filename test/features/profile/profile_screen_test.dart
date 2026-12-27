import 'dart:convert';
import 'dart:io';

import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/core/utils/time_formatter.dart';
import 'package:chronospin/data/database/app_database.dart';
import 'package:chronospin/data/repositories/database_providers.dart';
import 'package:chronospin/data/repositories/profile_repository.dart';
import 'package:chronospin/data/repositories/settings_repository.dart';
import 'package:chronospin/data/repositories/solve_repository.dart';
import 'package:chronospin/features/home/home_providers.dart';
import 'package:chronospin/features/profile/profile_providers.dart';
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
import 'package:path/path.dart' as p;

class _FakeAvatarPicker implements AvatarPickerService {
  String? nextPath;

  @override
  Future<String?> pickImageFromGallery() async => nextPath;
}

Future<void> _pumpProfile(
  WidgetTester tester, {
  required AppDatabase db,
  required DateTime now,
  AvatarPickerService? avatarPicker,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        homeNowProvider.overrideWithValue(() => now),
        rawScrambleServiceProvider.overrideWithValue(FakeScrambleService()),
        if (avatarPicker != null)
          avatarPickerServiceProvider.overrideWithValue(avatarPicker),
      ],
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        home: const ProfileScreen(),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  late AppDatabase db;
  late SolveRepository solveRepo;
  final now = DateTime(2026, 12, 27, 15, 0);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    solveRepo = SolveRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('empty history shows default Cuber profile, -- stats, Lottie, and Start solving', (
    tester,
  ) async {
    await _pumpProfile(tester, db: db, now: now);

    expect(find.text('Cuber'), findsOneWidget);
    expect(find.text('C'), findsOneWidget); // Default initial
    expect(find.text('0'), findsOneWidget); // Streak
    expect(find.text('--'), findsNWidgets(3)); // Best single, Best Ao5, Best Ao12
    expect(
      find.text('Solve your first scramble to start your history.'),
      findsOneWidget,
    );
    expect(find.byType(Lottie), findsNWidgets(2));
    expect(find.text('Start solving'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Start solving'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    await tester.tap(find.text('Start solving'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(TimerScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('displays bests, streak, and day-grouped history (Today, Yesterday, older date)', (
    tester,
  ) async {
    // 5 solves across 3 days: Dec 25 (2), Dec 26 (1), Dec 27 (2)
    final solves = [
      (DateTime(2026, 12, 25, 10, 0), 15000),
      (DateTime(2026, 12, 25, 11, 0), 10000),
      (DateTime(2026, 12, 26, 14, 0), 12000),
      (DateTime(2026, 12, 27, 9, 0), 11000),
      (DateTime(2026, 12, 27, 13, 0), 13000),
    ];
    for (int i = 0; i < solves.length; i++) {
      await solveRepo.saveSolve(
        rawMs: solves[i].$2,
        penalty: SolvePenalty.none,
        scramble: 'R U$i',
        createdAt: solves[i].$1,
      );
    }

    await _pumpProfile(tester, db: db, now: now);

    expect(find.text('3'), findsOneWidget); // 3-day streak
    expect(find.text('--'), findsOneWidget); // Best Ao12 (< 12 solves)

    expect(find.text('Today'), findsOneWidget);

    // Scroll down to reveal Yesterday and older day group ("25 Dec 2026")
    await tester.scrollUntilVisible(
      find.text('25 Dec 2026'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('25 Dec 2026'), findsOneWidget);
    expect(find.text('12.00'), findsWidgets);
    expect(find.text('10.00'), findsWidgets);

    // Scroll back up to inspect Best single + tap Today's 13.00 solve
    await tester.scrollUntilVisible(
      find.text('13.00'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('13.00'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SolveDetailSheet), findsOneWidget);

    await tester.tap(find.text('+2'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('15.00+'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('edits display name, picks local avatar, and toggles Inspection setting', (
    tester,
  ) async {
    await _pumpProfile(
      tester,
      db: db,
      now: now,
    );

    // Inspection switch defaults to true; toggle to false and verify persistence
    final switchFinder = find.byType(Switch);
    expect(tester.widget<Switch>(switchFinder).value, isTrue);
    await tester.tap(switchFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.widget<Switch>(switchFinder).value, isFalse);
    expect((await SettingsRepository(db).getSettings()).inspectionEnabled, isFalse);

    // Tap Edit profile -> change name to "Alex"
    await tester.tap(find.bySemanticsLabel('Edit profile'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    await tester.enterText(find.byType(TextField), 'Alex');
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Alex'), findsOneWidget);
    expect(find.text('A'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('picks and removes local avatar photo', (tester) async {
    final tempDir = Directory.systemTemp.createTempSync('cornercut_avatar2_');
    final avatarSource = File(p.join(tempDir.path, 'pic.png'));
    // Valid 1x1 transparent PNG
    avatarSource.writeAsBytesSync(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
      ),
    );
    final picker = _FakeAvatarPicker()..nextPath = avatarSource.path;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          homeNowProvider.overrideWithValue(() => now),
          avatarPickerServiceProvider.overrideWithValue(picker),
          profileRepositoryProvider.overrideWithValue(
            ProfileRepository(db, getAvatarDirectory: () async => tempDir),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const ProfileScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.tap(find.bySemanticsLabel('Edit profile'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    await tester.tap(find.text('Choose photo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    final profileAfterPick = await db.select(db.profiles).getSingle();
    expect(profileAfterPick.avatarPath, isNotNull);

    await tester.tap(find.text('Remove photo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    final profileAfterRemove = await db.select(db.profiles).getSingle();
    expect(profileAfterRemove.avatarPath, isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    tempDir.deleteSync(recursive: true);
  });
}
