import 'package:cornercut/features/timer/domain/cube_net_state.dart';

/// A parsed move in a 3x3 algorithm.
class AlgMove {
  final String base;
  final int turns;

  const AlgMove(this.base, this.turns);

  String get notation {
    return switch (turns) {
      1 => base,
      2 => '${base}2',
      3 => "$base'",
      _ => throw ArgumentError.value(turns, 'turns'),
    };
  }
}

/// Result of parsing user-entered algorithm notation.
class AlgParseResult {
  final List<AlgMove>? moves;
  final String? normalized;
  final String? error;

  const AlgParseResult._({this.moves, this.normalized, this.error});

  factory AlgParseResult.valid(List<AlgMove> moves, String normalized) {
    return AlgParseResult._(moves: moves, normalized: normalized);
  }

  factory AlgParseResult.invalid(String error) {
    return AlgParseResult._(error: error);
  }

  bool get isValid => error == null;
}

/// Result of validating an algorithm against an expected case state.
class AlgValidation {
  final bool isValidSyntax;
  final bool solvesCase;
  final String? normalized;
  final String? error;
  final String? warning;

  const AlgValidation({
    required this.isValidSyntax,
    required this.solvesCase,
    this.normalized,
    this.error,
    this.warning,
  });
}

final RegExp _movePattern = RegExp(r"^([URFDLB]w?|[urfdlb]|[MES]|[xyz])(2|')?$");

/// Immutable 54-sticker cube state and move simulator for Learn algorithms.
///
/// Starts from the CFOP orientation (`U = yellow`, `F = green`) and supports
/// face turns, wide turns, M/E/S slice turns and x/y/z cube rotations.
class AlgCubeState {
  final List<CubeColor> _stickers;

  AlgCubeState._(List<CubeColor> stickers)
    : _stickers = List<CubeColor>.unmodifiable(stickers);

  /// Solved cube in the Learn orientation.
  factory AlgCubeState.solved() {
    return AlgCubeState._(CubeNetState.cfopSolved().stickers);
  }

  factory AlgCubeState.fromStickers(List<CubeColor> stickers) {
    if (stickers.length != 54) {
      throw ArgumentError.value(
        stickers.length,
        'stickers',
        'A 3x3 cube state must contain exactly 54 stickers.',
      );
    }
    return AlgCubeState._(List<CubeColor>.from(stickers));
  }

  List<CubeColor> get stickers => _stickers;

  CubeNetState toNetState() => CubeNetState.fromStickers(_stickers);

  /// Parses algorithm notation with optional parentheses and arbitrary
  /// whitespace. Stored/normalized tokens use single spaces.
  static AlgParseResult parseAlgorithm(String raw) {
    final cleaned = raw.replaceAll('(', ' ').replaceAll(')', ' ');
    final tokens = cleaned
        .split(RegExp(r'\s+'))
        .where((token) => token.isNotEmpty)
        .toList();
    if (tokens.isEmpty) {
      return AlgParseResult.invalid('Enter an algorithm.');
    }

    final moves = <AlgMove>[];
    final pieces = <String>[];
    for (final token in tokens) {
      final match = _movePattern.firstMatch(token);
      if (match == null) {
        return AlgParseResult.invalid(
          'Invalid move "$token". Use U, D, L, R, F, B, wide moves '
          '(r or Rw), slices (M, E, S) or rotations (x, y, z) with an '
          "optional ' or 2.",
        );
      }
      final base = match.group(1)!;
      final suffix = match.group(2);
      final turns = switch (suffix) {
        null => 1,
        '2' => 2,
        _ => 3,
      };
      final move = AlgMove(base, turns);
      moves.add(move);
      pieces.add(move.notation);
    }

    return AlgParseResult.valid(moves, pieces.join(' '));
  }

  /// Applies [algorithm] to this state, returning a new state.
  ///
  /// Throws [FormatException] when the notation is invalid.
  AlgCubeState applyAlgorithm(String algorithm) {
    final parsed = parseAlgorithm(algorithm);
    final error = parsed.error;
    if (error != null) {
      throw FormatException(error);
    }
    final result = List<CubeColor>.from(_stickers);
    _applyMoves(result, parsed.moves!);
    return AlgCubeState._(result);
  }

  /// Inverts a valid algorithm by reversing its moves and inverting each turn.
  ///
  /// Throws [FormatException] when the notation is invalid.
  static String invertAlgorithm(String algorithm) {
    final parsed = parseAlgorithm(algorithm);
    final error = parsed.error;
    if (error != null) {
      throw FormatException(error);
    }
    final inverted = parsed.moves!.reversed.map((move) {
      final inverseTurns = move.turns == 2 ? 2 : 4 - move.turns;
      return AlgMove(move.base, inverseTurns).notation;
    });
    return inverted.join(' ');
  }

  /// True when every face is a single solid color and all six colors appear.
  /// Rotation-invariant: any cube orientation counts as solved.
  bool isSolvedUpToRotation() {
    final colors = <CubeColor>{};
    for (int face = 0; face < 6; face++) {
      final first = _stickers[face * 9];
      for (int i = 1; i < 9; i++) {
        if (_stickers[face * 9 + i] != first) {
          return false;
        }
      }
      colors.add(first);
    }
    return colors.length == 6;
  }

  /// True when the yellow top face is solid and the bottom two layers (white
  /// cross + all 4 F2L slots) are completely solved, ignoring U-layer
  /// permutation and whole-cube orientation.
  bool isOllSolved() {
    final s = List<CubeColor>.from(_stickers);
    if (s[4] == CubeColor.yellow) {
      // Already yellow-up.
    } else if (s[31] == CubeColor.yellow) {
      _applyRotationTurns(s, 'x', 2);
    } else if (s[22] == CubeColor.yellow) {
      _applyRotationTurns(s, 'x', 1);
    } else if (s[49] == CubeColor.yellow) {
      _applyRotationTurns(s, 'x', 3);
    } else if (s[40] == CubeColor.yellow) {
      _applyRotationTurns(s, 'z', 1);
    } else if (s[13] == CubeColor.yellow) {
      _applyRotationTurns(s, 'z', 3);
    } else {
      return false;
    }

    if (s[31] != CubeColor.white) {
      return false;
    }
    for (int i = 0; i < 9; i++) {
      if (s[i] != CubeColor.yellow) {
        return false;
      }
      if (s[27 + i] != CubeColor.white) {
        return false;
      }
    }
    for (final offset in const [9, 18, 36, 45]) {
      final center = s[offset + 4];
      for (int i = 3; i < 9; i++) {
        if (s[offset + i] != center) {
          return false;
        }
      }
    }
    return true;
  }

  /// Validates syntax and whether [algorithm] orients the last layer while
  /// preserving F2L from [expectedState].
  static AlgValidation validateOllAlgorithm({
    required String algorithm,
    required CubeNetState expectedState,
  }) {
    final parsed = parseAlgorithm(algorithm);
    if (!parsed.isValid) {
      return AlgValidation(
        isValidSyntax: false,
        solvesCase: false,
        error: parsed.error,
      );
    }

    final stickers = List<CubeColor>.from(expectedState.stickers);
    _applyMoves(stickers, parsed.moves!);
    final result = AlgCubeState._(stickers);

    if (result.isOllSolved()) {
      return AlgValidation(
        isValidSyntax: true,
        solvesCase: true,
        normalized: parsed.normalized,
      );
    }

    return AlgValidation(
      isValidSyntax: true,
      solvesCase: false,
      normalized: parsed.normalized,
      warning:
          'Not oriented: this algorithm does not orient the yellow layer while '
          'keeping F2L intact.',
    );
  }

  /// True when the white cross and all 4 F2L slots (FL, FR, BL, BR) are solved,
  /// ignoring the entire yellow top layer and whole-cube orientation.
  bool isF2lSolved() {
    final s = List<CubeColor>.from(_stickers);
    if (s[4] == CubeColor.yellow) {
      // Already yellow-up.
    } else if (s[31] == CubeColor.yellow) {
      _applyRotationTurns(s, 'x', 2);
    } else if (s[22] == CubeColor.yellow) {
      _applyRotationTurns(s, 'x', 1);
    } else if (s[49] == CubeColor.yellow) {
      _applyRotationTurns(s, 'x', 3);
    } else if (s[40] == CubeColor.yellow) {
      _applyRotationTurns(s, 'z', 1);
    } else if (s[13] == CubeColor.yellow) {
      _applyRotationTurns(s, 'z', 3);
    } else {
      return false;
    }

    if (s[31] != CubeColor.white) {
      return false;
    }
    for (int i = 0; i < 9; i++) {
      if (s[27 + i] != CubeColor.white) {
        return false;
      }
    }
    for (final offset in const [9, 18, 36, 45]) {
      final center = s[offset + 4];
      for (int i = 3; i < 9; i++) {
        if (s[offset + i] != center) {
          return false;
        }
      }
    }
    return true;
  }

  /// Validates syntax and whether [algorithm] solves the target F2L pair
  /// while keeping the white cross and all other F2L slots intact.
  static AlgValidation validateF2lAlgorithm({
    required String algorithm,
    required CubeNetState expectedState,
  }) {
    final parsed = parseAlgorithm(algorithm);
    if (!parsed.isValid) {
      return AlgValidation(
        isValidSyntax: false,
        solvesCase: false,
        error: parsed.error,
      );
    }

    final stickers = List<CubeColor>.from(expectedState.stickers);
    _applyMoves(stickers, parsed.moves!);
    final result = AlgCubeState._(stickers);

    if (result.isF2lSolved()) {
      return AlgValidation(
        isValidSyntax: true,
        solvesCase: true,
        normalized: parsed.normalized,
      );
    }

    return AlgValidation(
      isValidSyntax: true,
      solvesCase: false,
      normalized: parsed.normalized,
      warning:
          'Not solved: this algorithm does not solve the FR pair while keeping '
          'the cross and other F2L slots intact.',
    );
  }

  /// Validates syntax and whether [algorithm] solves [expectedState].
  ///
  /// When [allowPostAuf] is true, a trailing U-layer adjustment (any U turn)
  /// after the algorithm is accepted as a solved case.
  static AlgValidation validateAlgorithm({
    required String algorithm,
    required CubeNetState expectedState,
    bool allowPostAuf = true,
  }) {
    final parsed = parseAlgorithm(algorithm);
    if (!parsed.isValid) {
      return AlgValidation(
        isValidSyntax: false,
        solvesCase: false,
        error: parsed.error,
      );
    }

    final stickers = List<CubeColor>.from(expectedState.stickers);
    _applyMoves(stickers, parsed.moves!);
    final result = AlgCubeState._(stickers);

    if (_isSolvedWithAuf(result, allowPostAuf: allowPostAuf)) {
      return AlgValidation(
        isValidSyntax: true,
        solvesCase: true,
        normalized: parsed.normalized,
      );
    }

    return AlgValidation(
      isValidSyntax: true,
      solvesCase: false,
      normalized: parsed.normalized,
      warning: allowPostAuf
          ? 'Not solved: this algorithm does not solve this case (even with a '
                'final U turn).'
          : 'Not solved: this algorithm does not solve this case directly.',
    );
  }

  static bool _isSolvedWithAuf(
    AlgCubeState state, {
    required bool allowPostAuf,
  }) {
    if (state.isSolvedUpToRotation()) {
      return true;
    }
    if (!allowPostAuf) {
      return false;
    }
    final stickers = List<CubeColor>.from(state._stickers);
    for (int turn = 0; turn < 3; turn++) {
      CubeNetState.applyFaceQuarterTurn(stickers, 'U');
      if (AlgCubeState._(stickers).isSolvedUpToRotation()) {
        return true;
      }
    }
    return false;
  }

  static void _applyMoves(List<CubeColor> stickers, List<AlgMove> moves) {
    for (final move in moves) {
      final base = move.base;
      if (base.length == 1 && 'URFDLB'.contains(base)) {
        _applyFaceTurns(stickers, base, move.turns);
      } else if (base.length == 1 && 'MES'.contains(base)) {
        _applySliceTurns(stickers, base, move.turns);
      } else if (base.length == 1 && 'xyz'.contains(base)) {
        _applyRotationTurns(stickers, base, move.turns);
      } else {
        final wide = base.length == 2 ? base[0].toLowerCase() : base;
        final face = wide.toUpperCase();
        _applyFaceTurns(stickers, face, move.turns);
        final sliceTurns = switch (wide) {
          'r' => 3,
          'l' => 1,
          'u' => 3,
          'd' => 1,
          'f' => 1,
          'b' => 3,
          _ => throw FormatException('Invalid wide move "$base".'),
        };
        final slice = switch (wide) {
          'r' || 'l' => 'M',
          'u' || 'd' => 'E',
          _ => 'S',
        };
        _applySliceTurns(stickers, slice, (move.turns * sliceTurns) % 4);
      }
    }
  }

  static void _applyFaceTurns(
    List<CubeColor> stickers,
    String face,
    int turns,
  ) {
    for (int t = 0; t < turns; t++) {
      CubeNetState.applyFaceQuarterTurn(stickers, face);
    }
  }

  static const Map<String, List<List<int>>> _sliceCycles = {
    'M': [
      [1, 19, 28, 52],
      [7, 25, 34, 46],
    ],
    'E': [
      [12, 48, 39, 21],
      [14, 50, 41, 23],
    ],
    'S': [
      [3, 10, 32, 43],
      [5, 16, 30, 37],
    ],
  };

  static void _applySliceTurns(
    List<CubeColor> stickers,
    String slice,
    int turns,
  ) {
    final cycles = _sliceCycles[slice];
    if (cycles == null) {
      throw FormatException('Invalid slice move "$slice".');
    }
    for (int t = 0; t < turns; t++) {
      for (final cycle in cycles) {
        final saved = [for (final index in cycle) stickers[index]];
        for (int k = 0; k < cycle.length; k++) {
          stickers[cycle[(k + 1) % cycle.length]] = saved[k];
        }
      }
    }
  }

  static const Map<String, List<int>> _rotationPullMaps = {
    'x': [
      18, 19, 20, 21, 22, 23, 24, 25, 26,
      15, 12, 9, 16, 13, 10, 17, 14, 11,
      27, 28, 29, 30, 31, 32, 33, 34, 35,
      53, 52, 51, 50, 49, 48, 47, 46, 45,
      38, 41, 44, 37, 40, 43, 36, 39, 42,
      8, 7, 6, 5, 4, 3, 2, 1, 0,
    ],
    'y': [
      6, 3, 0, 7, 4, 1, 8, 5, 2,
      45, 46, 47, 48, 49, 50, 51, 52, 53,
      9, 10, 11, 12, 13, 14, 15, 16, 17,
      29, 32, 35, 28, 31, 34, 27, 30, 33,
      18, 19, 20, 21, 22, 23, 24, 25, 26,
      36, 37, 38, 39, 40, 41, 42, 43, 44,
    ],
    'z': [
      42, 39, 36, 43, 40, 37, 44, 41, 38,
      6, 3, 0, 7, 4, 1, 8, 5, 2,
      24, 21, 18, 25, 22, 19, 26, 23, 20,
      15, 12, 9, 16, 13, 10, 17, 14, 11,
      33, 30, 27, 34, 31, 28, 35, 32, 29,
      47, 50, 53, 46, 49, 52, 45, 48, 51,
    ],
  };

  static void _applyRotationTurns(
    List<CubeColor> stickers,
    String rotation,
    int turns,
  ) {
    final pull = _rotationPullMaps[rotation];
    if (pull == null) {
      throw FormatException('Invalid rotation "$rotation".');
    }
    for (int t = 0; t < turns; t++) {
      final before = List<CubeColor>.from(stickers);
      for (int i = 0; i < 54; i++) {
        stickers[i] = before[pull[i]];
      }
    }
  }
}
