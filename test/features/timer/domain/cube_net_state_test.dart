import 'package:cornercut/features/timer/domain/cube_net_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('solved state has uniform faces in standard WCA orientation', () {
    final cube = CubeNetState.solved();

    expect(cube.face(CubeFace.u), List.filled(9, CubeColor.white));
    expect(cube.face(CubeFace.d), List.filled(9, CubeColor.yellow));
    expect(cube.face(CubeFace.f), List.filled(9, CubeColor.green));
    expect(cube.face(CubeFace.b), List.filled(9, CubeColor.blue));
    expect(cube.face(CubeFace.l), List.filled(9, CubeColor.orange));
    expect(cube.face(CubeFace.r), List.filled(9, CubeColor.red));
  });

  test('each face move followed by its inverse returns to solved', () {
    for (final move in ['U', 'D', 'L', 'R', 'F', 'B']) {
      final cube = CubeNetState.fromScramble("$move $move'");
      expect(cube, CubeNetState.solved(), reason: '$move $move\' should cancel');

      final four = CubeNetState.fromScramble('$move $move $move $move');
      expect(four, CubeNetState.solved(), reason: '$move x4 should cancel');

      final two = CubeNetState.fromScramble('${move}2 ${move}2');
      expect(two, CubeNetState.solved(), reason: '${move}2 x2 should cancel');
    }
  });

  test('sexy move (R U R\' U\') repeated 6 times returns to solved', () {
    final cube = CubeNetState.fromScramble(
      List.filled(6, "R U R' U'").join(' '),
    );
    expect(cube, CubeNetState.solved());
  });

  test('R move cycles F -> U -> B -> D correctly', () {
    final cube = CubeNetState.fromScramble('R');
    // Right column of F (2, 5, 8) moves to U (2, 5, 8)
    expect(cube.sticker(CubeFace.u, 2), CubeColor.green);
    expect(cube.sticker(CubeFace.u, 5), CubeColor.green);
    expect(cube.sticker(CubeFace.u, 8), CubeColor.green);
    // U right column moves to B left column (reversed: 6, 3, 0)
    expect(cube.sticker(CubeFace.b, 6), CubeColor.white);
    expect(cube.sticker(CubeFace.b, 3), CubeColor.white);
    expect(cube.sticker(CubeFace.b, 0), CubeColor.white);
    // B left column moves to D right column (reversed: 8, 5, 2)
    expect(cube.sticker(CubeFace.d, 8), CubeColor.blue);
    expect(cube.sticker(CubeFace.d, 5), CubeColor.blue);
    expect(cube.sticker(CubeFace.d, 2), CubeColor.blue);
    // D right column moves to F right column (2, 5, 8)
    expect(cube.sticker(CubeFace.f, 2), CubeColor.yellow);
    expect(cube.sticker(CubeFace.f, 5), CubeColor.yellow);
    expect(cube.sticker(CubeFace.f, 8), CubeColor.yellow);
  });

  test('scramble preserves 9 stickers per color and ignores blank tokens', () {
    final cube = CubeNetState.fromScramble("R U2 F' L D  B2 R' U F2 D'");
    final counts = <CubeColor, int>{};
    for (final face in CubeFace.values) {
      for (final color in cube.face(face)) {
        counts[color] = (counts[color] ?? 0) + 1;
      }
    }
    for (final color in CubeColor.values) {
      expect(counts[color], 9);
    }
    // Center stickers never move on outer-face turns
    expect(cube.sticker(CubeFace.u, 4), CubeColor.white);
    expect(cube.sticker(CubeFace.f, 4), CubeColor.green);
    expect(cube.sticker(CubeFace.r, 4), CubeColor.red);
    expect(cube.sticker(CubeFace.l, 4), CubeColor.orange);
    expect(cube.sticker(CubeFace.b, 4), CubeColor.blue);
    expect(cube.sticker(CubeFace.d, 4), CubeColor.yellow);
  });

  test('cfopSolved uses yellow top with white bottom and leaves WCA solved untouched', () {
    final cfop = CubeNetState.cfopSolved();
    final wca = CubeNetState.solved();

    expect(cfop.face(CubeFace.u), List.filled(9, CubeColor.yellow));
    expect(cfop.face(CubeFace.r), List.filled(9, CubeColor.orange));
    expect(cfop.face(CubeFace.f), List.filled(9, CubeColor.green));
    expect(cfop.face(CubeFace.d), List.filled(9, CubeColor.white));
    expect(cfop.face(CubeFace.l), List.filled(9, CubeColor.red));
    expect(cfop.face(CubeFace.b), List.filled(9, CubeColor.blue));

    expect(wca.face(CubeFace.u), List.filled(9, CubeColor.white));
    expect(wca.face(CubeFace.d), List.filled(9, CubeColor.yellow));
    expect(cfop, isNot(wca));
  });

  test('fromStickers creates an immutable copy and validates length', () {
    final source = List<CubeColor>.from(CubeNetState.cfopSolved().stickers);
    final state = CubeNetState.fromStickers(source);
    source[0] = CubeColor.white;

    expect(state.sticker(CubeFace.u, 0), CubeColor.yellow);
    expect(state.stickers.length, 54);
    expect(
      () => CubeNetState.fromStickers(const [CubeColor.white]),
      throwsArgumentError,
    );
  });

  test('applyFaceQuarterTurn matches scramble simulation and cancels after four turns', () {
    for (final face in ['U', 'R', 'F', 'D', 'L', 'B']) {
      final expected = CubeNetState.fromScramble('$face $face');
      final stickers = List<CubeColor>.from(CubeNetState.solved().stickers);
      CubeNetState.applyFaceQuarterTurn(stickers, face);
      CubeNetState.applyFaceQuarterTurn(stickers, face);
      expect(CubeNetState.fromStickers(stickers), expected, reason: '$face x2');

      for (int i = 0; i < 2; i++) {
        CubeNetState.applyFaceQuarterTurn(stickers, face);
      }
      expect(
        CubeNetState.fromStickers(stickers),
        CubeNetState.solved(),
        reason: '$face x4',
      );
    }

    expect(
      () => CubeNetState.applyFaceQuarterTurn(
        List<CubeColor>.filled(54, CubeColor.white),
        'X',
      ),
      throwsArgumentError,
    );
  });

  test('validateAndNormalizeScramble accepts valid moves and rejects invalid input', () {
    final valid = validateAndNormalizeScramble("  r   u2   f'  l  d ");
    expect(valid.isValid, isTrue);
    expect(valid.normalized, "R U2 F' L D");

    final empty = validateAndNormalizeScramble('   ');
    expect(empty.isValid, isFalse);
    expect(empty.error, isNotNull);

    final badMove = validateAndNormalizeScramble("R X U'");
    expect(badMove.isValid, isFalse);
    expect(badMove.error, contains('X'));

    final badMod = validateAndNormalizeScramble("R3 U");
    expect(badMod.isValid, isFalse);
    expect(badMod.error, contains('R3'));
  });
}
