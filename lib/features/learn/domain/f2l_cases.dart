import 'package:cornercut/features/learn/domain/built_in_alg.dart';
import 'package:cornercut/features/timer/domain/cube_net_state.dart';

/// F2L case families used for the Learn filter chips.
enum F2lGroup {
  basic,
  topSide,
  whiteUp,
  cornerInSlot,
  edgeInSlot,
  bothInSlot,
}

/// Slot position for the target white–green–orange F2L corner.
enum F2lCornerSlot { ufr, fr }

/// Slot position for the target green–orange F2L edge.
enum F2lEdgeSlot { uf, ur, ub, ul, fr }

/// One of the 41 standard F2L cases targeting the `FR` slot
/// (`U = yellow`, `D = white`, `F = green`, `R = orange`).
class F2lCase {
  final String id;
  final int number;
  final String label;
  final F2lGroup group;
  final F2lCornerSlot cornerSlot;
  final String cornerWhiteFace;
  final F2lEdgeSlot edgeSlot;
  final String edgeGreenFace;
  final String standardAlgorithm;
  final String standardTag;
  final List<BuiltInAlg> alternativeAlgorithms;
  final CubeNetState expectedState;

  const F2lCase({
    required this.id,
    required this.number,
    required this.label,
    required this.group,
    required this.cornerSlot,
    required this.cornerWhiteFace,
    required this.edgeSlot,
    required this.edgeGreenFace,
    required this.standardAlgorithm,
    this.standardTag = 'Standard',
    this.alternativeAlgorithms = const [],
    required this.expectedState,
  });

  /// Primary standard algorithm followed by all curated built-in alternatives.
  List<BuiltInAlg> get allBuiltInAlgorithms => [
        BuiltInAlg(id: null, algorithm: standardAlgorithm, tag: standardTag),
        ...alternativeAlgorithms,
      ];
}

// Face offsets in CubeNetState: U=0, R=9, F=18, D=27, L=36, B=45.
// Corner indices ordered clockwise viewed from outside the corner.
const Map<F2lCornerSlot, List<int>> _cornerIndices = {
  F2lCornerSlot.ufr: [8, 9, 20], // (U:8, R:0, F:2)
  F2lCornerSlot.fr: [29, 26, 15], // (D:2, F:8, R:6)
};

const Map<F2lCornerSlot, List<String>> _cornerFaceNames = {
  F2lCornerSlot.ufr: ['U', 'R', 'F'],
  F2lCornerSlot.fr: ['D', 'F', 'R'],
};

const Map<F2lEdgeSlot, List<int>> _edgeIndices = {
  F2lEdgeSlot.uf: [7, 19], // (U:7, F:1)
  F2lEdgeSlot.ur: [5, 10], // (U:5, R:1)
  F2lEdgeSlot.ub: [1, 46], // (U:1, B:1)
  F2lEdgeSlot.ul: [3, 37], // (U:3, L:1)
  F2lEdgeSlot.fr: [23, 12], // (F:5, R:3)
};

const Map<F2lEdgeSlot, List<String>> _edgeFaceNames = {
  F2lEdgeSlot.uf: ['U', 'F'],
  F2lEdgeSlot.ur: ['U', 'R'],
  F2lEdgeSlot.ub: ['U', 'B'],
  F2lEdgeSlot.ul: ['U', 'L'],
  F2lEdgeSlot.fr: ['F', 'R'],
};

/// Builds an F2L [CubeNetState] independently from `(corner, edge)` piece specs.
///
/// The white cross and the three solved slots (`FL`, `BL`, `BR`) stay solved;
/// the target corner (white–green–orange) and target edge (green–orange) are
/// placed explicitly at their specified slots and orientations, while any
/// unused U-layer slots hold muted neutral yellow-layer placeholders.
CubeNetState _buildF2lState({
  required String id,
  required F2lCornerSlot cornerSlot,
  required String cornerWhiteFace,
  required F2lEdgeSlot edgeSlot,
  required String edgeGreenFace,
}) {
  final s = List<CubeColor>.from(CubeNetState.cfopSolved().stickers);

  // Neutralize the U-layer corners/edges AND the target FR slot first so no
  // duplicate white–green–orange or green–orange sticker remains.
  for (final indices in const [
    [0, 36, 47],
    [2, 45, 11],
    [6, 18, 38],
    [8, 9, 20],
    [29, 26, 15],
  ]) {
    for (final idx in indices) {
      s[idx] = CubeColor.yellow;
    }
  }
  for (final indices in const [
    [1, 46],
    [3, 37],
    [5, 10],
    [7, 19],
    [23, 12],
  ]) {
    for (final idx in indices) {
      s[idx] = CubeColor.yellow;
    }
  }

  // Place target corner (CW solved colors viewed from outside:
  // FR is (D:2, F:8, R:6) = [W, G, O]; UFR is (U:8, R:0, F:2) = [W, G, O]?
  // Verify exact chirality: stand outside UFR -> U (top) -> R (right) -> F (left)
  // is CW. When white sits on U (from solved FR via R U' R' -> F2L 1!), green
  // sits on F and orange sits on R -> CW order is [white, orange, green]!)
  final cIndices = _cornerIndices[cornerSlot]!;
  final cFaces = _cornerFaceNames[cornerSlot]!;
  final whitePos = cFaces.indexOf(cornerWhiteFace);
  if (whitePos < 0) {
    throw ArgumentError('$id invalid cornerWhiteFace "$cornerWhiteFace".');
  }
  final solvedCornerColors = const [
    CubeColor.white,
    CubeColor.green,
    CubeColor.orange,
  ];
  for (int i = 0; i < 3; i++) {
    s[cIndices[(i + whitePos) % 3]] = solvedCornerColors[i];
  }

  // Place target edge (green, orange).
  final eIndices = _edgeIndices[edgeSlot]!;
  final eFaces = _edgeFaceNames[edgeSlot]!;
  final greenPos = eFaces.indexOf(edgeGreenFace);
  if (greenPos < 0) {
    throw ArgumentError('$id invalid edgeGreenFace "$edgeGreenFace".');
  }
  s[eIndices[greenPos]] = CubeColor.green;
  s[eIndices[1 - greenPos]] = CubeColor.orange;

  return CubeNetState.fromStickers(s);
}

F2lCase _f2l({
  required int number,
  required F2lGroup group,
  required F2lCornerSlot corner,
  required String whiteFace,
  required F2lEdgeSlot edge,
  required String greenFace,
  required String algorithm,
}) {
  final id = 'F2L_$number';
  return F2lCase(
    id: id,
    number: number,
    label: 'F2L $number',
    group: group,
    cornerSlot: corner,
    cornerWhiteFace: whiteFace,
    edgeSlot: edge,
    edgeGreenFace: greenFace,
    standardAlgorithm: algorithm,
    expectedState: _buildF2lState(
      id: id,
      cornerSlot: corner,
      cornerWhiteFace: whiteFace,
      edgeSlot: edge,
      edgeGreenFace: greenFace,
    ),
  );
}

/// All 41 standard F2L cases targeting the `FR` slot (excluding solved).
///
/// Case categorization follows the public Speedsolving Wiki F2L index, using
/// rotation-free `R/U/F` sequences targeting the `FR` slot (`U = yellow`,
/// `D = white`, `F = green`, `R = orange`) so every case preserves `FL/BL/BR`
/// and the white cross. Mathematically verified by
/// `test/features/learn/domain/f2l_cases_test.dart`.
/// Diagrams are generated procedurally from `expectedState` (no copied art).
final List<F2lCase> f2lCases = [
  // ── Basic Inserts (4: F2L 1–4) ───────────────────────────────────────────
  _f2l(
    number: 1,
    group: F2lGroup.basic,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'F',
    edge: F2lEdgeSlot.ur,
    greenFace: 'U',
    algorithm: "U R U' R'",
  ),
  _f2l(
    number: 2,
    group: F2lGroup.basic,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'R',
    edge: F2lEdgeSlot.uf,
    greenFace: 'F',
    algorithm: "U' F' U F",
  ),
  _f2l(
    number: 3,
    group: F2lGroup.basic,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'F',
    edge: F2lEdgeSlot.ul,
    greenFace: 'L',
    algorithm: "F' U' F",
  ),
  _f2l(
    number: 4,
    group: F2lGroup.basic,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'R',
    edge: F2lEdgeSlot.ub,
    greenFace: 'U',
    algorithm: "R U R'",
  ),

  // ── Corner White on Side, Both in U (12: F2L 5–16) ───────────────────────
  _f2l(
    number: 5,
    group: F2lGroup.topSide,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'F',
    edge: F2lEdgeSlot.ub,
    greenFace: 'U',
    algorithm: "U' R U R' U2 R U' R'",
  ),
  _f2l(
    number: 6,
    group: F2lGroup.topSide,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'R',
    edge: F2lEdgeSlot.ul,
    greenFace: 'L',
    algorithm: "U F' U' F U2 F' U F",
  ),
  _f2l(
    number: 7,
    group: F2lGroup.topSide,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'F',
    edge: F2lEdgeSlot.ul,
    greenFace: 'U',
    algorithm: "U' R U2 R' U2 R U' R'",
  ),
  _f2l(
    number: 8,
    group: F2lGroup.topSide,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'R',
    edge: F2lEdgeSlot.ub,
    greenFace: 'B',
    algorithm: "U F' U2 F U2 F' U F",
  ),
  _f2l(
    number: 9,
    group: F2lGroup.topSide,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'R',
    edge: F2lEdgeSlot.ur,
    greenFace: 'U',
    algorithm: "U' R U' R' U R U R'",
  ),
  _f2l(
    number: 10,
    group: F2lGroup.topSide,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'F',
    edge: F2lEdgeSlot.uf,
    greenFace: 'F',
    algorithm: "U F' U F U' F' U' F",
  ),
  _f2l(
    number: 11,
    group: F2lGroup.topSide,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'F',
    edge: F2lEdgeSlot.ur,
    greenFace: 'R',
    algorithm: "U' R U2 R' U F' U' F",
  ),
  _f2l(
    number: 12,
    group: F2lGroup.topSide,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'R',
    edge: F2lEdgeSlot.uf,
    greenFace: 'U',
    algorithm: "R' U2 R2 U R2 U R",
  ),
  _f2l(
    number: 13,
    group: F2lGroup.topSide,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'R',
    edge: F2lEdgeSlot.ul,
    greenFace: 'U',
    algorithm: "R U R' F' U F U R U' R'",
  ),
  _f2l(
    number: 14,
    group: F2lGroup.topSide,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'F',
    edge: F2lEdgeSlot.ub,
    greenFace: 'B',
    algorithm: "F' U2 F R U2 R' U R U R'",
  ),
  _f2l(
    number: 15,
    group: F2lGroup.topSide,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'F',
    edge: F2lEdgeSlot.uf,
    greenFace: 'U',
    algorithm: "R U R' U2 R U' R' U R U' R'",
  ),
  _f2l(
    number: 16,
    group: F2lGroup.topSide,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'R',
    edge: F2lEdgeSlot.ur,
    greenFace: 'R',
    algorithm: "R U' R' U2 F' U' F",
  ),

  // ── Corner White Facing Up (8: F2L 17–24) ────────────────────────────────
  _f2l(
    number: 17,
    group: F2lGroup.whiteUp,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'U',
    edge: F2lEdgeSlot.ur,
    greenFace: 'U',
    algorithm: "R U2 R' U' R U R'",
  ),
  _f2l(
    number: 18,
    group: F2lGroup.whiteUp,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'U',
    edge: F2lEdgeSlot.uf,
    greenFace: 'F',
    algorithm: "F' U2 F U F' U' F",
  ),
  _f2l(
    number: 19,
    group: F2lGroup.whiteUp,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'U',
    edge: F2lEdgeSlot.ub,
    greenFace: 'U',
    algorithm: "U R U2 R' U R U' R'",
  ),
  _f2l(
    number: 20,
    group: F2lGroup.whiteUp,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'U',
    edge: F2lEdgeSlot.ul,
    greenFace: 'L',
    algorithm: "U' F' U2 F U' F' U F",
  ),
  _f2l(
    number: 21,
    group: F2lGroup.whiteUp,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'U',
    edge: F2lEdgeSlot.ul,
    greenFace: 'U',
    algorithm: "R U' R' U2 R U R'",
  ),
  _f2l(
    number: 22,
    group: F2lGroup.whiteUp,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'U',
    edge: F2lEdgeSlot.ub,
    greenFace: 'B',
    algorithm: "F' U F U2 F' U' F",
  ),
  _f2l(
    number: 23,
    group: F2lGroup.whiteUp,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'U',
    edge: F2lEdgeSlot.uf,
    greenFace: 'U',
    algorithm: "R U R' U2 R U R' U' R U R'",
  ),
  _f2l(
    number: 24,
    group: F2lGroup.whiteUp,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'U',
    edge: F2lEdgeSlot.ur,
    greenFace: 'R',
    algorithm: "F U R U' R' F' R U' R'",
  ),

  // ── Corner in Slot, Edge in U (6: F2L 25–30) ─────────────────────────────
  _f2l(
    number: 25,
    group: F2lGroup.cornerInSlot,
    corner: F2lCornerSlot.fr,
    whiteFace: 'D',
    edge: F2lEdgeSlot.ur,
    greenFace: 'U',
    algorithm: "U' F' U F U R U' R'",
  ),
  _f2l(
    number: 26,
    group: F2lGroup.cornerInSlot,
    corner: F2lCornerSlot.fr,
    whiteFace: 'D',
    edge: F2lEdgeSlot.uf,
    greenFace: 'F',
    algorithm: "U R U' R' U' F' U F",
  ),
  _f2l(
    number: 27,
    group: F2lGroup.cornerInSlot,
    corner: F2lCornerSlot.fr,
    whiteFace: 'F',
    edge: F2lEdgeSlot.ur,
    greenFace: 'U',
    algorithm: "R U' R' U R U' R'",
  ),
  _f2l(
    number: 28,
    group: F2lGroup.cornerInSlot,
    corner: F2lCornerSlot.fr,
    whiteFace: 'R',
    edge: F2lEdgeSlot.uf,
    greenFace: 'F',
    algorithm: "R U R' U' F R' F' R",
  ),
  _f2l(
    number: 29,
    group: F2lGroup.cornerInSlot,
    corner: F2lCornerSlot.fr,
    whiteFace: 'F',
    edge: F2lEdgeSlot.uf,
    greenFace: 'F',
    algorithm: "R' F R F' R' F R F'",
  ),
  _f2l(
    number: 30,
    group: F2lGroup.cornerInSlot,
    corner: F2lCornerSlot.fr,
    whiteFace: 'R',
    edge: F2lEdgeSlot.ur,
    greenFace: 'U',
    algorithm: "R U R' U' R U R'",
  ),

  // ── Corner in U, Edge in Slot (6: F2L 31–36) ─────────────────────────────
  _f2l(
    number: 31,
    group: F2lGroup.edgeInSlot,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'U',
    edge: F2lEdgeSlot.fr,
    greenFace: 'R',
    algorithm: "U' R' F R F' R U' R'",
  ),
  _f2l(
    number: 32,
    group: F2lGroup.edgeInSlot,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'U',
    edge: F2lEdgeSlot.fr,
    greenFace: 'F',
    algorithm: "R U R' U' R U R' U' R U R'",
  ),
  _f2l(
    number: 33,
    group: F2lGroup.edgeInSlot,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'F',
    edge: F2lEdgeSlot.fr,
    greenFace: 'F',
    algorithm: "U' R U' R' U2 R U' R'",
  ),
  _f2l(
    number: 34,
    group: F2lGroup.edgeInSlot,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'R',
    edge: F2lEdgeSlot.fr,
    greenFace: 'F',
    algorithm: "U R U R' U2 R U R'",
  ),
  _f2l(
    number: 35,
    group: F2lGroup.edgeInSlot,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'F',
    edge: F2lEdgeSlot.fr,
    greenFace: 'R',
    algorithm: "U' R U R' U F' U' F",
  ),
  _f2l(
    number: 36,
    group: F2lGroup.edgeInSlot,
    corner: F2lCornerSlot.ufr,
    whiteFace: 'R',
    edge: F2lEdgeSlot.fr,
    greenFace: 'R',
    algorithm: "U F' U' F U' R U R'",
  ),

  // ── Both Corner & Edge in Slot (5: F2L 37–41) ────────────────────────────
  _f2l(
    number: 37,
    group: F2lGroup.bothInSlot,
    corner: F2lCornerSlot.fr,
    whiteFace: 'R',
    edge: F2lEdgeSlot.fr,
    greenFace: 'F',
    algorithm: "R U' R' U R U2 R' U R U' R'",
  ),
  _f2l(
    number: 38,
    group: F2lGroup.bothInSlot,
    corner: F2lCornerSlot.fr,
    whiteFace: 'F',
    edge: F2lEdgeSlot.fr,
    greenFace: 'F',
    algorithm: "R U' R' U' R U R' U2 R U' R'",
  ),
  _f2l(
    number: 39,
    group: F2lGroup.bothInSlot,
    corner: F2lCornerSlot.fr,
    whiteFace: 'D',
    edge: F2lEdgeSlot.fr,
    greenFace: 'R',
    algorithm: "R U' R' U F' U2 F U2 F' U F",
  ),
  _f2l(
    number: 40,
    group: F2lGroup.bothInSlot,
    corner: F2lCornerSlot.fr,
    whiteFace: 'R',
    edge: F2lEdgeSlot.fr,
    greenFace: 'R',
    algorithm: "R U R' U' R U' R' U2 F' U' F",
  ),
  _f2l(
    number: 41,
    group: F2lGroup.bothInSlot,
    corner: F2lCornerSlot.fr,
    whiteFace: 'F',
    edge: F2lEdgeSlot.fr,
    greenFace: 'R',
    algorithm: "R U' R' U' R U' R' U F' U' F",
  ),
];

F2lCase f2lCaseById(String id) {
  return f2lCases.firstWhere((f2lCase) => f2lCase.id == id);
}

List<F2lCase> f2lCasesByGroup(F2lGroup group) {
  return f2lCases.where((f2lCase) => f2lCase.group == group).toList();
}
