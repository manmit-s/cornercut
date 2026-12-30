import 'package:cornercut/features/timer/domain/cube_net_state.dart';

/// PLL case families used for the Learn filter chips.
enum PllGroup { edges, corners, adjacent, diagonal, gPerms }

/// One of the 21 PLL cases with independent expected state and algorithm.
class PllCase {
  final String id;
  final String label;
  final PllGroup group;
  final String standardAlgorithm;
  final CubeNetState expectedState;
  final List<List<String>> cornerCycles;
  final List<List<String>> edgeCycles;

  const PllCase({
    required this.id,
    required this.label,
    required this.group,
    required this.standardAlgorithm,
    required this.expectedState,
    required this.cornerCycles,
    required this.edgeCycles,
  });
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
  required List<List<String>> cornerCycles,
  required List<List<String>> edgeCycles,
}) {
  return PllCase(
    id: id,
    label: id,
    group: group,
    standardAlgorithm: algorithm,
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
    cornerCycles: [
      ['UFR', 'UBR', 'UBL'],
    ],
    edgeCycles: const [],
  ),
  _pll(
    id: 'Ab',
    group: PllGroup.corners,
    algorithm: "R2 B2 R F R' B2 R F' R",
    cornerCycles: [
      ['UFR', 'UBL', 'UBR'],
    ],
    edgeCycles: const [],
  ),
  _pll(
    id: 'E',
    group: PllGroup.corners,
    algorithm:
        "x' R U' R' D R U R' D' R U R' D R U' R' D' x",
    cornerCycles: [
      ['UFR', 'UBR'],
      ['UFL', 'UBL'],
    ],
    edgeCycles: const [],
  ),
  _pll(
    id: 'F',
    group: PllGroup.adjacent,
    algorithm:
        "R' U' F' R U R' U' R' F R2 U' R' U' R U R' U R",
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
    algorithm:
        "R U R' U R U R' F' R U R' U' R' F R2 U' R' U2 R U' R'",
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
    algorithm:
        "R' U R U' R' F' U' F R U R' F R' F' R U' R",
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
    cornerCycles: const [],
    edgeCycles: [
      ['UF', 'UL', 'UR'],
    ],
  ),
  _pll(
    id: 'Ub',
    group: PllGroup.edges,
    algorithm: "M2 U' M U2 M' U' M2",
    cornerCycles: const [],
    edgeCycles: [
      ['UF', 'UR', 'UL'],
    ],
  ),
  _pll(
    id: 'V',
    group: PllGroup.diagonal,
    algorithm: "R' U R' U' R D' R' D R' U D' R2 U' R2 D R2",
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
