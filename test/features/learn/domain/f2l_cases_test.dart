import 'package:cornercut/features/learn/domain/alg_cube_state.dart';
import 'package:cornercut/features/learn/domain/f2l_cases.dart';
import 'package:cornercut/features/timer/domain/cube_net_state.dart';
import 'package:flutter_test/flutter_test.dart';

bool _crossAndOtherSlotsIntact(List<CubeColor> s) {
  // White cross edges: D[1,3,5,7]=white, F[7]=G, R[7]=O, B[7]=B, L[7]=R.
  for (final i in const [28, 30, 32, 34]) {
    if (s[i] != CubeColor.white) return false;
  }
  if (s[25] != CubeColor.green ||
      s[16] != CubeColor.orange ||
      s[52] != CubeColor.blue ||
      s[43] != CubeColor.red) {
    return false;
  }
  // FL: D[0]=W, F[6]=G, L[8]=R, F[3]=G, L[5]=R.
  if (s[27] != CubeColor.white ||
      s[24] != CubeColor.green ||
      s[44] != CubeColor.red ||
      s[21] != CubeColor.green ||
      s[41] != CubeColor.red) {
    return false;
  }
  // BL: D[6]=W, L[6]=R, B[8]=B, L[3]=R, B[5]=B.
  if (s[33] != CubeColor.white ||
      s[42] != CubeColor.red ||
      s[53] != CubeColor.blue ||
      s[39] != CubeColor.red ||
      s[50] != CubeColor.blue) {
    return false;
  }
  // BR: D[8]=W, B[6]=B, R[8]=O, B[3]=B, R[5]=O.
  if (s[35] != CubeColor.white ||
      s[51] != CubeColor.blue ||
      s[17] != CubeColor.orange ||
      s[48] != CubeColor.blue ||
      s[14] != CubeColor.orange) {
    return false;
  }
  return true;
}

void main() {
  test('contains all 41 unique F2L cases numbered 1 through 41', () {
    expect(f2lCases.length, 41);
    final ids = f2lCases.map((c) => c.id).toSet();
    final numbers = f2lCases.map((c) => c.number).toSet();
    expect(ids.length, 41);
    expect(numbers, {for (int n = 1; n <= 41; n++) n});
  });

  test('no two F2L cases share the same independent corner/edge specification', () {
    final seen = <String, String>{};
    for (final f2lCase in f2lCases) {
      final signature =
          '${f2lCase.cornerSlot.name}:${f2lCase.cornerWhiteFace}|'
          '${f2lCase.edgeSlot.name}:${f2lCase.edgeGreenFace}';
      expect(
        seen.containsKey(signature),
        isFalse,
        reason: '${f2lCase.label} duplicates ${seen[signature]} ($signature)',
      );
      seen[signature] = f2lCase.label;
    }
  });

  test('every F2L expected state keeps white cross and FL/BL/BR intact', () {
    for (final f2lCase in f2lCases) {
      final stickers = f2lCase.expectedState.stickers;
      expect(
        _crossAndOtherSlotsIntact(stickers),
        isTrue,
        reason: '${f2lCase.label} broke white cross or another F2L slot',
      );
      expect(
        AlgCubeState.fromStickers(stickers).isF2lSolved(),
        isFalse,
        reason: '${f2lCase.label} must not start already solved',
      );
    }
  });

  test('every built-in F2L algorithm solves its independent expected state', () {
    final failures = <String>[];
    for (final f2lCase in f2lCases) {
      final check = AlgCubeState.validateF2lAlgorithm(
        algorithm: f2lCase.standardAlgorithm,
        expectedState: f2lCase.expectedState,
      );
      if (!check.isValidSyntax || !check.solvesCase) {
        failures.add(
          '${f2lCase.label}: ${check.error ?? check.warning} '
          '(alg: ${f2lCase.standardAlgorithm})',
        );
      }
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });
}
