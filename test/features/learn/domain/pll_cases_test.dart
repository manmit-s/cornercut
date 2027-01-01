import 'package:cornercut/features/learn/domain/alg_cube_state.dart';
import 'package:cornercut/features/learn/domain/pll_cases.dart';
import 'package:cornercut/features/timer/domain/cube_net_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('contains exactly the 21 standard PLL cases with accurate letter names', () {
    expect(pllCases.length, 21);
    expect(
      pllCases.map((c) => c.label).toSet(),
      {
        'Aa',
        'Ab',
        'E',
        'F',
        'Ga',
        'Gb',
        'Gc',
        'Gd',
        'H',
        'Ja',
        'Jb',
        'Na',
        'Nb',
        'Ra',
        'Rb',
        'T',
        'Ua',
        'Ub',
        'V',
        'Y',
        'Z',
      },
    );
    expect(pllCases.map((c) => c.id).toSet().length, 21);
    expect(pllCaseById('T').label, 'T');
  });

  test('group filter counts match 4 edges, 3 corners, 6 adjacent, 4 diagonal, 4 G perms', () {
    expect(pllCasesByGroup(PllGroup.edges).map((c) => c.label).toSet(), {'H', 'Ua', 'Ub', 'Z'});
    expect(pllCasesByGroup(PllGroup.corners).map((c) => c.label).toSet(), {'Aa', 'Ab', 'E'});
    expect(
      pllCasesByGroup(PllGroup.adjacent).map((c) => c.label).toSet(),
      {'T', 'F', 'Ja', 'Jb', 'Ra', 'Rb'},
    );
    expect(pllCasesByGroup(PllGroup.diagonal).map((c) => c.label).toSet(), {'V', 'Y', 'Na', 'Nb'});
    expect(pllCasesByGroup(PllGroup.gPerms).map((c) => c.label).toSet(), {'Ga', 'Gb', 'Gc', 'Gd'});

    expect(pllCasesByGroup(PllGroup.edges).length, 4);
    expect(pllCasesByGroup(PllGroup.corners).length, 3);
    expect(pllCasesByGroup(PllGroup.adjacent).length, 6);
    expect(pllCasesByGroup(PllGroup.diagonal).length, 4);
    expect(pllCasesByGroup(PllGroup.gPerms).length, 4);
  });

  test('stored standard algorithms use normalized notation without forbidden shorthand', () {
    final forbidden = RegExp(r"R3|L3|U3|D3|F3|B3|2'|\)\d");
    for (final pllCase in pllCases) {
      expect(
        pllCase.standardAlgorithm,
        isNot(matches(forbidden)),
        reason: pllCase.id,
      );
      final parsed = AlgCubeState.parseAlgorithm(pllCase.standardAlgorithm);
      expect(parsed.isValid, isTrue, reason: '${pllCase.id}: ${parsed.error}');
      expect(
        parsed.normalized,
        pllCase.standardAlgorithm,
        reason: '${pllCase.id} should already be canonical',
      );
    }
  });

  test('expected states are pure PLL states with yellow U stickers and solved lower layers', () {
    final solved = CubeNetState.cfopSolved();
    for (final pllCase in pllCases) {
      final state = pllCase.expectedState;
      expect(state.stickers.length, 54);

      // All U-layer top stickers are still yellow (orientations preserved).
      for (int i = 0; i < 9; i++) {
        expect(state.sticker(CubeFace.u, i), CubeColor.yellow, reason: '${pllCase.id} U[$i]');
      }
      // Top rows of sides are part of the U layer; rows 1 and 2 + D are untouched.
      for (final face in [CubeFace.r, CubeFace.f, CubeFace.l, CubeFace.b]) {
        for (int i = 3; i < 9; i++) {
          expect(
            state.sticker(face, i),
            solved.sticker(face, i),
            reason: '${pllCase.id} ${face.name}[$i]',
          );
        }
      }
      for (int i = 0; i < 9; i++) {
        expect(state.sticker(CubeFace.d, i), CubeColor.white, reason: '${pllCase.id} D[$i]');
      }
      // Centers remain in the CFOP orientation.
      for (final face in CubeFace.values) {
        expect(state.sticker(face, 4), solved.sticker(face, 4), reason: '${pllCase.id} ${face.name} center');
      }
    }
    expect(
      pllCases.map((c) => c.expectedState).toSet().length,
      21,
      reason: 'Every case must have a distinct explicit expected sticker state',
    );
  });

  test('each built-in algorithm solves only its declared independent expected state (up to post-AUF)', () {
    for (final pllCase in pllCases) {
      final ownCheck = AlgCubeState.validateAlgorithm(
        algorithm: pllCase.standardAlgorithm,
        expectedState: pllCase.expectedState,
      );
      expect(ownCheck.isValidSyntax, isTrue, reason: pllCase.id);
      expect(ownCheck.solvesCase, isTrue, reason: '${pllCase.id}: ${ownCheck.warning}');

      for (final other in pllCases) {
        if (other.id == pllCase.id) {
          continue;
        }
        final otherCheck = AlgCubeState.validateAlgorithm(
          algorithm: pllCase.standardAlgorithm,
          expectedState: other.expectedState,
        );
        expect(
          otherCheck.solvesCase,
          isFalse,
          reason: '${pllCase.id} algorithm unexpectedly solved ${other.id}',
        );
      }
    }
  });

  test('cycles are explicit and internally consistent for every case', () {
    const corners = {'UFR', 'UFL', 'UBL', 'UBR'};
    const edges = {'UF', 'UR', 'UB', 'UL'};
    for (final pllCase in pllCases) {
      for (final cycle in [...pllCase.cornerCycles, ...pllCase.edgeCycles]) {
        expect(cycle.length, greaterThanOrEqualTo(2), reason: pllCase.id);
        expect(cycle.toSet().length, cycle.length, reason: '${pllCase.id}: no duplicate in cycle');
      }
      for (final cycle in pllCase.cornerCycles) {
        expect(corners.containsAll(cycle), isTrue, reason: pllCase.id);
      }
      for (final cycle in pllCase.edgeCycles) {
        expect(edges.containsAll(cycle), isTrue, reason: pllCase.id);
      }
    }
  });

  test('every PLL case has 3 to 4 unique, canonical, verified same-angle built-in algorithms', () {
    final forbidden = RegExp(r"R3|L3|U3|D3|F3|B3|2'|\)\d");
    final failures = <String>[];
    for (final pllCase in pllCases) {
      final options = pllCase.allBuiltInAlgorithms;
      if (options.length < 3 || options.length > 4) {
        failures.add('${pllCase.id}: expected 3-4 algs, got ${options.length}');
      }
      final seenAlgs = <String>{};
      final seenIds = <String>{};
      for (final opt in options) {
        if (!opt.isPrimary) {
          if (!opt.id!.startsWith('builtin:${pllCase.id}:')) {
            failures.add('${pllCase.id}: bad id ${opt.id}');
          }
          if (!seenIds.add(opt.id!)) {
            failures.add('${pllCase.id}: duplicate id ${opt.id}');
          }
        }
        if (forbidden.hasMatch(opt.algorithm)) {
          failures.add('${pllCase.id} [${opt.tag}]: forbidden shorthand ${opt.algorithm}');
        }
        final parsed = AlgCubeState.parseAlgorithm(opt.algorithm);
        if (!parsed.isValid) {
          failures.add('${pllCase.id} [${opt.tag}]: invalid syntax (${parsed.error})');
          continue;
        }
        if (parsed.normalized != opt.algorithm) {
          failures.add('${pllCase.id} [${opt.tag}]: not canonical -> ${parsed.normalized}');
        }
        if (!seenAlgs.add(parsed.normalized!)) {
          failures.add('${pllCase.id} [${opt.tag}]: duplicate algorithm');
        }
        final check = AlgCubeState.validateAlgorithm(
          algorithm: opt.algorithm,
          expectedState: pllCase.expectedState,
        );
        if (!check.solvesCase) {
          failures.add('${pllCase.id} [${opt.tag}]: DOES NOT SOLVE (${opt.algorithm})');
        }
      }
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });
}
