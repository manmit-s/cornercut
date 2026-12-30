import 'package:cornercut/features/learn/domain/alg_cube_state.dart';
import 'package:cornercut/features/learn/domain/oll_cases.dart';
import 'package:cornercut/features/timer/domain/cube_net_state.dart';
import 'package:flutter_test/flutter_test.dart';

/// Canonicalizes an OLL case's 21-sticker yellow mask across all 4 U-rotations
/// so rotated duplicates are caught automatically.
String _canonicalYellowMask(CubeNetState state) {
  List<int> extract(CubeNetState s) {
    final bits = <int>[];
    for (int i = 0; i < 9; i++) {
      bits.add(s.sticker(CubeFace.u, i) == CubeColor.yellow ? 1 : 0);
    }
    for (final col in [2, 1, 0]) {
      bits.add(s.sticker(CubeFace.b, col) == CubeColor.yellow ? 1 : 0);
    }
    for (final row in [2, 1, 0]) {
      bits.add(s.sticker(CubeFace.r, row) == CubeColor.yellow ? 1 : 0);
    }
    for (final col in [0, 1, 2]) {
      bits.add(s.sticker(CubeFace.f, col) == CubeColor.yellow ? 1 : 0);
    }
    for (final row in [0, 1, 2]) {
      bits.add(s.sticker(CubeFace.l, row) == CubeColor.yellow ? 1 : 0);
    }
    return bits;
  }

  final rotations = <String>[];
  var current = AlgCubeState.fromStickers(state.stickers);
  for (int i = 0; i < 4; i++) {
    rotations.add(extract(current.toNetState()).join());
    current = current.applyAlgorithm('U');
  }
  rotations.sort();
  return rotations.first;
}

void main() {
  test('contains all 57 unique OLL cases numbered 1 through 57', () {
    expect(ollCases.length, 57);
    final ids = ollCases.map((c) => c.id).toSet();
    final numbers = ollCases.map((c) => c.number).toSet();
    expect(ids.length, 57);
    expect(numbers, {for (int n = 1; n <= 57; n++) n});
  });

  test('no two OLL cases share the same orientation mask up to U rotation', () {
    final seen = <String, String>{};
    for (final ollCase in ollCases) {
      final signature = _canonicalYellowMask(ollCase.expectedState);
      expect(
        seen.containsKey(signature),
        isFalse,
        reason:
            '${ollCase.label} duplicates ${seen[signature]} up to U rotation',
      );
      seen[signature] = ollCase.label;
    }
  });

  test('every OLL expected state has solved F2L and valid yellow count', () {
    for (final ollCase in ollCases) {
      final state = ollCase.expectedState;
      final algState = AlgCubeState.fromStickers(state.stickers);
      expect(
        algState.isOllSolved(),
        isFalse,
        reason: '${ollCase.label} should not start already oriented',
      );

      // Bottom white face and bottom two rows of every side face are solved.
      for (int i = 0; i < 9; i++) {
        expect(
          state.sticker(CubeFace.d, i),
          CubeColor.white,
          reason: '${ollCase.label} D[$i] not white',
        );
      }
      for (final face in [CubeFace.r, CubeFace.f, CubeFace.l, CubeFace.b]) {
        final center = state.sticker(face, 4);
        for (int i = 3; i < 9; i++) {
          expect(
            state.sticker(face, i),
            center,
            reason: '${ollCase.label} $face[$i] broke F2L',
          );
        }
      }

      // Exactly 9 yellow stickers in the last layer.
      int yellowCount = 0;
      for (int i = 0; i < 9; i++) {
        if (state.sticker(CubeFace.u, i) == CubeColor.yellow) {
          yellowCount++;
        }
      }
      for (final face in [CubeFace.r, CubeFace.f, CubeFace.l, CubeFace.b]) {
        for (int i = 0; i < 3; i++) {
          if (state.sticker(face, i) == CubeColor.yellow) {
            yellowCount++;
          }
        }
      }
      expect(
        yellowCount,
        9,
        reason: '${ollCase.label} must have exactly 9 yellow LL stickers',
      );
    }
  });

  test('every built-in OLL algorithm orients its independent expected state', () {
    final failures = <String>[];
    for (final ollCase in ollCases) {
      final check = AlgCubeState.validateOllAlgorithm(
        algorithm: ollCase.standardAlgorithm,
        expectedState: ollCase.expectedState,
      );
      if (!check.isValidSyntax || !check.solvesCase) {
        failures.add(
          '${ollCase.label}: ${check.error ?? check.warning} '
          '(alg: ${ollCase.standardAlgorithm})',
        );
      }
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });
}
