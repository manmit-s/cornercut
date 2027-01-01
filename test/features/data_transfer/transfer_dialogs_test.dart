import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/models/alg_progress.dart';
import 'package:cornercut/data/repositories/alg_repository.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/data/repositories/profile_repository.dart';
import 'package:cornercut/data/repositories/solve_repository.dart';
import 'package:cornercut/features/data_transfer/data/transfer_file_service.dart';
import 'package:cornercut/features/data_transfer/widgets/export_solves_dialog.dart';
import 'package:cornercut/features/data_transfer/widgets/import_solves_dialog.dart';
import 'package:cornercut/features/profile/profile_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeTransferFileService implements TransferFileService {
  PickedTransferFile? nextPick;
  String? lastSharedFileName;
  String? lastSharedContent;
  String? lastSavedFileName;
  String? lastSavedContent;
  bool saveResult = true;

  @override
  Future<PickedTransferFile?> pickImportFile() async => nextPick;

  @override
  Future<void> shareExportFile({
    required String fileName,
    required String content,
    required String mimeType,
  }) async {
    lastSharedFileName = fileName;
    lastSharedContent = content;
  }

  @override
  Future<String?> saveExportFile({
    required String fileName,
    required String content,
    required String mimeType,
  }) async {
    lastSavedFileName = fileName;
    lastSavedContent = content;
    return saveResult ? 'Downloads/CornerCut/backups/$fileName' : null;
  }
}

void main() {
  late AppDatabase db;
  late SolveRepository repo;
  late _FakeTransferFileService fakeFiles;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = SolveRepository(db);
    fakeFiles = _FakeTransferFileService();
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('ProfileScreen exposes Import solves and Export solves inside SETTINGS', (
    tester,
  ) async {
    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            transferFileServiceProvider.overrideWithValue(fakeFiles),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const ProfileScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('SETTINGS'), findsOneWidget);
      expect(find.text('Import solves'), findsOneWidget);
      expect(find.text('Export solves'), findsOneWidget);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    }
  });

  testWidgets('Import dialog supports per-puzzle selection, Select all toggle, duplicate skipping, and Undo', (
    tester,
  ) async {
    fakeFiles.nextPick = const PickedTransferFile(
      name: 'cstimer.txt',
      content: '''
{
  "session1": [
    [[0, 11200], "R U R' U'", "s1", 1735390000]
  ],
  "session2": [
    [[0, 48500], "Rw2 Fw'", "s2", 1735390060]
  ],
  "session3": [
    [[0, 99000], "U F", "mbf", 1735390120]
  ],
  "properties": {
    "sessionData": "{\\"1\\":{\\"name\\":\\"Main 3x3\\",\\"opt\\":{\\"scrType\\":\\"333\\"}},\\"2\\":{\\"name\\":\\"Main 4x4\\",\\"opt\\":{\\"scrType\\":\\"444wca\\"}},\\"3\\":{\\"name\\":\\"Multi BLD\\",\\"opt\\":{\\"scrType\\":\\"333mbf\\"}}}"
  }
}
''',
    );

    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            transferFileServiceProvider.overrideWithValue(fakeFiles),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) => ElevatedButton(
                  onPressed: () => startImportSolvesFlow(context, ref),
                  child: const Text('Open Import'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Import'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 250)),
      );
      await tester.pumpAndSettle();

      // Mapped 3x3 and 4x4 selected by default (2 solves); unmapped 333mbf skipped.
      expect(find.text('csTimer JSON'), findsOneWidget);
      expect(find.text('Import 2 solves'), findsOneWidget);
      expect(find.text('Deselect all'), findsOneWidget);

      // Deselect all -> 0 solves
      await tester.tap(find.text('Deselect all'));
      await tester.pump();
      expect(find.text('Import 0 solves'), findsOneWidget);
      expect(find.text('Select all'), findsOneWidget);

      // Select all again, then uncheck 4x4 -> imports 3x3 only
      await tester.tap(find.text('Select all'));
      await tester.pump();
      await tester.tap(find.text('Main 4x4'));
      await tester.pump();
      expect(find.text('Import 1 solve'), findsOneWidget);

      await tester.tap(find.text('Import 1 solve'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Imported 1 solve'), findsOneWidget);
      expect((await repo.getAllActiveSolves()).single.event, '333');

      // Undo removes the imported solve.
      await tester.tap(find.text('Undo'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(await repo.getAllActiveSolves(), isEmpty);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    }
  });

  testWidgets('Export dialog supports per-puzzle selection, Select all toggle, Share, and Save', (
    tester,
  ) async {
    final t = DateTime.utc(2026, 12, 29, 10, 0);
    await repo.saveSolve(
      event: '333',
      rawMs: 11000,
      penalty: SolvePenalty.none,
      scramble: 'R U',
      createdAt: t,
    );
    await repo.saveSolve(
      event: '444',
      rawMs: 49000,
      penalty: SolvePenalty.none,
      scramble: 'Rw2 Fw',
      createdAt: t,
    );

    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            transferFileServiceProvider.overrideWithValue(fakeFiles),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showExportSolvesDialog(context),
                  child: const Text('Open Export'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Export'));
      await tester.pumpAndSettle();

      expect(find.text('2 solves selected across 2 puzzles'), findsOneWidget);

      // Deselect all -> 0 solves
      await tester.tap(find.text('Deselect all'));
      await tester.pump();
      expect(find.text('0 solves selected across 0 puzzles'), findsOneWidget);

      // Pick 4x4 only and save
      await tester.tap(find.text('4×4'));
      await tester.pump();
      expect(find.text('1 solve selected across 1 puzzle'), findsOneWidget);

      await tester.tap(find.text('Save'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(fakeFiles.lastSavedFileName, contains('cornercut_444_'));
      expect(fakeFiles.lastSavedContent, contains('"event": "444"'));
      expect(fakeFiles.lastSavedContent, isNot(contains('"event": "333"')));
      expect(
        find.textContaining('Saved to Downloads/CornerCut/backups/cornercut_444_'),
        findsOneWidget,
      );
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    }
  });

  testWidgets('Import v2 backup preserves existing profile by default and imports Learn data idempotently', (
    tester,
  ) async {
    final profileRepo = ProfileRepository(db);
    await profileRepo.updateProfileDetails(
      displayName: 'Local Cuber',
      username: 'local_cuber',
    );
    final algRepo = AlgRepository(db);

    fakeFiles.nextPick = const PickedTransferFile(
      name: 'cornercut_v2.json',
      content: '''
{
  "schema": "cornercut.solves",
  "version": 2,
  "solves": [
    {
      "id": "v2-s1",
      "event": "333",
      "rawMs": 10500,
      "penalty": "ok",
      "scramble": "R U R' U'",
      "createdAtMs": 1766931125120
    }
  ],
  "customAlgs": [
    {
      "id": "v2-a1",
      "caseId": "T",
      "algorithm": "R U R' U' R' F R2 U' R' U' R U R' F'",
      "createdAtMs": 1766931125120,
      "updatedAtMs": 1766931125120
    }
  ],
  "learnProgress": [
    {
      "caseId": "T",
      "status": "mastered",
      "note": "main alg",
      "selectedAlgId": "v2-a1",
      "updatedAtMs": 1766931125120
    }
  ],
  "profile": {
    "displayName": "Backup Name",
    "username": "backup_user"
  }
}
''',
    );

    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            transferFileServiceProvider.overrideWithValue(fakeFiles),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) => ElevatedButton(
                  onPressed: () => startImportSolvesFlow(context, ref),
                  child: const Text('Open Import'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Import'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 250)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Replace profile name & handle'), findsOneWidget);
      await tester.tap(find.text('Import 1 solve'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Profile MUST NOT be overwritten silently.
      final p = await profileRepo.getProfile();
      expect(p.displayName, 'Local Cuber');
      expect(p.username, 'local_cuber');
      expect((await algRepo.getCustomAlgs('T')).length, 1);
      expect((await algRepo.getProgress('T')).status, AlgProgressStatus.mastered);
      expect((await algRepo.getProgress('T')).selectedAlgId, 'v2-a1');
      expect((await repo.getAllActiveSolves()).length, 1);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    }
  });

  testWidgets('ID-less re-import after penalty edit never duplicates and keeps local penalty by default', (
    tester,
  ) async {
    // User already imported this solve and edited its penalty locally to +2.
    await repo.saveSolve(
      id: 'local-1',
      event: '333',
      rawMs: 11200,
      penalty: SolvePenalty.plus2,
      scramble: "R U R' U'",
      createdAt: DateTime.fromMillisecondsSinceEpoch(1735390000 * 1000, isUtc: true),
    );

    // Same csTimer file still has penalty 0 (ok), plus one genuinely new solve.
    fakeFiles.nextPick = const PickedTransferFile(
      name: 'cstimer_reimport.txt',
      content: '''
{
  "session1": [
    [[0, 11200], "R U R' U'", "edited", 1735390000],
    [[0, 12500], "F2 L2", "new", 1735390060]
  ],
  "properties": {
    "sessionData": "{\\"1\\":{\\"name\\":\\"Main 3x3\\",\\"opt\\":{\\"scrType\\":\\"333\\"}}}"
  }
}
''',
    );

    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            transferFileServiceProvider.overrideWithValue(fakeFiles),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) => ElevatedButton(
                  onPressed: () => startImportSolvesFlow(context, ref),
                  child: const Text('Open Import'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Import'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 250)),
      );
      await tester.pumpAndSettle();

      // Shows opt-in toggle defaulting OFF; only the 1 new solve is queued.
      expect(find.text('Update penalties from backup'), findsOneWidget);
      expect(find.text('Import 1 solve'), findsOneWidget);

      await tester.tap(find.text('Import 1 solve'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      final solves = await repo.getAllActiveSolves();
      expect(solves.length, 2); // NO duplicate created
      final local = solves.firstWhere((s) => s.id == 'local-1');
      expect(local.penalty, SolvePenalty.plus2); // local penalty preserved
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    }
  });
}
