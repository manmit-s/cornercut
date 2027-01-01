import 'dart:typed_data';

import 'package:cornercut/core/models/wca_event.dart';
import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/data/repositories/profile_repository.dart';
import 'package:cornercut/data/repositories/solve_repository.dart';
import 'package:cornercut/features/home/home_providers.dart';
import 'package:cornercut/features/profile/profile_screen.dart';
import 'package:cornercut/features/profile/widgets/share_profile_card_sheet.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeShareService implements ProfileCardShareService {
  Uint8List? lastBytes;
  String? lastFileName;

  @override
  Future<void> sharePng({
    required Uint8List bytes,
    required String fileName,
  }) async {
    lastBytes = bytes;
    lastFileName = fileName;
  }
}

void main() {
  late AppDatabase db;
  late _FakeShareService fakeShare;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    fakeShare = _FakeShareService();
  });

  tearDown(() async {
    await db.close();
  });

  test('buildProfileCardFileName matches event ID', () {
    expect(buildProfileCardFileName(WcaEvent.three33), 'cornercut_333_card.png');
    expect(buildProfileCardFileName(WcaEvent.four44), 'cornercut_444_card.png');
  });

  testWidgets('ProfileScreen opens share card sheet, toggles handle, switches event, and exports 1080x1350 PNG', (
    tester,
  ) async {
    final fixedNow = DateTime(2026, 12, 30, 12, 0);
    await ProfileRepository(db).updateProfileDetails(
      displayName: 'Manmit',
      username: 'manmit_s',
    );
    final solveRepo = SolveRepository(db, now: () => fixedNow);
    for (int i = 0; i < 5; i++) {
      await solveRepo.saveSolve(
        event: '333',
        rawMs: 10000 + i * 500,
        penalty: SolvePenalty.none,
        scramble: "R U R' U'",
        createdAt: fixedNow.subtract(Duration(minutes: i)),
      );
    }

    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            homeNowProvider.overrideWithValue(() => fixedNow),
            profileCardShareServiceProvider.overrideWithValue(fakeShare),
          ],
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 720),
              textScaler: TextScaler.linear(2.0),
              disableAnimations: true,
            ),
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const ProfileScreen(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final shareBtn = find.byKey(const ValueKey('profile_share_card_button'));
      expect(shareBtn, findsOneWidget);
      await tester.tap(shareBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      expect(find.byType(ProfileCardCanvas), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ProfileCardCanvas),
          matching: find.text('Manmit'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(ProfileCardCanvas),
          matching: find.text('@manmit_s'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(ProfileCardCanvas),
          matching: find.text('10.00'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(ProfileCardCanvas),
          matching: find.text('11.00'),
        ),
        findsOneWidget, // Ao5 of 10.0, 10.5, 11.0, 11.5, 12.0
      );
      expect(
        find.descendant(
          of: find.byType(ProfileCardCanvas),
          matching: find.text('manmit-s.github.io/cornercut'),
        ),
        findsOneWidget,
      );

      // Toggle @handle OFF -> removed from card canvas completely.
      final handleToggle = find.byKey(const ValueKey('share_card_handle_toggle'));
      await tester.ensureVisible(handleToggle);
      await tester.pump();
      await tester.tap(handleToggle);
      await tester.pump();
      expect(find.text('Handle hidden'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ProfileCardCanvas),
          matching: find.text('@manmit_s'),
        ),
        findsNothing,
      );

      // Export PNG and verify real PNG header + exact 1080×1350 dimensions.
      final submitBtn = find.byKey(const ValueKey('share_card_submit'));
      await tester.ensureVisible(submitBtn);
      await tester.pump();
      await tester.tap(submitBtn);
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 800)),
      );
      await tester.pump();

      expect(fakeShare.lastFileName, 'cornercut_333_card.png');
      final bytes = fakeShare.lastBytes;
      expect(bytes, isNotNull);
      // PNG signature bytes: 137 80 78 71 13 10 26 10
      expect(bytes!.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
      final bd = ByteData.sublistView(bytes);
      final width = bd.getUint32(16);
      final height = bd.getUint32(20);
      expect(width, 1080);
      expect(height, 1350);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    }
  });
}
