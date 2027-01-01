import 'package:cornercut/features/learn/domain/built_in_alg.dart';
import 'package:cornercut/features/timer/domain/cube_net_state.dart';

/// OLL case families used for the Learn filter chips.
enum OllGroup {
  cross,
  dot,
  line,
  cornersOriented,
  square,
  tShape,
  cShape,
  wShape,
  pShape,
  fish,
  knight,
  lShape,
  lightning,
  awkward,
}

/// One of the 57 OLL cases with an independent 21-sticker yellow orientation
/// mask and standard speedcubing algorithm.
class OllCase {
  final String id;
  final int number;
  final String label;
  final OllGroup group;
  final String standardAlgorithm;
  final String standardTag;
  final List<BuiltInAlg> alternativeAlgorithms;
  final CubeNetState expectedState;

  const OllCase({
    required this.id,
    required this.number,
    required this.label,
    required this.group,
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

/// Builds an OLL [CubeNetState] from an independent top-down yellow mask.
///
/// Mask strings use `'Y'` for yellow and `'.'` for any non-yellow sticker,
/// laid out exactly as viewed in the top-down diagram (`B` top, `F` bottom,
/// `L` left, `R` right):
/// - [u]: 9 chars row-major (`UBL UB UBR`, `UL U UR`, `UFL UF UFR`)
/// - [b]: 3 chars left-to-right (`B[2] B[1] B[0]`)
/// - [f]: 3 chars left-to-right (`F[0] F[1] F[2]`)
/// - [l]: 3 chars top-to-bottom (`L[0] L[1] L[2]`)
/// - [r]: 3 chars top-to-bottom (`R[2] R[1] R[0]`)
CubeNetState _buildOllState({
  required String id,
  required String b,
  required String u,
  required String f,
  required String l,
  required String r,
}) {
  assert(b.length == 3 && f.length == 3 && l.length == 3 && r.length == 3);
  assert(u.length == 9);

  final s = List<CubeColor>.from(CubeNetState.cfopSolved().stickers);

  void placeCorner({
    required String name,
    required List<int> indices,
    required List<bool> isYellow,
    required List<CubeColor> solvedColors,
  }) {
    final yellowPos = <int>[];
    for (int i = 0; i < 3; i++) {
      if (isYellow[i]) yellowPos.add(i);
    }
    if (yellowPos.length != 1) {
      throw ArgumentError('$id corner $name must have exactly 1 yellow sticker.');
    }
    // Twist solvedColors CW in-place so yellow lands at yellowPos.single.
    final shift = yellowPos.single;
    for (int i = 0; i < 3; i++) {
      s[indices[(i + shift) % 3]] = solvedColors[i];
    }
  }

  void placeEdge({
    required String name,
    required List<int> indices,
    required List<bool> isYellow,
    required List<CubeColor> solvedColors,
  }) {
    final yellowPos = <int>[];
    for (int i = 0; i < 2; i++) {
      if (isYellow[i]) yellowPos.add(i);
    }
    if (yellowPos.length != 1) {
      throw ArgumentError('$id edge $name must have exactly 1 yellow sticker.');
    }
    final flip = yellowPos.single;
    s[indices[0]] = solvedColors[flip];
    s[indices[1]] = solvedColors[1 - flip];
  }

  if (u[4] != 'Y') {
    throw ArgumentError('$id center U[4] must be yellow.');
  }

  // Face offsets in CubeNetState: U=0, R=9, F=18, D=27, L=36, B=45.
  // Corner cycles are ordered clockwise as viewed from outside the corner:
  // UBL: (U:0, L:0, B:2), UBR: (U:2, B:0, R:2),
  // UFR: (U:8, R:0, F:2), UFL: (U:6, F:0, L:2).
  placeCorner(
    name: 'UBL',
    indices: const [0, 36, 47],
    isYellow: [u[0] == 'Y', l[0] == 'Y', b[0] == 'Y'],
    solvedColors: const [CubeColor.yellow, CubeColor.red, CubeColor.blue],
  );
  placeCorner(
    name: 'UBR',
    indices: const [2, 45, 11],
    isYellow: [u[2] == 'Y', b[2] == 'Y', r[0] == 'Y'],
    solvedColors: const [CubeColor.yellow, CubeColor.blue, CubeColor.orange],
  );
  placeCorner(
    name: 'UFR',
    indices: const [8, 9, 20],
    isYellow: [u[8] == 'Y', r[2] == 'Y', f[2] == 'Y'],
    solvedColors: const [CubeColor.yellow, CubeColor.orange, CubeColor.green],
  );
  placeCorner(
    name: 'UFL',
    indices: const [6, 18, 38],
    isYellow: [u[6] == 'Y', f[0] == 'Y', l[2] == 'Y'],
    solvedColors: const [CubeColor.yellow, CubeColor.green, CubeColor.red],
  );

  // Edges: UB (U:1, B:1), UR (U:5, R:1), UF (U:7, F:1), UL (U:3, L:1).
  placeEdge(
    name: 'UB',
    indices: const [1, 46],
    isYellow: [u[1] == 'Y', b[1] == 'Y'],
    solvedColors: const [CubeColor.yellow, CubeColor.blue],
  );
  placeEdge(
    name: 'UR',
    indices: const [5, 10],
    isYellow: [u[5] == 'Y', r[1] == 'Y'],
    solvedColors: const [CubeColor.yellow, CubeColor.orange],
  );
  placeEdge(
    name: 'UF',
    indices: const [7, 19],
    isYellow: [u[7] == 'Y', f[1] == 'Y'],
    solvedColors: const [CubeColor.yellow, CubeColor.green],
  );
  placeEdge(
    name: 'UL',
    indices: const [3, 37],
    isYellow: [u[3] == 'Y', l[1] == 'Y'],
    solvedColors: const [CubeColor.yellow, CubeColor.red],
  );

  return CubeNetState.fromStickers(s);
}

OllCase _oll({
  required int number,
  required OllGroup group,
  required String algorithm,
  required String b,
  required String u,
  required String f,
  required String l,
  required String r,
}) {
  final id = 'OLL_$number';
  return OllCase(
    id: id,
    number: number,
    label: 'OLL $number',
    group: group,
    standardAlgorithm: algorithm,
    expectedState: _buildOllState(id: id, b: b, u: u, f: f, l: l, r: r),
  );
}

/// All 57 OLL cases numbered 1 through 57.
///
/// Case numbering follows the public Speedsolving Wiki OLL index.
/// Standard move sequences are cross-referenced from public community
/// standards (Speedsolving Wiki / SpeedCubeDB / J Perm) and mathematically
/// verified by `test/features/learn/domain/oll_cases_test.dart`.
/// Diagrams are generated procedurally from `expectedState` (no copied art).
final List<OllCase> ollCases = [
  // ── Dot (8: OLL 1, 2, 3, 4, 17, 18, 19, 20) ─────────────────────────────
  _oll(
    number: 1,
    group: OllGroup.dot,
    algorithm: "R U2 R2 F R F' U2 R' F R F'",
    b: '.Y.',
    u: '....Y....',
    f: '.Y.',
    l: 'YYY',
    r: 'YYY',
  ),
  _oll(
    number: 2,
    group: OllGroup.dot,
    algorithm: "r U r' U2 r U2 R' U2 R U' r'",
    b: 'YYY',
    u: '....Y....',
    f: '.Y.',
    l: '.YY',
    r: '.YY',
  ),
  _oll(
    number: 3,
    group: OllGroup.dot,
    algorithm: "r' R2 U R' U r U2 r' U M'",
    b: 'YY.',
    u: '....Y.Y..',
    f: '.YY',
    l: '.Y.',
    r: 'YY.',
  ),
  _oll(
    number: 4,
    group: OllGroup.dot,
    algorithm: "M U' r U2 r' U' R U' R' M'",
    b: '.YY',
    u: '....Y...Y',
    f: 'YY.',
    l: 'YY.',
    r: '.Y.',
  ),
  _oll(
    number: 17,
    group: OllGroup.dot,
    algorithm: "F R' F' R2 r' U R U' R' U' M'",
    b: '.Y.',
    u: 'Y...Y...Y',
    f: 'YY.',
    l: '.Y.',
    r: 'YY.',
  ),
  _oll(
    number: 18,
    group: OllGroup.dot,
    algorithm: "r U R' U R U2 r2 U' R U' R' U2 r",
    b: '.Y.',
    u: 'Y.Y.Y....',
    f: 'YYY',
    l: '.Y.',
    r: '.Y.',
  ),
  _oll(
    number: 19,
    group: OllGroup.dot,
    algorithm: "r' R U R U R' U' M' R' F R F'",
    b: '.Y.',
    u: 'Y.Y.Y....',
    f: '.Y.',
    l: '.YY',
    r: '.YY',
  ),
  _oll(
    number: 20,
    group: OllGroup.dot,
    algorithm: "r U R' U' M2 U R U' R' U' M'",
    b: '.Y.',
    u: 'Y.Y.Y.Y.Y',
    f: '.Y.',
    l: '.Y.',
    r: '.Y.',
  ),

  // ── Square (2: OLL 5, 6) ─────────────────────────────────────────────────
  _oll(
    number: 5,
    group: OllGroup.square,
    algorithm: "r' U2 R U R' U r",
    b: 'YY.',
    u: '....YY.YY',
    f: '...',
    l: '.YY',
    r: 'Y..',
  ),
  _oll(
    number: 6,
    group: OllGroup.square,
    algorithm: "r U2 R' U' R U' r'",
    b: '...',
    u: '.YY.YY...',
    f: 'YY.',
    l: 'YY.',
    r: '..Y',
  ),

  // ── Lightning (6: OLL 7, 8, 11, 12, 39, 40) ─────────────────────────────
  _oll(
    number: 7,
    group: OllGroup.lightning,
    algorithm: "r U R' U R U2 r'",
    b: 'Y..',
    u: '.Y.YY.Y..',
    f: '.YY',
    l: '...',
    r: 'YY.',
  ),
  _oll(
    number: 8,
    group: OllGroup.lightning,
    algorithm: "r' U' R U' R' U2 r",
    b: '.YY',
    u: 'Y..YY..Y.',
    f: 'Y..',
    l: '...',
    r: '.YY',
  ),
  _oll(
    number: 11,
    group: OllGroup.lightning,
    algorithm: "r U R' U R' F R F' R U2 r'",
    b: 'Y..',
    u: '.YYYY....',
    f: '.YY',
    l: '..Y',
    r: '.Y.',
  ),
  _oll(
    number: 12,
    group: OllGroup.lightning,
    algorithm: "M' R' U' R U' R' U2 R U' R r'",
    b: '..Y',
    u: 'YY..YY...',
    f: 'YY.',
    l: '.Y.',
    r: '..Y',
  ),
  _oll(
    number: 39,
    group: OllGroup.lightning,
    algorithm: "L F' L' U' L U F U' L'",
    b: 'YY.',
    u: '..YYYYY..',
    f: '.Y.',
    l: '...',
    r: '..Y',
  ),
  _oll(
    number: 40,
    group: OllGroup.lightning,
    algorithm: "R' F R U R' U' F' U R",
    b: '.YY',
    u: 'Y..YYY..Y',
    f: '.Y.',
    l: '..Y',
    r: '...',
  ),

  // ── Fish (4: OLL 9, 10, 35, 37) ─────────────────────────────────────────
  _oll(
    number: 9,
    group: OllGroup.fish,
    algorithm: "R U R' U' R' F R2 U R' U' F'",
    b: '..Y',
    u: '.Y.YY...Y',
    f: 'YY.',
    l: 'Y..',
    r: '.Y.',
  ),
  _oll(
    number: 10,
    group: OllGroup.fish,
    algorithm: "R U R' U R' F R F' R U2 R'",
    b: 'YY.',
    u: '..YYY..Y.',
    f: '..Y',
    l: '..Y',
    r: '.Y.',
  ),
  _oll(
    number: 35,
    group: OllGroup.fish,
    algorithm: "R U2 R2 F R F' R U2 R'",
    b: '.Y.',
    u: 'Y...YY.YY',
    f: 'Y..',
    l: '.Y.',
    r: 'Y..',
  ),
  _oll(
    number: 37,
    group: OllGroup.fish,
    algorithm: "F R' F' R U R U' R'",
    b: '...',
    u: 'YY.YY...Y',
    f: 'YY.',
    l: '...',
    r: 'YY.',
  ),

  // ── Knight Move (4: OLL 13, 14, 15, 16) ──────────────────────────────────
  _oll(
    number: 13,
    group: OllGroup.knight,
    algorithm: "F U R U' R2 F' R U R U' R'",
    b: 'YY.',
    u: '...YYYY..',
    f: '.YY',
    l: '...',
    r: 'Y..',
  ),
  _oll(
    number: 14,
    group: OllGroup.knight,
    algorithm: "R' F R U R' F' R F U' F'",
    b: '.YY',
    u: '...YYY..Y',
    f: 'YY.',
    l: 'Y..',
    r: '...',
  ),
  _oll(
    number: 15,
    group: OllGroup.knight,
    algorithm: "l' U' l L' U' L U l' U l",
    b: '.Y.',
    u: 'Y..YYY...',
    f: '.YY',
    l: '..Y',
    r: 'Y..',
  ),
  _oll(
    number: 16,
    group: OllGroup.knight,
    algorithm: "r U r' R U R' U' r U' r'",
    b: '.Y.',
    u: '..YYYY...',
    f: 'YY.',
    l: 'Y..',
    r: '..Y',
  ),

  // ── Cross (7: OLL 21–27) ─────────────────────────────────────────────────
  _oll(
    number: 21,
    group: OllGroup.cross,
    algorithm: "R U2 R' U' R U R' U' R U' R'",
    b: 'Y.Y',
    u: '.Y.YYY.Y.',
    f: 'Y.Y',
    l: '...',
    r: '...',
  ),
  _oll(
    number: 22,
    group: OllGroup.cross,
    algorithm: "R U2 R2 U' R2 U' R2 U2 R",
    b: '..Y',
    u: '.Y.YYY.Y.',
    f: '..Y',
    l: 'Y.Y',
    r: '...',
  ),
  _oll(
    number: 23,
    group: OllGroup.cross,
    algorithm: "R2 D' R U2 R' D R U2 R",
    b: 'Y.Y',
    u: '.Y.YYYYYY',
    f: '...',
    l: '...',
    r: '...',
  ),
  _oll(
    number: 24,
    group: OllGroup.cross,
    algorithm: "r U R' U' r' F R F'",
    b: 'Y..',
    u: '.YYYYY.YY',
    f: 'Y..',
    l: '...',
    r: '...',
  ),
  _oll(
    number: 25,
    group: OllGroup.cross,
    algorithm: "F' r U R' U' r' F R",
    b: '...',
    u: '.YYYYYYY.',
    f: '..Y',
    l: 'Y..',
    r: '...',
  ),
  _oll(
    number: 26,
    group: OllGroup.cross,
    algorithm: "R U2 R' U' R U' R'",
    b: '...',
    u: '.YYYYY.Y.',
    f: 'Y..',
    l: 'Y..',
    r: '..Y',
  ),
  _oll(
    number: 27,
    group: OllGroup.cross,
    algorithm: "R U R' U R U2 R'",
    b: 'Y..',
    u: '.Y.YYYYY.',
    f: '..Y',
    l: '...',
    r: 'Y..',
  ),

  // ── Corners Oriented (2: OLL 28, 57) ─────────────────────────────────────
  _oll(
    number: 28,
    group: OllGroup.cornersOriented,
    algorithm: "r U R' U' r' R U R U' R'",
    b: '...',
    u: 'YYYYY.Y.Y',
    f: '.Y.',
    l: '...',
    r: '.Y.',
  ),
  _oll(
    number: 57,
    group: OllGroup.cornersOriented,
    algorithm: "R U R' U' M' U R U' r'",
    b: '.Y.',
    u: 'Y.YYYYY.Y',
    f: '.Y.',
    l: '...',
    r: '...',
  ),

  // ── Awkward (4: OLL 29, 30, 41, 42) ──────────────────────────────────────
  _oll(
    number: 29,
    group: OllGroup.awkward,
    algorithm: "R U R' U' R U' R' F' U' F R U R'",
    b: 'Y..',
    u: '.YYYY...Y',
    f: 'YY.',
    l: '...',
    r: '.Y.',
  ),
  _oll(
    number: 30,
    group: OllGroup.awkward,
    algorithm: "F R' F R2 U' R' U' R U R' F2",
    b: '...',
    u: '.Y.YY.Y.Y',
    f: '.Y.',
    l: 'Y..',
    r: 'YY.',
  ),
  _oll(
    number: 41,
    group: OllGroup.awkward,
    algorithm: "R U R' U R U2 R' F R U R' U' F'",
    b: 'Y.Y',
    u: '.Y.YY.Y.Y',
    f: '.Y.',
    l: '...',
    r: '.Y.',
  ),
  _oll(
    number: 42,
    group: OllGroup.awkward,
    algorithm: "R' U' R U' R' U2 R F R U R' U' F'",
    b: '.Y.',
    u: 'Y.YYY..Y.',
    f: 'Y.Y',
    l: '...',
    r: '.Y.',
  ),

  // ── P-Shape (4: OLL 31, 32, 43, 44) ──────────────────────────────────────
  _oll(
    number: 31,
    group: OllGroup.pShape,
    algorithm: "R' U' F U R U' R' F' R",
    b: 'Y..',
    u: '.YY.YY..Y',
    f: 'YY.',
    l: '.Y.',
    r: '...',
  ),
  _oll(
    number: 32,
    group: OllGroup.pShape,
    algorithm: "L U F' U' L' U L F L'",
    b: '..Y',
    u: 'YY.YY.Y..',
    f: '.YY',
    l: '...',
    r: '.Y.',
  ),
  _oll(
    number: 43,
    group: OllGroup.pShape,
    algorithm: "F' U' L' U L F",
    b: '...',
    u: '.YY.YY..Y',
    f: '.Y.',
    l: 'YYY',
    r: '...',
  ),
  _oll(
    number: 44,
    group: OllGroup.pShape,
    algorithm: "F U R U' R' F'",
    b: '...',
    u: 'YY.YY.Y..',
    f: '.Y.',
    l: '...',
    r: 'YYY',
  ),

  // ── T-Shape (2: OLL 33, 45) ──────────────────────────────────────────────
  _oll(
    number: 33,
    group: OllGroup.tShape,
    algorithm: "R U R' U' R' F R F'",
    b: 'YY.',
    u: '..YYYY..Y',
    f: 'YY.',
    l: '...',
    r: '...',
  ),
  _oll(
    number: 45,
    group: OllGroup.tShape,
    algorithm: "F R U R' U' F'",
    b: '.Y.',
    u: '..YYYY..Y',
    f: '.Y.',
    l: 'Y.Y',
    r: '...',
  ),

  // ── C-Shape (2: OLL 34, 46) ──────────────────────────────────────────────
  _oll(
    number: 34,
    group: OllGroup.cShape,
    algorithm: "R U R2 U' R' F R U R U' F'",
    b: '.Y.',
    u: '...YYYY.Y',
    f: '.Y.',
    l: 'Y..',
    r: 'Y..',
  ),
  _oll(
    number: 46,
    group: OllGroup.cShape,
    algorithm: "R' U' R' F R F' U R",
    b: '...',
    u: 'YY..Y.YY.',
    f: '...',
    l: '.Y.',
    r: 'YYY',
  ),

  // ── W-Shape (2: OLL 36, 38) ──────────────────────────────────────────────
  _oll(
    number: 36,
    group: OllGroup.wShape,
    algorithm: "L' U' L U' L' U L U L F' L' F",
    b: '..Y',
    u: 'YY..YY..Y',
    f: '.Y.',
    l: '.YY',
    r: '...',
  ),
  _oll(
    number: 38,
    group: OllGroup.wShape,
    algorithm: "R U R' U R U' R' U' R' F R F'",
    b: 'Y..',
    u: '.YYYY.Y..',
    f: '.Y.',
    l: '...',
    r: '.YY',
  ),

  // ── L-Shape (6: OLL 47, 48, 49, 50, 53, 54) ──────────────────────────────
  _oll(
    number: 47,
    group: OllGroup.lShape,
    algorithm: "F' L' U' L U L' U' L U F",
    b: 'Y..',
    u: '.Y..YY...',
    f: 'YY.',
    l: '.Y.',
    r: 'Y.Y',
  ),
  _oll(
    number: 48,
    group: OllGroup.lShape,
    algorithm: "F R U R' U' R U R' U' F'",
    b: '..Y',
    u: '.Y.YY....',
    f: '.YY',
    l: 'Y.Y',
    r: '.Y.',
  ),
  _oll(
    number: 49,
    group: OllGroup.lShape,
    algorithm: "r U' r2 U r2 U r2 U' r",
    b: '..Y',
    u: '.Y..YY...',
    f: '.YY',
    l: 'YYY',
    r: '...',
  ),
  _oll(
    number: 50,
    group: OllGroup.lShape,
    algorithm: "r' U r2 U' r2 U' r2 U r'",
    b: '.YY',
    u: '....YY.Y.',
    f: '..Y',
    l: 'YYY',
    r: '...',
  ),
  _oll(
    number: 53,
    group: OllGroup.lShape,
    algorithm: "r' U2 R U R' U' R U R' U r",
    b: 'YYY',
    u: '...YY..Y.',
    f: 'Y.Y',
    l: '...',
    r: '.Y.',
  ),
  _oll(
    number: 54,
    group: OllGroup.lShape,
    algorithm: "r U2 R' U' R U R' U' R U' r'",
    b: 'Y.Y',
    u: '.Y.YY....',
    f: 'YYY',
    l: '...',
    r: '.Y.',
  ),

  // ── Line / I-Shape (4: OLL 51, 52, 55, 56) ───────────────────────────────
  _oll(
    number: 51,
    group: OllGroup.line,
    algorithm: "F U R U' R' U R U' R' F'",
    b: 'YY.',
    u: '...YYY...',
    f: 'YY.',
    l: '...',
    r: 'Y.Y',
  ),
  _oll(
    number: 52,
    group: OllGroup.line,
    algorithm: "R U R' U R U' B U' B' R'",
    b: 'Y..',
    u: '.Y..Y..Y.',
    f: 'Y..',
    l: '.Y.',
    r: 'YYY',
  ),
  _oll(
    number: 55,
    group: OllGroup.line,
    algorithm: "R' F R U R U' R2 F' R2 U' R' U R U R'",
    b: 'YYY',
    u: '...YYY...',
    f: 'YYY',
    l: '...',
    r: '...',
  ),
  _oll(
    number: 56,
    group: OllGroup.line,
    algorithm: "r' U' r U' R' U R U' R' U R r' U r",
    b: '.Y.',
    u: '...YYY...',
    f: '.Y.',
    l: 'Y.Y',
    r: 'Y.Y',
  ),
];

OllCase ollCaseById(String id) {
  return ollCases.firstWhere((ollCase) => ollCase.id == id);
}

List<OllCase> ollCasesByGroup(OllGroup group) {
  return ollCases.where((ollCase) => ollCase.group == group).toList();
}
