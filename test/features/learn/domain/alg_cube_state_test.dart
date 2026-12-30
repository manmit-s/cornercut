import 'package:cornercut/features/learn/domain/alg_cube_state.dart';
import 'package:cornercut/features/timer/domain/cube_net_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('algorithm parsing', () {
    test('accepts all supported moves, suffixes, whitespace, newlines and parens', () {
      final parsed = AlgCubeState.parseAlgorithm(
        " (R U2) \n r' Rw2 M E' S2 x y' z2\n f b' ",
      );

      expect(parsed.isValid, isTrue);
      expect(
        parsed.normalized,
        "R U2 r' Rw2 M E' S2 x y' z2 f b'",
      );
      expect(parsed.moves!.map((m) => m.base).toList(), [
        'R',
        'U',
        'r',
        'Rw',
        'M',
        'E',
        'S',
        'x',
        'y',
        'z',
        'f',
        'b',
      ]);
      expect(parsed.moves!.map((m) => m.turns).toList(), [
        1,
        2,
        3,
        2,
        1,
        3,
        2,
        1,
        3,
        2,
        1,
        3,
      ]);
    });

    test('rejects invalid tokens with inline-friendly errors', () {
      for (final entry in {
        '': 'Enter an algorithm',
        'R3': 'R3',
        "M2'": "M2'",
        "R2'": "R2'",
        'X': 'X',
        'Mx': 'Mx',
        '(R U)2': '2',
        'R U F9': 'F9',
      }.entries) {
        final parsed = AlgCubeState.parseAlgorithm(entry.key);
        expect(parsed.isValid, isFalse, reason: entry.key);
        expect(parsed.error, contains(entry.value), reason: entry.key);
        expect(parsed.normalized, isNull);
      }
    });

    test('rejects lowercase x/y/z only as rotations, not uppercase', () {
      expect(AlgCubeState.parseAlgorithm('x y z').isValid, isTrue);
      expect(AlgCubeState.parseAlgorithm('X').isValid, isFalse);
      expect(AlgCubeState.parseAlgorithm('Y').isValid, isFalse);
      expect(AlgCubeState.parseAlgorithm('Z').isValid, isFalse);
      expect(AlgCubeState.parseAlgorithm('Rw Uw Lw Dw Fw Bw').isValid, isTrue);
    });
  });

  group('simulator moves', () {
    test('every move and its inverse cancel, and rotations solve up to rotation', () {
      const algs = [
        'R',
        "R'",
        'U2',
        'r',
        "l'",
        'M',
        "E'",
        'S2',
        'x',
        "y'",
        'z2',
      ];
      for (final alg in algs) {
        final inverse = AlgCubeState.invertAlgorithm(alg);
        final result =
            AlgCubeState.solved().applyAlgorithm('$alg $inverse');
        expect(result.isSolvedUpToRotation(), isTrue, reason: alg);
      }

      for (final rotation in ['x', 'y', 'z']) {
        final rotated = AlgCubeState.solved().applyAlgorithm(rotation);
        expect(rotated.isSolvedUpToRotation(), isTrue, reason: rotation);
      }

      final sexy = AlgCubeState.solved().applyAlgorithm("R U R' U'");
      expect(sexy.isSolvedUpToRotation(), isFalse);
    });

    test('slice moves repeat every four turns and leave centers fixed', () {
      for (final slice in ['M', 'E', 'S']) {
        final state = AlgCubeState.solved().applyAlgorithm('$slice $slice $slice $slice');
        expect(state.isSolvedUpToRotation(), isTrue, reason: slice);
        expect(state.toNetState(), CubeNetState.cfopSolved(), reason: slice);

        final once = AlgCubeState.solved().applyAlgorithm(slice).stickers;
        expect(once[4], CubeColor.yellow);
        expect(once[13], CubeColor.orange);
        expect(once[22], CubeColor.green);
        expect(once[31], CubeColor.white);
        expect(once[40], CubeColor.red);
        expect(once[49], CubeColor.blue);
      }
    });

    test('wide moves equal face plus slice definitions', () {
      const definitions = {
        'r': "R M'",
        'l': 'L M',
        'u': "U E'",
        'd': 'D E',
        'f': 'F S',
        'b': "B S'",
        "Rw": "R M'",
        "Lw": 'L M',
        "Uw": "U E'",
        "Dw": 'D E',
        "Fw": 'F S',
        "Bw": "B S'",
      };
      for (final entry in definitions.entries) {
        final wide = AlgCubeState.solved().applyAlgorithm(entry.key);
        final expanded = AlgCubeState.solved().applyAlgorithm(entry.value);
        expect(wide.stickers, expanded.stickers, reason: entry.key);
      }
    });

    test('invertAlgorithm reverses and inverts moves', () {
      expect(
        AlgCubeState.invertAlgorithm("R U2 r' M x y2"),
        "y2 x' M' r U2 R'",
      );
      final original = "R U2 r' M x y2";
      final inverse = AlgCubeState.invertAlgorithm(original);
      expect(
        AlgCubeState.solved()
            .applyAlgorithm('$original $inverse')
            .isSolvedUpToRotation(),
        isTrue,
      );
      expect(
        () => AlgCubeState.invertAlgorithm('R3'),
        throwsFormatException,
      );
    });
  });

  group('algorithm validation', () {
    test('reports syntax errors without throwing', () {
      final validation = AlgCubeState.validateAlgorithm(
        algorithm: 'R3 U',
        expectedState: CubeNetState.cfopSolved(),
      );
      expect(validation.isValidSyntax, isFalse);
      expect(validation.solvesCase, isFalse);
      expect(validation.error, contains('R3'));
      expect(validation.warning, isNull);
    });

    test('accepts a solved-cube AUF only when post-AUF is allowed', () {
      final exact = AlgCubeState.validateAlgorithm(
        algorithm: "U'",
        expectedState: CubeNetState.cfopSolved(),
        allowPostAuf: false,
      );
      expect(exact.isValidSyntax, isTrue);
      expect(exact.solvesCase, isFalse);
      expect(exact.warning, isNotNull);

      final withAuf = AlgCubeState.validateAlgorithm(
        algorithm: "U'",
        expectedState: CubeNetState.cfopSolved(),
        allowPostAuf: true,
      );
      expect(withAuf.isValidSyntax, isTrue);
      expect(withAuf.solvesCase, isTrue);
      expect(withAuf.warning, isNull);
    });

    test('warns when valid notation does not solve the expected state', () {
      final check = AlgCubeState.validateAlgorithm(
        algorithm: "R U R' U'",
        expectedState: CubeNetState.cfopSolved(),
      );
      expect(check.isValidSyntax, isTrue);
      expect(check.solvesCase, isFalse);
      expect(check.warning, isNotNull);
      expect(check.normalized, "R U R' U'");
    });

    test('recognizes rotation-invariant solved faces', () {
      final state = AlgCubeState.solved()
          .applyAlgorithm('x')
          .applyAlgorithm('M2');
      expect(state.isSolvedUpToRotation(), isFalse);
      expect(
        AlgCubeState.solved()
            .applyAlgorithm("R U R' U'")
            .applyAlgorithm("U R U' R'")
            .isSolvedUpToRotation(),
        isTrue,
      );
    });
  });

  group('OLL validation', () {
    test('isOllSolved accepts solid yellow U with intact F2L regardless of PLL', () {
      // T-perm leaves U yellow and F2L solved, even though LL is permuted.
      final tPermState = AlgCubeState.solved().applyAlgorithm(
        "R U R' U' R' F R2 U' R' U' R U R' F'",
      );
      expect(tPermState.isSolvedUpToRotation(), isFalse);
      expect(tPermState.isOllSolved(), isTrue);

      // Sune alone leaves U non-yellow -> NOT OLL solved.
      final suneState = AlgCubeState.solved().applyAlgorithm("R U R' U R U2 R'");
      expect(suneState.isOllSolved(), isFalse);

      // Breaking F2L with R alone -> NOT OLL solved.
      final brokenF2l = AlgCubeState.solved().applyAlgorithm('R');
      expect(brokenF2l.isOllSolved(), isFalse);
    });

    test('isOllSolved handles algorithms ending with wide, slice, or cube rotations', () {
      final setup = AlgCubeState.solved().applyAlgorithm(
        AlgCubeState.invertAlgorithm("r U R' U' r' F R F'"),
      );
      expect(setup.isOllSolved(), isFalse);
      final solved = setup.applyAlgorithm("r U R' U' r' F R F'");
      expect(solved.isOllSolved(), isTrue);

      // Trailing x rotation still has yellow top / white bottom after orienting.
      final rotated = solved.applyAlgorithm('x');
      expect(rotated.isOllSolved(), isTrue);
    });

    test('validateOllAlgorithm distinguishes syntax errors, unsolved, and valid OLL', () {
      final suneCase = AlgCubeState.solved().applyAlgorithm(
        AlgCubeState.invertAlgorithm("R U R' U R U2 R'"),
      );

      final syntaxErr = AlgCubeState.validateOllAlgorithm(
        algorithm: 'Q2 U',
        expectedState: suneCase.toNetState(),
      );
      expect(syntaxErr.isValidSyntax, isFalse);
      expect(syntaxErr.solvesCase, isFalse);

      final wrongAlg = AlgCubeState.validateOllAlgorithm(
        algorithm: "R U R' U'",
        expectedState: suneCase.toNetState(),
      );
      expect(wrongAlg.isValidSyntax, isTrue);
      expect(wrongAlg.solvesCase, isFalse);
      expect(wrongAlg.warning, isNotNull);

      final rightAlg = AlgCubeState.validateOllAlgorithm(
        algorithm: "R U R' U R U2 R'",
        expectedState: suneCase.toNetState(),
      );
      expect(rightAlg.isValidSyntax, isTrue);
      expect(rightAlg.solvesCase, isTrue);
      expect(rightAlg.warning, isNull);
    });
  });

  group('F2L validation', () {
    test('isF2lSolved ignores U layer but checks cross and all 4 F2L slots', () {
      // Any LL alg (Sune, T-perm) leaves cross + all 4 F2L slots solved.
      final sune = AlgCubeState.solved().applyAlgorithm("R U R' U R U2 R'");
      expect(sune.isOllSolved(), isFalse);
      expect(sune.isF2lSolved(), isTrue);

      // Sexy move breaks FR pair -> NOT F2L solved.
      final brokenFr = AlgCubeState.solved().applyAlgorithm("R U R' U'");
      expect(brokenFr.isF2lSolved(), isFalse);

      // Breaking FL slot -> NOT F2L solved.
      final brokenFl = AlgCubeState.solved().applyAlgorithm("L' U' L");
      expect(brokenFl.isF2lSolved(), isFalse);

      // Trailing y rotation still resolves to canonical (D=W, F=G, R=O).
      final rotated = sune.applyAlgorithm("y'");
      expect(rotated.isF2lSolved(), isTrue);
    });

    test('validateF2lAlgorithm distinguishes syntax errors, unsolved, and valid F2L', () {
      final basicInsert = AlgCubeState.solved().applyAlgorithm(
        AlgCubeState.invertAlgorithm("R U R'"),
      );
      expect(basicInsert.isF2lSolved(), isFalse);

      final syntaxErr = AlgCubeState.validateF2lAlgorithm(
        algorithm: 'Z9 U',
        expectedState: basicInsert.toNetState(),
      );
      expect(syntaxErr.isValidSyntax, isFalse);
      expect(syntaxErr.solvesCase, isFalse);

      final wrongAlg = AlgCubeState.validateF2lAlgorithm(
        algorithm: 'U',
        expectedState: basicInsert.toNetState(),
      );
      expect(wrongAlg.isValidSyntax, isTrue);
      expect(wrongAlg.solvesCase, isFalse);
      expect(wrongAlg.warning, isNotNull);

      final rightAlg = AlgCubeState.validateF2lAlgorithm(
        algorithm: "R U R'",
        expectedState: basicInsert.toNetState(),
      );
      expect(rightAlg.isValidSyntax, isTrue);
      expect(rightAlg.solvesCase, isTrue);
      expect(rightAlg.warning, isNull);
    });
  });
}
