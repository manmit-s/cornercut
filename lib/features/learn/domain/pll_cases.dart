import 'package:cornercut/features/learn/domain/built_in_alg.dart';
import 'package:cornercut/features/timer/domain/cube_net_state.dart';

/// PLL case families used for the Learn filter chips.
enum PllGroup { edges, corners, adjacent, diagonal, gPerms }

/// One of the 21 PLL cases with independent expected state and algorithm.
class PllCase {
  final String id;
  final String label;
  final PllGroup group;
  final String standardAlgorithm;
  final String standardTag;
  final List<BuiltInAlg> alternativeAlgorithms;
  final CubeNetState expectedState;
  final List<List<String>> cornerCycles;
  final List<List<String>> edgeCycles;

  const PllCase({
    required this.id,
    required this.label,
    required this.group,
    required this.standardAlgorithm,
    this.standardTag = 'Standard',
    this.alternativeAlgorithms = const [],
    required this.expectedState,
    required this.cornerCycles,
    required this.edgeCycles,
  });

  /// Primary standard algorithm followed by all curated built-in alternatives.
  List<BuiltInAlg> get allBuiltInAlgorithms => [
        BuiltInAlg(id: null, algorithm: standardAlgorithm, tag: standardTag),
        ...alternativeAlgorithms,
      ];
}

const _faces = ['U', 'R', 'F', 'D', 'L', 'B'];
const _cornerOrder = ['UFR', 'UFL', 'UBL', 'UBR'];
const _edgeOrder = ['UF', 'UL', 'UB', 'UR'];
const _sideOrder = ['R', 'F', 'L', 'B'];

const Map<String, Map<String, int>> _cornerPositions = {
  'UFR': {'U': 8, 'F': 2, 'R': 0},
  'UFL': {'U': 6, 'F': 0, 'L': 2},
  'UBL': {'U': 0, 'L': 0, 'B': 2},
  'UBR': {'U': 2, 'B': 0, 'R': 2},
};

const Map<String, Map<String, int>> _edgePositions = {
  'UF': {'U': 7, 'F': 1},
  'UR': {'U': 5, 'R': 1},
  'UB': {'U': 1, 'B': 1},
  'UL': {'U': 3, 'L': 1},
};

const Map<String, CubeColor> _faceColor = {
  'U': CubeColor.yellow,
  'R': CubeColor.orange,
  'F': CubeColor.green,
  'D': CubeColor.white,
  'L': CubeColor.red,
  'B': CubeColor.blue,
};

int _flatIndex(String face, int index) {
  return _faces.indexOf(face) * 9 + index;
}

CubeNetState _buildPllState({
  required List<List<String>> cornerCycles,
  required List<List<String>> edgeCycles,
}) {
  final stickers = List<CubeColor>.from(CubeNetState.cfopSolved().stickers);

  final cornerDestinations = {
    for (final position in _cornerOrder) position: position,
  };
  for (final cycle in cornerCycles) {
    for (int i = 0; i < cycle.length; i++) {
      cornerDestinations[cycle[i]] = cycle[(i + 1) % cycle.length];
    }
  }
  for (final entry in cornerDestinations.entries) {
    final home = entry.key;
    final destination = entry.value;
    final shift =
        (_cornerOrder.indexOf(destination) - _cornerOrder.indexOf(home) + 4) %
        4;
    for (final face in _cornerPositions[home]!.keys) {
      final destinationFace = face == 'U'
          ? 'U'
          : _sideOrder[(_sideOrder.indexOf(face) + shift) % 4];
      final index = _flatIndex(
        destinationFace,
        _cornerPositions[destination]![destinationFace]!,
      );
      stickers[index] = _faceColor[face]!;
    }
  }

  final edgeDestinations = {
    for (final position in _edgeOrder) position: position,
  };
  for (final cycle in edgeCycles) {
    for (int i = 0; i < cycle.length; i++) {
      edgeDestinations[cycle[i]] = cycle[(i + 1) % cycle.length];
    }
  }
  for (final entry in edgeDestinations.entries) {
    final home = entry.key;
    final destination = entry.value;
    final shift =
        (_edgeOrder.indexOf(destination) - _edgeOrder.indexOf(home) + 4) % 4;
    for (final face in _edgePositions[home]!.keys) {
      final destinationFace = face == 'U'
          ? 'U'
          : _sideOrder[(_sideOrder.indexOf(face) + shift) % 4];
      final index = _flatIndex(
        destinationFace,
        _edgePositions[destination]![destinationFace]!,
      );
      stickers[index] = _faceColor[face]!;
    }
  }

  return CubeNetState.fromStickers(stickers);
}

PllCase _pll({
  required String id,
  required PllGroup group,
  required String algorithm,
  String standardTag = 'Standard',
  List<(String alg, String tag)> alts = const [],
  required List<List<String>> cornerCycles,
  required List<List<String>> edgeCycles,
}) {
  return PllCase(
    id: id,
    label: id,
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
    expectedState: _buildPllState(
      cornerCycles: cornerCycles,
      edgeCycles: edgeCycles,
    ),
    cornerCycles: cornerCycles,
    edgeCycles: edgeCycles,
  );
}

/// All 21 PLL cases (excluding the solved state), ordered by letter name.
///
/// Case names/numbering follow the public Speedsolving Wiki PLL index.
/// Standard move sequences are cross-referenced from public community
/// standards (Speedsolving Wiki / SpeedCubeDB / J Perm) and mathematically
/// verified by `test/features/learn/domain/pll_cases_test.dart`.
/// Diagrams are generated procedurally from `expectedState` (no copied art).
final List<PllCase> pllCases = [
  _pll(
    id: 'Aa',
    group: PllGroup.corners,
    algorithm: "R' F R' B2 R F' R' B2 R2",
    alts: [
      ("x R' U R' D2 R U' R' D2 R2 x'", 'D2'),
      ("R' D' R U2 R' D R U' R' D' R U' R' D R", 'No rot'),
      ("y2 L' B L' F2 L B' L' F2 L2 y2", 'Lefty'),
    ],
    cornerCycles: [
      ['UFR', 'UBR', 'UBL'],
    ],
    edgeCycles: const [],
  ),
  _pll(
    id: 'Ab',
    group: PllGroup.corners,
    algorithm: "R2 B2 R F R' B2 R F' R",
    alts: [
      ("x R2 D2 R U R' D2 R U' R x'", 'D2'),
      ("R' D' R U R' D R U R' D' R U2 R' D R", 'No rot'),
    ],
    cornerCycles: [
      ['UFR', 'UBL', 'UBR'],
    ],
    edgeCycles: const [],
  ),
  _pll(
    id: 'E',
    group: PllGroup.corners,
    algorithm: "x' R U' R' D R U R' D' R U R' D R U' R' D' x",
    standardTag: 'Standard',
    alts: [
      ("x' L' U L D' L' U' L D L' U' L D' L' U L D x", 'Lefty'),
      ("R' U' R' D' R U' R' D R U R' D' R U R' D R2", 'No rot'),
      ("y' R2 U R' U' y R U R' U' R U R' U' R U R' y' R U' R2 y", 'Sexy'),
    ],
    cornerCycles: [
      ['UFR', 'UBR'],
      ['UFL', 'UBL'],
    ],
    edgeCycles: const [],
  ),
  _pll(
    id: 'F',
    group: PllGroup.adjacent,
    algorithm: "R' U' F' R U R' U' R' F R2 U' R' U' R U R' U R",
    alts: [
      ("R' F R f' R' F R2 U R' U' R' F' R2 U R' S", 'S-slice'),
      ("y' R' U R U' R2 F' U' F U R F R' F' R2 y", 'Short'),
      ("y2 L U F L' U' L U L F' L2 U L U L' U' L U' L' y2", 'Lefty'),
    ],
    cornerCycles: [
      ['UFR', 'UBR'],
    ],
    edgeCycles: [
      ['UF', 'UB'],
    ],
  ),
  _pll(
    id: 'Ga',
    group: PllGroup.gPerms,
    algorithm: "R2 U R' U R' U' R U' R2 D U' R' U R D'",
    standardTag: 'RUD',
    alts: [
      ("R2 u R' U R' U' R u' R2 y' R' U R y", 'Wide u'),
      ("R2 U R' U R' U' R U' R2 U' D R' U R D'", 'D-push'),
      ("R2 u R' U R' U' R u' R2 F' U F", 'FUF'),
    ],
    cornerCycles: [
      ['UFR', 'UBR'],
    ],
    edgeCycles: [
      ['UF', 'UB', 'UL', 'UR'],
    ],
  ),
  _pll(
    id: 'Gb',
    group: PllGroup.gPerms,
    algorithm: "R' U' R U D' R2 U R' U R U' R U' R2 D",
    standardTag: 'RUD',
    alts: [
      ("R' U' R y R2 u R' U R U' R u' R2 y'", 'Wide u'),
      ("D R' U' R U D' R2 U R' U R U' R U' R2", 'D-first'),
    ],
    cornerCycles: [
      ['UFR', 'UBR'],
    ],
    edgeCycles: [
      ['UF', 'UR', 'UL', 'UB'],
    ],
  ),
  _pll(
    id: 'Gc',
    group: PllGroup.gPerms,
    algorithm: "R2 U' R U' R U R' U R2 D' U R U' R' D",
    standardTag: 'RUD',
    alts: [
      ("R2 u' R U' R U R' u R2 y R U' R' y'", 'Wide u'),
      ("R2 U' R U' R U R' U R2 U D' R U' R' D", 'D-push'),
      ("R2 u' R U' R U R' u R2 f R' f'", 'fRf'),
    ],
    cornerCycles: [
      ['UFR', 'UBR'],
    ],
    edgeCycles: [
      ['UF', 'UL', 'UR', 'UB'],
    ],
  ),
  _pll(
    id: 'Gd',
    group: PllGroup.gPerms,
    algorithm: "R U R' U' D R2 U' R U' R' U R' U R2 D'",
    standardTag: 'RUD',
    alts: [
      ("R U R' y' R2 u' R U' R' U R' u R2 y", 'Wide u'),
      ("D' R U R' U' D R2 U' R U' R' U R' U R2", 'D-first'),
    ],
    cornerCycles: [
      ['UFR', 'UBR'],
    ],
    edgeCycles: [
      ['UF', 'UB', 'UR', 'UL'],
    ],
  ),
  _pll(
    id: 'H',
    group: PllGroup.edges,
    algorithm: 'M2 U M2 U2 M2 U M2',
    standardTag: 'MU',
    alts: [
      ("M2 U' M2 U2 M2 U' M2", "MU'"),
      ("R2 U2 R U2 R2 U2 R2 U2 R U2 R2", 'RU'),
      ("L2 U2 L U2 L2 U2 L2 U2 L U2 L2", 'LU'),
    ],
    cornerCycles: const [],
    edgeCycles: [
      ['UF', 'UB'],
      ['UR', 'UL'],
    ],
  ),
  _pll(
    id: 'Ja',
    group: PllGroup.adjacent,
    algorithm: "R' U L' U2 R U' R' U2 R L",
    alts: [
      ("y' L' U' L F L' U' L U L F' L2 U L y", 'Left Jb'),
      ("y x R2 F R F' R U2 r' U r U2 x' y'", 'Wide'),
      ("y R' U2 R U R' U2 L U' R U L' y'", 'Classic'),
    ],
    cornerCycles: [
      ['UFR', 'UBL', 'UFL'],
    ],
    edgeCycles: [
      ['UF', 'UR', 'UL'],
    ],
  ),
  _pll(
    id: 'Jb',
    group: PllGroup.adjacent,
    algorithm: "R U R' F' R U R' U' R' F R2 U' R' U'",
    standardTag: 'RUF',
    alts: [
      ("R U2 R' U' R U2 L' U R' U' L", 'Classic'),
      ("r' F R F' r U2 R' U R U2 R'", 'Wide'),
      ("y2 L U2 L' U' L U2 R' U L' U' R y2", 'Lefty'),
    ],
    cornerCycles: [
      ['UFR', 'UBR'],
    ],
    edgeCycles: [
      ['UF', 'UR'],
    ],
  ),
  _pll(
    id: 'Na',
    group: PllGroup.diagonal,
    algorithm: "R U R' U R U R' F' R U R' U' R' F R2 U' R' U2 R U' R'",
    standardTag: 'RUF',
    alts: [
      ("L U' R U2 L' U R' L U' R U2 L' U R'", 'RLU'),
      ("z U R' D R2 U' R D' U R' D R2 U' R D' z'", 'z-RUD'),
      ("F' R U R' U' R' F R2 F U' R' U' R U F' R'", 'F-start'),
    ],
    cornerCycles: [
      ['UFL', 'UBR'],
    ],
    edgeCycles: [
      ['UR', 'UL'],
    ],
  ),
  _pll(
    id: 'Nb',
    group: PllGroup.diagonal,
    algorithm: "R' U R U' R' F' U' F R U R' F R' F' R U' R",
    standardTag: 'RUF',
    alts: [
      ("R' U L' U2 R U' L R' U L' U2 R U' L", 'RLU'),
      ("r' D' F r U' r' F' D r2 U r' U' r' F r F'", 'Wide'),
      ("L' U' L U' L' U' L F L' U' L U L F' L2 U L U2 L' U L", 'Left Na'),
    ],
    cornerCycles: [
      ['UFR', 'UBL'],
    ],
    edgeCycles: [
      ['UR', 'UL'],
    ],
  ),
  _pll(
    id: 'Ra',
    group: PllGroup.adjacent,
    algorithm: "R U' R' U' R U R D R' U' R D' R' U2 R'",
    standardTag: 'RUD',
    alts: [
      ("R U R' F' R U2 R' U2 R' F R U R U2 R'", 'RUF'),
      ("y' L U2 L' U2 L F' L' U' L U L F L2 y", 'Lefty'),
    ],
    cornerCycles: [
      ['UFL', 'UBR', 'UBL'],
    ],
    edgeCycles: [
      ['UF', 'UR', 'UL'],
    ],
  ),
  _pll(
    id: 'Rb',
    group: PllGroup.adjacent,
    algorithm: "R' U2 R U2 R' F R U R' U' R' F' R2",
    standardTag: 'RUF',
    alts: [
      ("R' U2 R' D' R U' R' D R U R U' R' U' R", 'RUD'),
      ("y R2 F R U R U' R' F' R U2 R' U2 R y'", 'R2F'),
      ("y' L' U' L F L' U2 L U2 L F' L' U' L' U2 L y", 'Lefty'),
    ],
    cornerCycles: [
      ['UFR', 'UBL', 'UFL'],
    ],
    edgeCycles: [
      ['UR', 'UB', 'UL'],
    ],
  ),
  _pll(
    id: 'T',
    group: PllGroup.adjacent,
    algorithm: "R U R' U' R' F R2 U' R' U' R U R' F'",
    standardTag: 'RUF',
    alts: [
      ("R2 U R2 U' R2 U' D R2 U' R2 U R2 D'", 'RUD'),
      ("F R U' R' U R U R2 F' R U R U' R'", 'OH'),
      ("y2 L' U' L U L F' L2 U L U L' U' L F y2", 'Lefty'),
    ],
    cornerCycles: [
      ['UFR', 'UBR'],
    ],
    edgeCycles: [
      ['UR', 'UL'],
    ],
  ),
  _pll(
    id: 'Ua',
    group: PllGroup.edges,
    algorithm: "M2 U M U2 M' U M2",
    standardTag: 'MU',
    alts: [
      ("R U' R U R U R U' R' U' R2", 'RU'),
      ("y2 R2 U' R' U' R U R U R U' R y2", 'Alt RU'),
      ("F2 U' L R' F2 L' R U' F2", 'Slices'),
    ],
    cornerCycles: const [],
    edgeCycles: [
      ['UF', 'UL', 'UR'],
    ],
  ),
  _pll(
    id: 'Ub',
    group: PllGroup.edges,
    algorithm: "M2 U' M U2 M' U' M2",
    standardTag: 'MU',
    alts: [
      ("R2 U R U R' U' R' U' R' U R'", 'RU'),
      ("y2 R' U R' U' R' U' R' U R U R2 y2", 'Alt RU'),
      ("F2 U L R' F2 L' R U F2", 'Slices'),
    ],
    cornerCycles: const [],
    edgeCycles: [
      ['UF', 'UR', 'UL'],
    ],
  ),
  _pll(
    id: 'V',
    group: PllGroup.diagonal,
    algorithm: "R' U R' U' R D' R' D R' U D' R2 U' R2 D R2",
    standardTag: 'RUD',
    alts: [
      ("R' U R' U' y R' F' R2 U' R' U R' F R F y'", 'Classic'),
      ("R' U R U' R' f' U' R U2 R' U' R U' R' f R", 'f-slice'),
      ("R' U2 R U2 L U' R' U L' U L U' R U L'", 'RLU'),
    ],
    cornerCycles: [
      ['UFR', 'UBL'],
    ],
    edgeCycles: [
      ['UR', 'UB'],
    ],
  ),
  _pll(
    id: 'Y',
    group: PllGroup.diagonal,
    algorithm: "F R U' R' U' R U R' F' R U R' U' R' F R F'",
    standardTag: 'RUF',
    alts: [
      ("F R' F R2 U' R' U' R U R' F' R U R' U' F'", 'OH'),
      ("R2 U' R2 U' R2 U y' R U R' B2 R U' R' y", 'RU'),
      ("F2 D R2 U R2 D' R' U' R F2 R' U R", 'RUD'),
    ],
    cornerCycles: [
      ['UFR', 'UBL'],
    ],
    edgeCycles: [
      ['UB', 'UL'],
    ],
  ),
  _pll(
    id: 'Z',
    group: PllGroup.edges,
    algorithm: "M2 U M2 U M' U2 M2 U2 M' U2",
    standardTag: 'MU',
    alts: [
      ("M' U' M2 U' M2 U' M' U2 M2", 'Alt MU'),
      ("R' U' R2 U R U R' U' R U R U' R U' R' U2", 'RU'),
    ],
    cornerCycles: const [],
    edgeCycles: [
      ['UF', 'UR'],
      ['UB', 'UL'],
    ],
  ),
];

PllCase pllCaseById(String id) {
  return pllCases.firstWhere((pllCase) => pllCase.id == id);
}

List<PllCase> pllCasesByGroup(PllGroup group) {
  return pllCases.where((pllCase) => pllCase.group == group).toList();
}
