import 'dart:convert';

import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/data/models/alg_progress.dart';
import 'package:cornercut/data/models/profile.dart';
import 'package:cornercut/data/models/solve.dart';
import 'package:cornercut/features/data_transfer/domain/solve_exporters.dart';
import 'package:cornercut/features/data_transfer/domain/solve_importers.dart';
import 'package:cornercut/features/data_transfer/domain/transfer_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final t1 = DateTime.utc(2026, 12, 28, 10, 0, 0, 125);
  final t2 = DateTime.utc(2026, 12, 28, 10, 5, 0, 500);
  final t3 = DateTime.utc(2026, 12, 28, 10, 10, 0, 0);

  final sampleSolves = [
    Solve(
      id: 's1',
      event: '333',
      rawMs: 10420,
      penalty: SolvePenalty.none,
      scramble: "R U R' U'",
      comment: 'clean, "fast"',
      createdAt: t1,
      updatedAt: t1,
    ),
    Solve(
      id: 's2',
      event: '444',
      rawMs: 52100,
      penalty: SolvePenalty.plus2,
      scramble: "Fw2 Rw' U",
      createdAt: t2,
      updatedAt: t2,
    ),
    Solve(
      id: 's3',
      event: 'minx',
      rawMs: 71000,
      penalty: SolvePenalty.dnf,
      scramble: "R++ D-- U'",
      createdAt: t3,
      updatedAt: t3,
    ),
    Solve(
      id: 'deleted-1',
      event: '333',
      rawMs: 9999,
      penalty: SolvePenalty.none,
      scramble: 'F2',
      createdAt: t3,
      updatedAt: t3,
      deletedAt: t3,
    ),
  ];

  test('CornerCut JSON v2 excludes deleted solves, includes Learn/profile optionally, and round-trips losslessly', () {
    final jsonText = exportSolves(
      sampleSolves,
      ExportFormat.cornerCutJson,
      exportedAt: DateTime.utc(2026, 12, 29, 12, 0),
      learnProgress: [
        AlgProgress(
          caseId: 'T',
          status: AlgProgressStatus.mastered,
          note: 'fast flick',
          selectedAlgId: 'alg-1',
          updatedAt: t2,
        ),
      ],
      customAlgs: [
        CustomAlg(
          id: 'alg-1',
          caseId: 'T',
          algorithm: "R U R' U' R' F R2 U' R' U' R U R' F'",
          createdAt: t1,
          updatedAt: t2,
        ),
      ],
      profile: const Profile(
        id: 'p1',
        displayName: 'Manmit',
        username: 'manmit_s',
        avatarPath: '/data/user/0/secret/avatar.jpg',
        bannerPath: '/data/user/0/secret/banner.jpg',
      ),
    );
    final decoded = jsonDecode(jsonText) as Map<String, dynamic>;
    expect(decoded['schema'], 'cornercut.solves');
    expect(decoded['version'], 2);
    expect(decoded['events'], ['333', '444', 'minx']);
    expect((decoded['stats'] as Map<String, dynamic>)['activeSolves'], 3);
    expect(
      (decoded['stats'] as Map<String, dynamic>)['byEvent'],
      {'333': 1, '444': 1, 'minx': 1},
    );
    // Device-local image paths are intentionally never exported.
    expect(jsonText, isNot(contains('avatarPath')));
    expect(jsonText, isNot(contains('bannerPath')));

    final reimported = parseSolveImport(jsonText);
    expect(reimported.hasError, isFalse);
    expect(reimported.solves.length, 3);
    expect(reimported.solves[0].sourceId, 's1');
    expect(reimported.solves[0].createdAt.millisecondsSinceEpoch, t1.millisecondsSinceEpoch);
    expect(reimported.solves[0].comment, 'clean, "fast"');
    expect(reimported.solves[1].penalty, SolvePenalty.plus2);
    expect(reimported.solves[2].penalty, SolvePenalty.dnf);

    expect(reimported.learnProgress.length, 1);
    expect(reimported.learnProgress.single.caseId, 'T');
    expect(reimported.learnProgress.single.status, AlgProgressStatus.mastered);
    expect(reimported.learnProgress.single.selectedAlgId, 'alg-1');
    expect(reimported.customAlgs.length, 1);
    expect(reimported.customAlgs.single.id, 'alg-1');
    expect(reimported.profile?.displayName, 'Manmit');
    expect(reimported.profile?.username, 'manmit_s');
  });

  test('csTimer JSON groups solves by event into separate sessions with valid scrType metadata', () {
    final txt = exportSolves(sampleSolves, ExportFormat.csTimerJson);
    final decoded = jsonDecode(txt) as Map<String, dynamic>;
    final props = decoded['properties'] as Map<String, dynamic>;
    final sessionData =
        jsonDecode(props['sessionData'] as String) as Map<String, dynamic>;

    expect(sessionData.length, 3);
    expect(props['sessionN'], 3);
    expect(props['session'], 1);
    expect((sessionData['1'] as Map)['opt']['scrType'], '333');
    expect((sessionData['1'] as Map)['stat'], [1, 0, 10420]);
    expect((sessionData['2'] as Map)['opt']['scrType'], '444wca');
    expect((sessionData['2'] as Map)['stat'], [1, 0, 54100]); // includes +2
    expect((sessionData['3'] as Map)['opt']['scrType'], 'mgmp');
    expect((sessionData['3'] as Map)['stat'], [1, 1, -1]); // all DNF -> mean -1
    expect((sessionData['1'] as Map)['date'], [
      t1.millisecondsSinceEpoch ~/ 1000,
      t1.millisecondsSinceEpoch ~/ 1000,
    ]);

    final reimported = parseSolveImport(txt);
    expect(reimported.hasError, isFalse);
    expect(reimported.source, TransferSource.csTimerJson);
    expect(reimported.solves.length, 3);
    expect(reimported.solves.map((s) => s.mappedEvent?.id).toSet(), {
      '333',
      '444',
      'minx',
    });
  });

  test('CSV export escapes commas/quotes and outputs Event and penalty columns cleanly', () {
    final csv = exportSolves(sampleSolves, ExportFormat.csv);
    final lines = csv.trim().split('\n');
    expect(lines.first, 'No.,Event,DisplayTime,RawMs,Penalty,Scramble,Comment,CreatedAtUtc');
    expect(lines.length, 4); // header + 3 active solves
    expect(lines[1], contains('"clean, ""fast"""'));
    expect(lines[2], contains(',444,54.10+,52100,plus2,'));
    expect(lines[3], contains(',minx,DNF,71000,dnf,'));
  });

  test('buildExportFileName includes date and time so repeated exports stay unique', () {
    expect(
      buildExportFileName(
        ExportFormat.cornerCutJson,
        exportedAt: DateTime(2026, 12, 29, 23, 2, 15),
      ),
      'cornercut_all_20261229_230215.json',
    );
    expect(
      buildExportFileName(
        ExportFormat.csTimerJson,
        exportedAt: DateTime(2026, 1, 5, 8, 9, 4),
        selectedEvents: {'444'},
      ),
      'cornercut_444_20260105_080904.txt',
    );
  });
}
