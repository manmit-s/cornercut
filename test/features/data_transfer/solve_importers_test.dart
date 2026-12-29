import 'package:cornercut/core/models/wca_event.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/features/data_transfer/domain/solve_importers.dart';
import 'package:cornercut/features/data_transfer/domain/transfer_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CornerCut JSON v1 importer', () {
    test('parses multi-event backup with exact ids, penalties, comments, and createdAtMs', () {
      const json = '''
\uFEFF{
  "schema": "cornercut.solves",
  "version": 1,
  "app": "CornerCut",
  "solves": [
    {
      "id": "id-1",
      "event": "333",
      "rawMs": 10420,
      "penalty": "ok",
      "scramble": "R U R' U'",
      "comment": "smooth",
      "createdAtMs": 1766931125120,
      "updatedAt": "2026-12-28T14:12:05.120Z"
    },
    {
      "id": "id-2",
      "event": "444",
      "rawMs": 52100,
      "penalty": "plus2",
      "scramble": "Fw2 Rw'",
      "comment": null,
      "createdAtMs": 1766931185000
    },
    {
      "id": "id-3",
      "event": "minx",
      "rawMs": 71000,
      "penalty": "dnf",
      "scramble": "R++ D-- U'",
      "createdAt": "2026-12-28T14:15:00.000Z"
    },
    {
      "id": "bad-neg",
      "event": "333",
      "rawMs": -50,
      "penalty": "ok",
      "scramble": "R U",
      "createdAtMs": 1766931185000
    }
  ]
}
''';
      final result = parseSolveImport(json, fileName: 'backup.json');
      expect(result.hasError, isFalse);
      expect(result.source, TransferSource.cornerCutJson);
      expect(result.solves.length, 3);
      expect(result.invalidRowCount, 1);

      expect(result.solves[0].sourceId, 'id-1');
      expect(result.solves[0].mappedEvent, WcaEvent.three33);
      expect(result.solves[0].rawMs, 10420);
      expect(result.solves[0].penalty, SolvePenalty.none);
      expect(result.solves[0].comment, 'smooth');
      expect(result.solves[0].createdAt.millisecondsSinceEpoch, 1766931125120);

      expect(result.solves[1].mappedEvent, WcaEvent.four44);
      expect(result.solves[1].penalty, SolvePenalty.plus2);

      expect(result.solves[2].mappedEvent, WcaEvent.minx);
      expect(result.solves[2].penalty, SolvePenalty.dnf);

      expect(result.sessions.length, 3);
    });
  });

  group('csTimer JSON importer', () {
    test('parses stringified sessionData, multi-event sessions, penalties, and keeps unknown types unmapped', () {
      const json = '''
{
  "session1": [
    [[0, 12450, 3200], "R U R' U'", "smooth cross", 1735390000],
    [[2000, 14120], "F2 L2", "", 1735390060]
  ],
  "session2": [
    [[-1, 45200], "Rw2 Fw'", "pop", 1735390120]
  ],
  "session3": [
    [[0, 99000], "U R' F", "mbf attempt", 1735390180]
  ],
  "properties": {
    "sessionData": "{\\"1\\":{\\"name\\":\\"Main 3x3\\",\\"opt\\":{\\"scrType\\":\\"333\\"}},\\"2\\":{\\"name\\":\\"4x4 Practice\\",\\"opt\\":{\\"scrType\\":\\"444wca\\"}},\\"3\\":{\\"name\\":\\"Multi BLD\\",\\"opt\\":{\\"scrType\\":\\"333mbf\\"}}}"
  }
}
''';
      final result = parseSolveImport(json, fileName: 'cstimer.txt');
      expect(result.hasError, isFalse);
      expect(result.source, TransferSource.csTimerJson);
      expect(result.solves.length, 4);
      expect(result.sessions.length, 3);

      final s1 = result.sessions.firstWhere((s) => s.key == 'session1');
      final s2 = result.sessions.firstWhere((s) => s.key == 'session2');
      final s3 = result.sessions.firstWhere((s) => s.key == 'session3');
      expect(s1.name, 'Main 3x3');
      expect(s1.mappedEvent, WcaEvent.three33);
      expect(s2.mappedEvent, WcaEvent.four44);
      expect(s3.mappedEvent, isNull); // never silently coerced to 3x3
      expect(s3.rawEventType, '333mbf');

      expect(result.solves[0].rawMs, 12450);
      expect(result.solves[0].createdAt.millisecondsSinceEpoch, 1735390000 * 1000);
      expect(result.solves[1].penalty, SolvePenalty.plus2);
      expect(result.solves[1].rawMs, 14120);
      expect(result.solves[2].penalty, SolvePenalty.dnf);
    });
  });

  group('csTimer CSV importer', () {
    test('parses formatted times, +2 subtraction, DNF(x), and semicolon columns', () {
      const csv = '''
No.;Time;Comment;Scramble;Date;P.1
1;12.34;nice;R U;2026-12-28 10:00:00;12.34
2;1:02.45+;lockup;F2 D';2026-12-28 10:01:00;62.45
3;DNF(14.56);;L2 B;2026-12-28 10:02:00;14.56
''';
      final result = parseSolveImport(csv, fileName: 'cstimer.csv');
      expect(result.hasError, isFalse);
      expect(result.source, TransferSource.csTimerCsv);
      expect(result.solves.length, 3);

      expect(result.solves[0].rawMs, 12340);
      expect(result.solves[0].penalty, SolvePenalty.none);
      expect(result.solves[1].rawMs, 60450); // 62.45s - 2.00s
      expect(result.solves[1].penalty, SolvePenalty.plus2);
      expect(result.solves[2].rawMs, 14560);
      expect(result.solves[2].penalty, SolvePenalty.dnf);
      // CSV has no event header -> left unmapped for explicit user selection.
      expect(result.sessions.single.mappedEvent, isNull);
    });
  });

  group('CubeDesk JSON importer', () {
    test('parses flat and nested variants with second-float conversion and DNF precedence', () {
      const flatJson = '''
{
  "sessions": [
    {"id": "s1", "name": "3x3 Main"},
    {"id": "s2", "name": "2x2"}
  ],
  "solves": [
    {
      "id": "sol1",
      "session_id": "s1",
      "cube_type": "333",
      "raw_time": 12.23,
      "time": 14.23,
      "dnf": false,
      "plus_two": true,
      "scramble": "R' U'",
      "comment": "clean",
      "ended_at": 1700000012340
    },
    {
      "id": "sol2",
      "session_id": "s2",
      "cube_type": "222",
      "time": 5.5,
      "dnf": true,
      "plus_two": true,
      "scramble": "F R",
      "created_at": "2026-12-28T10:00:00.000Z"
    },
    {
      "id": "sol3",
      "session_id": "s2",
      "cube_type": "222",
      "time": 4.2,
      "dnf": false,
      "plus_two": true,
      "scramble": "U F",
      "created_at": 1700000020000
    }
  ]
}
''';
      final result = parseSolveImport(flatJson, fileName: 'cubedesk.json');
      expect(result.hasError, isFalse);
      expect(result.source, TransferSource.cubeDeskJson);
      expect(result.solves.length, 3);
      expect(result.solves[0].rawMs, 12230);
      expect(result.solves[0].penalty, SolvePenalty.plus2);
      expect(result.solves[0].mappedEvent, WcaEvent.three33);
      expect(result.solves[1].penalty, SolvePenalty.dnf); // DNF > +2
      expect(result.solves[1].mappedEvent, WcaEvent.two22);
      expect(result.solves[2].rawMs, 2200); // fallback time - 2s
      expect(result.solves[2].penalty, SolvePenalty.plus2);
    });
  });

  group('Twisty Timer importer', () {
    test('parses quoted semicolon rows, escaped quotes, CRLF, and puzzle+category overrides', () {
      const txt =
          'Puzzle;Category;Time(millis);Date(millis);Scramble;Penalty;Comment\r\n'
          '"333";"Normal";"12217";"1609701323544";"L2 R2 F2";"0";"great ""lookahead"""\r\n'
          '"333";"OH";"19400";"1609701423544";"R U R\'";"1";"wristy"\r\n'
          '"333";"BLD";"85200";"1609701523544";"F2 U\'";"2";""\r\n'
          '"pyra";"Normal";"6100";"1609701623544";"U L R";"0";""\r\n';
      final result = parseSolveImport(txt, fileName: 'twisty.txt');
      expect(result.hasError, isFalse);
      expect(result.source, TransferSource.twistyTimer);
      expect(result.solves.length, 4);

      expect(result.solves[0].mappedEvent, WcaEvent.three33);
      expect(result.solves[0].comment, 'great "lookahead"');
      expect(result.solves[0].rawMs, 12217);
      expect(result.solves[0].penalty, SolvePenalty.none);

      expect(result.solves[1].mappedEvent, WcaEvent.threeOh);
      expect(result.solves[1].penalty, SolvePenalty.plus2);

      expect(result.solves[2].mappedEvent, WcaEvent.threeBf);
      expect(result.solves[2].penalty, SolvePenalty.dnf);

      expect(result.solves[3].mappedEvent, WcaEvent.pyram);
    });

    test('parses Twisty Timer 3/4-column "For other timers" export with ISO timezone and filename event detection', () {
      const txt = '''
"11.83";"U2 L2 B2 F2 D2 U L2 B2 D2 R2 B2 F D' B R' B' D U B2 F R'";"2022-06-29T15:06:08.105+05:30"
"14.65+";"U' R D' F2 L' F B2 D' B U' D2 L2 D' F2 D' L2 F2 D2 R2 B2";"2022-06-29T15:06:41.957+05:30"
"13.82";"U2 F2 L U2 L2 F2 L F2 R' D2 B' D2 U2 R2 U' F L' B' D2 L' D'";"2022-06-29T15:07:14.639+05:30";"DNF"
"DNF(14.21)";"B2 F2 L2 D' U R2 U' L2 R F L R B' R2 D2 L' D' B2 U'";"2022-06-29T15:07:44.751+05:30"
"12.66";"L2 R2 F2 U B2 D U F2 R F2 R U2 L2 D' R' F' U B' D'";"2022-06-29T15:14:38.801+05:30";"smooth f2l"
''';
      final result = parseSolveImport(
        txt,
        fileName: 'Solves_333_Normal_2026-12-29_21-58.txt',
      );
      expect(result.hasError, isFalse);
      expect(result.source, TransferSource.twistyTimer);
      expect(result.solves.length, 5);
      expect(result.sessions.single.mappedEvent, WcaEvent.three33);

      expect(result.solves[0].rawMs, 11830);
      expect(result.solves[0].penalty, SolvePenalty.none);
      expect(
        result.solves[0].createdAt,
        DateTime.parse('2022-06-29T15:06:08.105+05:30').toUtc(),
      );

      expect(result.solves[1].rawMs, 12650); // 14.65 - 2.00
      expect(result.solves[1].penalty, SolvePenalty.plus2);

      expect(result.solves[2].rawMs, 13820);
      expect(result.solves[2].penalty, SolvePenalty.dnf);

      expect(result.solves[3].rawMs, 14210);
      expect(result.solves[3].penalty, SolvePenalty.dnf);

      expect(result.solves[4].rawMs, 12660);
      expect(result.solves[4].comment, 'smooth f2l');

      // OH category encoded in filename maps automatically to 333oh.
      final ohResult = parseSolveImport(
        '"18.42";"R U R\' U\'";"2022-06-29T15:06:08.105+05:30"\n',
        fileName: 'Solves_333_OH_2026-12-29_21-58.txt',
      );
      expect(ohResult.hasError, isFalse);
      expect(ohResult.sessions.single.mappedEvent, WcaEvent.threeOh);

      // Renamed file without Solves_ prefix leaves event unmapped for user choice.
      final unnamed = parseSolveImport(
        '"18.42";"R U R\' U\'";"2022-06-29T15:06:08.105+05:30"\n',
        fileName: 'exported.txt',
      );
      expect(unnamed.hasError, isFalse);
      expect(unnamed.sessions.single.mappedEvent, isNull);
    });

    test('parses Twisty Timer 7-column backup with quoted header or DNF first row', () {
      const txt =
          '"Puzzle";"Category";"Time(millis)";"Date(millis)";"Scramble";"Penalty";"Comment"\r\n'
          '"333";"Normal";"DNF";"1609701323544";"L2 R2 F2";"2";"pop"\r\n'
          '"444";"Normal";"52100";"1609701423544";"Rw2 Fw";"0";""\r\n';
      final result = parseSolveImport(txt, fileName: 'twisty_backup.txt');
      expect(result.hasError, isFalse);
      expect(result.source, TransferSource.twistyTimer);
      expect(result.solves.length, 2);
      expect(result.solves[0].penalty, SolvePenalty.dnf);
      expect(result.solves[1].mappedEvent, WcaEvent.four44);
    });
  });

  test('returns clean error for unrecognized or empty files', () {
    expect(parseSolveImport('   ').hasError, isTrue);
    expect(parseSolveImport('hello world').hasError, isTrue);
    expect(parseSolveImport('{"foo":"bar"}').hasError, isTrue);
  });
}
