/// Result of validating a user-entered 3×3 scramble string.
class ScrambleValidationResult {
  final String? normalized;
  final String? error;

  const ScrambleValidationResult.valid(String this.normalized) : error = null;
  const ScrambleValidationResult.invalid(String this.error) : normalized = null;

  bool get isValid => normalized != null;
}

final RegExp _validMovePattern = RegExp(r"^[UDLRFB](['2])?$");

/// Validates and normalizes a user-input 3×3 scramble (`U/D/L/R/F/B` with optional `'` or `2`).
ScrambleValidationResult validateAndNormalizeScramble(String raw) {
  final tokens = raw
      .trim()
      .split(RegExp(r'\s+'))
      .where((t) => t.isNotEmpty)
      .toList();
  if (tokens.isEmpty) {
    return const ScrambleValidationResult.invalid(
      "Enter at least one move (e.g. R U R' U').",
    );
  }

  final normalized = <String>[];
  for (final token in tokens) {
    final upper = token[0].toUpperCase() + token.substring(1);
    if (!_validMovePattern.hasMatch(upper)) {
      return ScrambleValidationResult.invalid(
        'Invalid move "$token". Use U, D, L, R, F, B with \' or 2.',
      );
    }
    normalized.add(upper);
  }

  return ScrambleValidationResult.valid(normalized.join(' '));
}

/// Pure-Dart 3×3 Rubik's cube sticker state simulator for 2D scramble nets.
///
/// Orientation follows standard WCA scrambling: White (`U`) on top, Green (`F`) in front.
enum CubeFace { u, r, f, d, l, b }

enum CubeColor { white, red, green, yellow, orange, blue }

/// Immutable 54-sticker cube state laid out as 6 faces × 9 row-major stickers.
class CubeNetState {
  final List<CubeColor> _stickers;

  const CubeNetState._(this._stickers);

  factory CubeNetState.solved() {
    return CubeNetState._(
      List<CubeColor>.unmodifiable([
        for (int i = 0; i < 9; i++) CubeColor.white, // U
        for (int i = 0; i < 9; i++) CubeColor.red, // R
        for (int i = 0; i < 9; i++) CubeColor.green, // F
        for (int i = 0; i < 9; i++) CubeColor.yellow, // D
        for (int i = 0; i < 9; i++) CubeColor.orange, // L
        for (int i = 0; i < 9; i++) CubeColor.blue, // B
      ]),
    );
  }

  /// Solved state in CFOP / Learn orientation: yellow top, white bottom,
  /// green front, orange right, red left, blue back.
  factory CubeNetState.cfopSolved() {
    return CubeNetState._(
      List<CubeColor>.unmodifiable([
        for (int i = 0; i < 9; i++) CubeColor.yellow, // U
        for (int i = 0; i < 9; i++) CubeColor.orange, // R
        for (int i = 0; i < 9; i++) CubeColor.green, // F
        for (int i = 0; i < 9; i++) CubeColor.white, // D
        for (int i = 0; i < 9; i++) CubeColor.red, // L
        for (int i = 0; i < 9; i++) CubeColor.blue, // B
      ]),
    );
  }

  /// Creates an immutable state from a flat 54-sticker list.
  factory CubeNetState.fromStickers(List<CubeColor> stickers) {
    if (stickers.length != 54) {
      throw ArgumentError.value(
        stickers.length,
        'stickers',
        'A 3x3 cube state must contain exactly 54 stickers.',
      );
    }
    return CubeNetState._(List<CubeColor>.unmodifiable(stickers));
  }

  /// Applies a whitespace-separated WCA 3×3 scramble string to a solved cube.
  factory CubeNetState.fromScramble(String scramble) {
    final s = List<CubeColor>.from(CubeNetState.solved()._stickers);
    final tokens = scramble.trim().split(RegExp(r'\s+'));
    for (final raw in tokens) {
      if (raw.isEmpty) {
        continue;
      }
      final faceChar = raw[0].toUpperCase();
      final modifier = raw.length > 1 ? raw.substring(1) : '';
      final turns = switch (modifier) {
        '' => 1,
        '2' => 2,
        "'" => 3,
        _ => 0,
      };
      if (turns == 0) {
        continue;
      }
      for (int t = 0; t < turns; t++) {
        _applyQuarterTurn(s, faceChar);
      }
    }
    return CubeNetState._(List<CubeColor>.unmodifiable(s));
  }

  CubeColor sticker(CubeFace face, int index) {
    return _stickers[face.index * 9 + index];
  }

  List<CubeColor> face(CubeFace face) {
    final start = face.index * 9;
    return _stickers.sublist(start, start + 9);
  }

  /// All 54 stickers in face order `U, R, F, D, L, B`, row-major.
  List<CubeColor> get stickers => _stickers;

  /// Applies one clockwise quarter turn of an outer face (`U/R/F/D/L/B`)
  /// directly to [stickers]. Reused by algorithm simulation so the tested
  /// scramble-net face indices stay the single source of truth.
  static void applyFaceQuarterTurn(List<CubeColor> stickers, String faceChar) {
    if (stickers.length != 54) {
      throw ArgumentError.value(
        stickers.length,
        'stickers',
        'A 3x3 cube state must contain exactly 54 stickers.',
      );
    }
    const faces = 'URFDLB';
    if (faceChar.length != 1 || !faces.contains(faceChar)) {
      throw ArgumentError.value(faceChar, 'faceChar', 'Expected U, R, F, D, L or B.');
    }
    _applyQuarterTurn(stickers, faceChar);
  }

  static void _applyQuarterTurn(List<CubeColor> s, String faceChar) {
    switch (faceChar) {
      case 'U':
        _rotateFaceCw(s, CubeFace.u);
        _cycle(
          s,
          const [CubeFace.f, CubeFace.l, CubeFace.b, CubeFace.r],
          const [
            [0, 1, 2],
            [0, 1, 2],
            [0, 1, 2],
            [0, 1, 2],
          ],
        );
      case 'D':
        _rotateFaceCw(s, CubeFace.d);
        _cycle(
          s,
          const [CubeFace.f, CubeFace.r, CubeFace.b, CubeFace.l],
          const [
            [6, 7, 8],
            [6, 7, 8],
            [6, 7, 8],
            [6, 7, 8],
          ],
        );
      case 'R':
        _rotateFaceCw(s, CubeFace.r);
        _cycle(
          s,
          const [CubeFace.f, CubeFace.u, CubeFace.b, CubeFace.d],
          const [
            [2, 5, 8],
            [2, 5, 8],
            [6, 3, 0],
            [2, 5, 8],
          ],
        );
      case 'L':
        _rotateFaceCw(s, CubeFace.l);
        _cycle(
          s,
          const [CubeFace.f, CubeFace.d, CubeFace.b, CubeFace.u],
          const [
            [0, 3, 6],
            [0, 3, 6],
            [8, 5, 2],
            [0, 3, 6],
          ],
        );
      case 'F':
        _rotateFaceCw(s, CubeFace.f);
        _cycle(
          s,
          const [CubeFace.u, CubeFace.r, CubeFace.d, CubeFace.l],
          const [
            [6, 7, 8],
            [0, 3, 6],
            [2, 1, 0],
            [8, 5, 2],
          ],
        );
      case 'B':
        _rotateFaceCw(s, CubeFace.b);
        _cycle(
          s,
          const [CubeFace.u, CubeFace.l, CubeFace.d, CubeFace.r],
          const [
            [2, 1, 0],
            [0, 3, 6],
            [6, 7, 8],
            [8, 5, 2],
          ],
        );
    }
  }

  static void _rotateFaceCw(List<CubeColor> s, CubeFace face) {
    final o = face.index * 9;
    final c0 = s[o + 0];
    final c1 = s[o + 1];
    final c2 = s[o + 2];
    final c3 = s[o + 3];
    final c5 = s[o + 5];
    final c6 = s[o + 6];
    final c7 = s[o + 7];
    final c8 = s[o + 8];

    s[o + 0] = c6;
    s[o + 1] = c3;
    s[o + 2] = c0;
    s[o + 3] = c7;
    s[o + 5] = c1;
    s[o + 6] = c8;
    s[o + 7] = c5;
    s[o + 8] = c2;
  }

  static void _cycle(
    List<CubeColor> s,
    List<CubeFace> faces,
    List<List<int>> indices,
  ) {
    final saved = [
      for (int k = 0; k < 3; k++) s[faces[3].index * 9 + indices[3][k]],
    ];
    for (int f = 3; f > 0; f--) {
      for (int k = 0; k < 3; k++) {
        s[faces[f].index * 9 + indices[f][k]] =
            s[faces[f - 1].index * 9 + indices[f - 1][k]];
      }
    }
    for (int k = 0; k < 3; k++) {
      s[faces[0].index * 9 + indices[0][k]] = saved[k];
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! CubeNetState || other._stickers.length != _stickers.length) {
      return false;
    }
    for (int i = 0; i < _stickers.length; i++) {
      if (_stickers[i] != other._stickers[i]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(_stickers);
}
