import 'dart:convert';
import 'dart:io';

import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/data/repositories/profile_repository.dart';
import 'package:cornercut/data/repositories/settings_repository.dart';
import 'package:cornercut/data/repositories/solve_repository.dart';
import 'package:cornercut/features/home/home_providers.dart';
import 'package:cornercut/features/profile/profile_providers.dart';
import 'package:cornercut/features/profile/profile_screen.dart';
import 'package:cornercut/features/timer/domain/scramble_service.dart';
import 'package:cornercut/features/timer/scramble_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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

  testWidgets('renders social profile defaults, stats, WCA stats card, and no time history', (
    tester,
  ) async {
    await _pumpProfile(tester, db: db, now: now);

    expect(find.text('Cuber'), findsOneWidget);
    expect(find.text('@cuber'), findsOneWidget);
    expect(find.text('C'), findsOneWidget);
    expect(find.text('STATS'), findsOneWidget);
    expect(find.text('BEST SINGLE'), findsOneWidget);
    expect(find.text('BEST AO5'), findsOneWidget);
    expect(find.text('BEST AO12'), findsOneWidget);
    expect(find.text('MEAN'), findsOneWidget);
    expect(find.text('WCA STATS'), findsOneWidget);
    expect(find.text('Link WCA ID'), findsOneWidget);
    expect(find.text('SETTINGS'), findsOneWidget);
    expect(find.text('Inspection'), findsOneWidget);
    expect(find.text('HISTORY'), findsNothing);

    // Tapping Link WCA ID shows toast
    await tester.ensureVisible(find.text('Link WCA ID'));
    await tester.tap(find.text('Link WCA ID'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('WCA linking arrives soon.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('shows live stats and streak while keeping solve history off Profile', (
    tester,
  ) async {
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
    expect(find.text('5'), findsOneWidget); // total solves
    expect(find.text('10.00'), findsOneWidget); // Best single
    expect(find.text('12.00'), findsOneWidget); // Best Ao5
    expect(find.text('12.20'), findsOneWidget); // Mean (61 / 5)
    expect(find.text('Today'), findsNothing);
    expect(find.text('Yesterday'), findsNothing);
    expect(find.text('13.00'), findsNothing); // individual solve row not listed

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('edits display name, @username, and toggles Inspection setting', (
    tester,
  ) async {
    await _pumpProfile(tester, db: db, now: now);

    // Toggle Inspection switch -> persists false
    final switchFinder = find.byType(Switch);
    await tester.ensureVisible(switchFinder);
    expect(tester.widget<Switch>(switchFinder).value, isTrue);
    await tester.tap(switchFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.widget<Switch>(switchFinder).value, isFalse);
    expect(
      (await SettingsRepository(db).getSettings()).inspectionEnabled,
      isFalse,
    );

    // Edit display name & username
    await tester.ensureVisible(find.bySemanticsLabel('Edit profile'));
    await tester.tap(find.bySemanticsLabel('Edit profile'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Alex Rivera');
    await tester.enterText(fields.at(1), '@Alex_Cubes!');
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Alex Rivera'), findsOneWidget);
    expect(find.text('@alex_cubes'), findsOneWidget);
    expect(find.text('A'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('picks and removes local avatar and banner photos', (
    tester,
  ) async {
    final tempDir = Directory.systemTemp.createTempSync('cornercut_profile_');
    final imageSource = File(p.join(tempDir.path, 'pic.png'));
    imageSource.writeAsBytesSync(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
      ),
    );
    final picker = _FakeAvatarPicker()..nextPath = imageSource.path;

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

    // Pick banner
    await tester.tap(find.text('Choose banner'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect((await db.select(db.profiles).getSingle()).bannerPath, isNotNull);

    // Pick avatar
    await tester.tap(find.text('Choose photo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect((await db.select(db.profiles).getSingle()).avatarPath, isNotNull);

    // Remove both
    await tester.tap(find.text('Remove banner'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect((await db.select(db.profiles).getSingle()).bannerPath, isNull);

    await tester.tap(find.text('Remove photo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect((await db.select(db.profiles).getSingle()).avatarPath, isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    tempDir.deleteSync(recursive: true);
  });

  testWidgets('streak stays unified across all WCA events on Profile', (
    tester,
  ) async {
    final repo = SolveRepository(db);
    // Yesterday: 3x3 solve; Today: 4x4 solve. Active event: 2x2 (0 solves).
    await repo.saveSolve(
      event: '333',
      rawMs: 12000,
      penalty: SolvePenalty.none,
      scramble: 'R U',
      createdAt: now.subtract(const Duration(days: 1)),
    );
    await repo.saveSolve(
      event: '444',
      rawMs: 48000,
      penalty: SolvePenalty.none,
      scramble: 'Rw U',
      createdAt: now,
    );
    await SettingsRepository(db).setActiveEvent('222');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          homeNowProvider.overrideWithValue(() => now),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const ProfileScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pump(const Duration(milliseconds: 80));

    expect(find.bySemanticsLabel(RegExp('Streak 2 days')), findsOneWidget);
    expect(find.text('2'), findsOneWidget); // Unified streak across 3x3 + 4x4
    expect(find.text('0'), findsOneWidget); // 0 solves in selected 2x2 event

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });
}
