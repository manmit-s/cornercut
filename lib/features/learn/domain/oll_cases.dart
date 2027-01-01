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
  String standardTag = 'Standard',
  List<(String alg, String tag)> alts = const [],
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
    standardTag: standardTag,
    alternativeAlgorithms: [
      for (int i = 0; i < alts.length; i++)
        BuiltInAlg(
          id: 'builtin:$id:${i + 1}',
          algorithm: alts[i].$1,
          tag: alts[i].$2,
        ),
    ],
    expectedState: _buildOllState(id: id, b: b, u: u, f: f, l: l, r: r),
  );
}

/// All 57 OLL cases numbered 1 through 57.
///
/// Case numbering follows the public Speedsolving Wiki OLL index.
/// Curated built-in move sequences (3–4 per case) are cross-referenced from
/// public community standards (Speedsolving Wiki / SpeedCubeDB / J Perm) and
/// mathematically verified at each case's diagram angle by
/// `test/features/learn/domain/oll_cases_test.dart`.
/// Diagrams are generated procedurally from `expectedState` (no copied art).
final List<OllCase> ollCases = [
  // ── Dot (8: OLL 1, 2, 3, 4, 17, 18, 19, 20) ─────────────────────────────
  _oll(
    number: 1,
    group: OllGroup.dot,
    algorithm: "R U2 R2 F R F' U2 R' F R F'",
    alts: [
      ("y R U' R2 D' r U' r' D R2 U R' y'", 'RUD'),
      ("f R U R' U' R f' U' r' U' R U M'", 'f-slice'),
      ("L' U2 L2 F' L' F U2 L F' L' F", 'Lefty'),
    ],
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
    alts: [
      ("y' F R U R' U' F' f R U R' U' f' y", '2-look'),
      ("y' F R U R' U' S R U R' U' f' y", 'S-slice'),
      ("y2 R U' R2 D' r U r' D R2 U R' y2", 'RUD'),
    ],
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
    alts: [
      ("y' f R U R' U' f' U' F R U R' U' F' y", '2-look'),
      ("r' R U R' F2 R U L' U L M'", 'M-slice'),
      ("y F U R U' R' F' U F R U R' U' F' y'", '2-look F'),
    ],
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
    alts: [
      ("y' f R U R' U' f' U F R U R' U' F' y", '2-look'),
      ("y F U R U' R' F' U' F R U R' U' F' y'", '2-look F'),
      ("R' F R F' U' S R' U' R U R S'", 'S-slice'),
    ],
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
    alts: [
      ("y2 R U R' U R' F R F' U2 R' F R F' y2", 'RUF'),
      ("y2 f R U R' U' f' U' R U R' U' R' F R F' y2", '2-look'),
      ("F R' F' R U S' R U' R' S", 'S-slice'),
    ],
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
    alts: [
      ("y R U2 R2 F R F' U2 M' U R U' r' y'", 'M-slice'),
      ("y2 r' U' R U' R' U2 r2 U R' U R U2 r' y2", 'Back'),
    ],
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
    alts: [
      ("M U R U R' U' M' R' F R F'", 'M-slice'),
      ("r' U2 R U R' U r2 U2 R' U' R U' r'", 'Wide'),
      ("R' U2 F R U R' U' F2 U2 F R", 'RUF'),
    ],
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
    alts: [
      ("M U R U R' U' M2 U R U' r'", 'M-slice'),
      ("r U R' U' M2 U R U' R' U' R' r", 'Wide'),
      ("S' R U R' S U' M' U R U' r'", 'S-slice'),
    ],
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
    alts: [
      ("y2 l' U2 L U L' U l y2", 'Lefty'),
      ("L' B2 R B R' B L", 'LB'),
      ("y2 R' F2 r U r' F R y2", 'Wide'),
    ],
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
    alts: [
      ("y2 l U2 L' U' L U' l' y2", 'Lefty'),
      ("L F2 l' U' l F' L'", 'Wide'),
    ],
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
    alts: [
      ("L' U2 L U2 L F' L' F", 'Lefty'),
      ("y2 l U L' U L U2 l' y2", 'Wide L'),
    ],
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
    alts: [
      ("y2 R U2 R' U2 R' F R F' y2", 'RUF'),
      ("y2 l' U' L U' L' U2 l y2", 'Lefty'),
    ],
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
    alts: [
      ("y2 M R U R' U R U2 R' U M' y2", 'M-slice'),
      ("y2 r' R2 U R' U R U2 R' U M' y2", 'Wide'),
    ],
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
    alts: [
      ("y2 M L' U' L U' L' U2 L U' M' y2", 'Lefty'),
      ("l' U' L U' L F' L' F L' U2 l", 'Wide L'),
      ("y F R U R' U' F' U F R U R' U' F' y'", '2-look'),
    ],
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
    alts: [
      ("y2 R U R' F' U' F U R U2 R' y2", 'RUF'),
      ("y2 R B' R' U' R U B U' R' y2", 'RB'),
      ("F R U R' U' F' R' U' R U' R' U2 R", '2-look'),
    ],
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
    alts: [
      ("y2 L' U' L F U F' U' L' U2 L y2", 'Lefty'),
      ("y2 L' B L U L' U' B' U L y2", 'LB'),
    ],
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
    alts: [
      ("y R' U' R U' R' U R' F R F' U R y'", 'RUF'),
      ("y F' U' F r U' r' U r U r' y'", 'Wide F'),
      ("R' U' R y r U' r' U r U r' y'", 'Wide'),
    ],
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
    alts: [
      ("R U R' y R' F R U' R' F' R y'", 'RF'),
      ("R U R' y' r' U r U' r' U' r y", 'Wide'),
      ("y F U R U' R' F' y' R U R' U R U2 R'", '2-look'),
    ],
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
    alts: [
      ("f R U R' U' f' R U R' U R U2 R'", 'f-slice'),
      ("y' R' U2 R2 B' R' B R' U2 R y", 'RB'),
      ("y L' U2 L2 F' L' F L' U2 L y'", 'Lefty'),
    ],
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
    alts: [
      ("F R U' R' U' R U R' F'", 'RUF'),
      ("R' F R F' U' F' U F", 'Alt'),
      ("y F' L F L' U' L' U L y'", 'Lefty'),
    ],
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
    alts: [
      ("r U' r' U' r U r' F' U F", 'Wide'),
      ("r U' r' U' r U r' y' R' U R y", 'Wide R'),
      ("F U R U2 R' U' R U R' F'", 'RUF'),
    ],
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
    alts: [
      ("l' U l U l' U' l F U' F'", 'Wide'),
      ("F' U' L' U L2 F L' U' L' U L", 'Lefty'),
      ("F' U' L' U2 L U L' U' L F", 'LUF'),
    ],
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
    alts: [
      ("y2 r' U' r R' U' R U r' U r y2", 'Right'),
      ("R' F' R L' U' L U R' F R", 'RFL'),
      ("y2 r' U' M' U' R U r' U r y2", 'M-slice'),
    ],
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
    alts: [
      ("y2 l U l' L U L' U' l U' l' y2", 'Lefty'),
      ("r U M U R' U' r U' r'", 'M-slice'),
    ],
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
    alts: [
      ("y R U R' U R U' R' U R U2 R' y'", '2-sune'),
      ("F R U R' U' R U R' U' R U R' U' F'", '3-sexy'),
      ("L' U2 L U L' U' L U L' U L", 'Lefty'),
    ],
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
    alts: [
      ("R' U2 R2 U R2 U R2 U2 R'", 'Back'),
      ("f R U R' U' f' F R U R' U' F'", 'f-slice'),
    ],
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
    alts: [
      ("y2 R2 D R' U2 R D' R' U2 R' y2", 'Back'),
      ("L2 D L' U2 L D' L' U2 L'", 'Lefty'),
    ],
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
    alts: [
      ("y2 l' U' L U R U' r' F y2", 'Lefty'),
      ("y R U R D R' U' R D' R2 y'", 'RUD'),
      ("L F R' F' L' F R F'", 'LFR'),
    ],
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
    alts: [
      ("y' R' F R B' R' F' R B y", 'RFB'),
      ("y' R U2 R D R' U2 R D' R2 y", 'RUD'),
      ("y' F R' F' r U R U' r' y", 'Wide'),
    ],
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
    alts: [
      ("y' R' U' R U' R' U2 R y", 'Back'),
      ("y L' U' L U' L' U2 L y'", 'Lefty'),
    ],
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
    alts: [
      ("y' R' U2 R U R' U R y", 'Back'),
      ("y2 L U L' U L U2 L' y2", 'Lefty'),
      ("y L' U2 L U L' U L y'", 'L-anti'),
    ],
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
    alts: [
      ("y2 M' U M U2 M' U M y2", 'MU'),
      ("y' M' U' M U2 M' U' M y", "MU'"),
      ("M U M' U2 M U M'", 'M-slice'),
    ],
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
    alts: [
      ("M' U M' U M' U2 M U M U M", 'MU'),
      ("M' U' M' U' M' U2 M U' M U' M", "MU'"),
      ("L' U' L U M' U' L' U l", 'Lefty'),
    ],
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
    alts: [
      ("y' r2 D' r U r' D r2 U' r' U' r y", 'RUD'),
      ("y' M U R U R' U' R' F R F' M' y", 'M-slice'),
    ],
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
    alts: [
      ("F U R U2 R' U' R U2 R' U' F'", 'RUF'),
      ("y r' D' r U' r' D r2 U' r' U r U r' y'", 'RUD'),
      ("y2 f R U R2 U' R' U R2 U' R' f' y2", 'f-slice'),
    ],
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
    alts: [
      ("y2 R U' R' U2 R U y R U' R' U' F' y", 'RUF'),
      ("y2 f R U R' U' f' U' R U R' U R U2 R' y2", '2-look'),
    ],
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
    alts: [
      ("y F R' F' R U2 R' U' R2 U' R2 U2 R y'", 'RUF'),
      ("y F S' R U R' U' F' U S y'", 'S-slice'),
    ],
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
    alts: [
      ("y2 S' L' U' L U L F' L' f y2", 'S-slice'),
      ("y2 L' U' B U L U' L' B' L y2", 'LUB'),
    ],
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
    alts: [
      ("y2 S R U R' U' R' F R f' y2", 'S-slice'),
      ("y2 R U B' U' R' U R B R' y2", 'RB'),
      ("y2 R d L' d' R' U l U l' y2", 'd-move'),
    ],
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
    alts: [
      ("y2 f' L' U' L U f y2", 'f-slice'),
      ("y' R' U' F' U F R y", 'RUF'),
      ("y r' F' U' F U r y'", 'Wide'),
    ],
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
    alts: [
      ("y2 f R U R' U' f' y2", 'f-slice'),
      ("y L U F U' F' L' y'", 'LUF'),
      ("y2 B U L U' L' B' y2", 'LUB'),
    ],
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
    alts: [
      ("y2 L' U' L U L F' L' F y2", 'Lefty'),
      ("R U R' F' U' F R U' R'", 'RUF'),
      ("R' U' R U R B' R' B", 'Back'),
    ],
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
    alts: [
      ("y2 F' L' U' L U F y2", 'Lefty'),
      ("B' R' U' R U B", 'Back'),
      ("y2 B L U L' U' B' y2", 'LB'),
    ],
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
    alts: [
      ("y' f R f' U' r' U' R U M' y", 'f-slice'),
      ("R U R' U' B' R' F R F' B", 'RB'),
      ("L' U' L2 U L F' L' U' L' U F", 'Lefty'),
    ],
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
    alts: [
      ("y2 L U L F' L' F U' L' y2", 'Lefty'),
      ("R U R B' R' B U' R'", 'Back'),
      ("y2 L' U' L' B L B' U L y2", 'LB'),
    ],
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
    alts: [
      ("R U R' F' R U R' U' R' F R U' R' F R F'", 'RUF'),
      ("y2 R' U' R U' R' U R U R B' R' B y2", 'Back'),
    ],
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
    alts: [
      ("y2 L U L' U L U' L' U' L' B L B' y2", 'Lefty'),
      ("r U R' U R U' R' U' r' F R F'", 'Wide'),
    ],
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
    alts: [
      ("R' U' R' F R F' R' F R F' U R", 'RUF'),
      ("y2 B' R' U' R U R' U' R U B y2", 'Back'),
    ],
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
    alts: [
      ("y2 B L U L' U' L U L' U' B' y2", 'Back'),
      ("R U2 R' U' R U R' U2 R' F R F'", 'RUF'),
    ],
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
    alts: [
      ("y2 R B' R2 F R2 B R2 F' R y2", 'RFB'),
      ("y2 l U' l2 U l2 U l2 U' l y2", 'Lefty'),
      ("R' F R' F' R2 U2 B' R B R'", 'Back'),
    ],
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
    alts: [
      ("y2 l' U l2 U' l2 U' l2 U l' y2", 'Lefty'),
      ("y2 R' F R2 B' R2 F' R2 B R' y2", 'RFB'),
      ("R B' R B R2 U2 F R' F' R", 'Back'),
    ],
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
    alts: [
      ("y2 l' U2 L U L' U' L U L' U l y2", 'Lefty'),
      ("y l' U' L U' L' U L U' L' U2 l y'", 'Alt L'),
      ("y' r' U' R U' R' U R U' R' U2 r y", 'Alt R'),
    ],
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
    alts: [
      ("y2 l U2 L' U' L U L' U' L U' l' y2", 'Lefty'),
      ("y r U R' U R U' R' U R U2 r' y'", 'Alt R'),
      ("y' l U L' U L U' L' U L U2 l' y", 'Alt L'),
    ],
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
    alts: [
      ("y2 f R U R' U' R U R' U' f' y2", 'f-slice'),
      ("f' L' U' L U L' U' L U f", 'f-left'),
      ("y R' U' R' F R F' R U' R' U2 R y'", 'RUF'),
    ],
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
    alts: [
      ("R' U' R U' R' U y' R' U R B y", 'RB'),
      ("y2 R' F' U' F U' R U R' U R y2", 'RUF'),
    ],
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
    alts: [
      ("y2 F U' R2 D R' U2 R D' R2 U F' y2", 'RUD'),
      ("y2 R' F U R U' R2 F' R2 U R' U' R y2", 'RUF'),
      ("r U2 R' U' R2 r' U R' U' r U' r'", 'Wide'),
    ],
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
    alts: [
      ("r U r' U R U' R' U R U' R' r U' r'", 'Mirror'),
      ("F R U R' U' R F' r U R' U' r'", 'Wide'),
      ("L' B' L U' R' U R U' R' U R L' B L", 'LB'),
    ],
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
