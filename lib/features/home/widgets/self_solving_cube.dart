import 'dart:math' as math;

import 'package:cornercut/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Principal rotation axis for the 3D isometric hero Rubik's cube.
enum CubeAxis { x, y, z }

/// Immutable integer 3D vector for exact cubelet coordinates and face normals.
class IntVec3 {
  final int x;
  final int y;
  final int z;

  const IntVec3(this.x, this.y, this.z);

  int component(CubeAxis axis) => switch (axis) {
        CubeAxis.x => x,
        CubeAxis.y => y,
        CubeAxis.z => z,
      };

  @override
  bool operator ==(Object other) =>
      other is IntVec3 && other.x == x && other.y == y && other.z == z;

  @override
  int get hashCode => Object.hash(x, y, z);
}

/// One discrete quarter-turn slice move on the 3×3 hero cube.
class CubeMove {
  final CubeAxis axis;
  final int layer; // -1, 0, or +1
  final int direction; // +1 (+90°) or -1 (-90°)

  const CubeMove({
    required this.axis,
    required this.layer,
    required this.direction,
  });

  CubeMove get inverse => CubeMove(
        axis: axis,
        layer: layer,
        direction: -direction,
      );
}

/// One outer sticker on a surface cubelet in solved/scrambled 3D space.
class CubeSticker3D {
  final IntVec3 pos;
  final IntVec3 normal;
  final Color color;

  const CubeSticker3D({
    required this.pos,
    required this.normal,
    required this.color,
  });
}

/// Signature 8-move visible solve sequence executed when CornerCut opens.
/// Alternates axes on every move for rich 3D parallax and zero cancellations.
const List<CubeMove> kHeroCubeSolveMoves = [
  CubeMove(axis: CubeAxis.x, layer: 1, direction: 1),
  CubeMove(axis: CubeAxis.y, layer: 1, direction: 1),
  CubeMove(axis: CubeAxis.z, layer: 1, direction: -1),
  CubeMove(axis: CubeAxis.y, layer: 0, direction: -1),
  CubeMove(axis: CubeAxis.x, layer: 1, direction: -1),
  CubeMove(axis: CubeAxis.z, layer: 1, direction: 1),
  CubeMove(axis: CubeAxis.y, layer: 1, direction: -1),
  CubeMove(axis: CubeAxis.x, layer: 0, direction: 1),
];

/// The iconic 4-move cubing trigger: `R U R' U'` ("Sexy Move").
///
/// Right-handed coordinates (`+Y` up, `+X` right, `+Z` front):
/// - `R` (`+X`, `-90°`): lifts front edge up to top
/// - `U` (`+Y`, `-90°`): sweeps top front edge to the left
/// - `R'` (`+X`, `+90°`): returns right layer downward
/// - `U'` (`+Y`, `+90°`): returns top layer rightward
const List<CubeMove> kSexyMoves = [
  CubeMove(axis: CubeAxis.x, layer: 1, direction: -1),
  CubeMove(axis: CubeAxis.y, layer: 1, direction: -1),
  CubeMove(axis: CubeAxis.x, layer: 1, direction: 1),
  CubeMove(axis: CubeAxis.y, layer: 1, direction: 1),
];

/// Speedcube magnetic quarter-turn curve:
/// - `0.00..0.10`: subtle `-4°` anticipation dip loading finger tension
/// - `0.10..0.60`: fast cubic-out snap overshooting past `90°` to `~99°`
/// - `0.60..1.00`: damped cosine settle locking cleanly onto exact `90°`
double magneticQuarterTurnCurve(double t) {
  final x = t.clamp(0.0, 1.0);
  if (x < 0.10) {
    final u = x / 0.10;
    return -0.045 * math.sin(u * math.pi * 0.5);
  }
  if (x < 0.60) {
    final u = (x - 0.10) / 0.50;
    final eased = 1.0 - math.pow(1.0 - u, 3).toDouble();
    return -0.045 + (1.10 + 0.045) * eased;
  }
  final u = (x - 0.60) / 0.40;
  return 1.0 + 0.10 * math.cos(u * math.pi * 1.5) * (1.0 - u) * (1.0 - u);
}

/// Returns the reverse sequence of inverse moves that restores the original state.
List<CubeMove> invertMoves(List<CubeMove> moves) {
  return moves.reversed.map((m) => m.inverse).toList(growable: false);
}

IntVec3 _rotateIntVecQuarterTurn(IntVec3 v, CubeAxis axis, int dir) {
  // Exact right-handed 90° rotation matching continuous _rotateFloatVec.
  return switch (axis) {
    CubeAxis.x => IntVec3(v.x, -dir * v.z, dir * v.y),
    CubeAxis.y => IntVec3(dir * v.z, v.y, -dir * v.x),
    CubeAxis.z => IntVec3(-dir * v.y, dir * v.x, v.z),
  };
}

/// Applies one exact quarter turn to [sticker] regardless of its layer.
CubeSticker3D rotateStickerQuarterTurn(
  CubeSticker3D sticker,
  CubeAxis axis,
  int direction,
) {
  return CubeSticker3D(
    pos: _rotateIntVecQuarterTurn(sticker.pos, axis, direction),
    normal: _rotateIntVecQuarterTurn(sticker.normal, axis, direction),
    color: sticker.color,
  );
}

/// Applies a sequence of discrete [moves] to [stickers].
List<CubeSticker3D> applyMoves(
  List<CubeSticker3D> stickers,
  List<CubeMove> moves,
) {
  var current = stickers;
  for (final move in moves) {
    current = current
        .map(
          (s) => s.pos.component(move.axis) == move.layer
              ? rotateStickerQuarterTurn(s, move.axis, move.direction)
              : s,
        )
        .toList(growable: false);
  }
  return current;
}

/// Builds the 54 outer stickers of the CornerCut hero Rubik's cube in its
/// exact solved resting orientation (`+Y` up, `+X` down-right, `+Z` down-left).
List<CubeSticker3D> buildCornerCutSolvedStickers() {
  final stickers = <CubeSticker3D>[];

  for (int a = -1; a <= 1; a++) {
    for (int b = -1; b <= 1; b++) {
      // Top (+Y): electric mint with subtle warm off-white accents.
      final topAccent = (a == 0 && b == 0) || (a == 1 && b == -1);
      stickers.add(
        CubeSticker3D(
          pos: IntVec3(a, 1, b),
          normal: const IntVec3(0, 1, 0),
          color: topAccent ? AppTheme.textPrimary : AppTheme.primary,
        ),
      );

      // Right (+X): deep instrument slate with electric mint corner accents.
      final rightAccent = (a == 1 && b == -1) || (a == -1 && b == 0);
      stickers.add(
        CubeSticker3D(
          pos: IntVec3(1, a, b),
          normal: const IntVec3(1, 0, 0),
          color: rightAccent
              ? AppTheme.primary.withValues(alpha: 0.78)
              : AppTheme.surfaceRaised,
        ),
      );

      // Left (+Z): dark slate with pressed mint diagonal pattern.
      final leftRow = 1 - a;
      final leftCol = b + 1;
      stickers.add(
        CubeSticker3D(
          pos: IntVec3(b, a, 1),
          normal: const IntVec3(0, 0, 1),
          color: (leftRow + leftCol) % 3 == 0
              ? AppTheme.primaryLedge
              : AppTheme.elevated,
        ),
      );

      // Hidden back/bottom faces (visible while scrambled for vivid 3D contrast).
      final isBackAmber = (a == 1 && b == 0) || (a == 0 && b == -1) || (a == -1 && b == 1);
      stickers.add(
        CubeSticker3D(
          pos: IntVec3(a, -1, b),
          normal: const IntVec3(0, -1, 0),
          color: isBackAmber
              ? AppTheme.streak
              : AppTheme.surfaceRaised,
        ),
      );
      stickers.add(
        CubeSticker3D(
          pos: IntVec3(-1, a, b),
          normal: const IntVec3(-1, 0, 0),
          color: (a == 1 && b == 1)
              ? AppTheme.primary
              : (a == -1 && b == -1)
                  ? AppTheme.textPrimary
                  : (a == 0 && b == 1)
                      ? AppTheme.streak.withValues(alpha: 0.92)
                      : AppTheme.elevated,
        ),
      );
      stickers.add(
        CubeSticker3D(
          pos: IntVec3(b, a, -1),
          normal: const IntVec3(0, 0, -1),
          color: (a == 0 && b == 0) || (a == 1 && b == -1)
              ? AppTheme.streak.withValues(alpha: 0.92)
              : (a + b).isEven
                  ? AppTheme.primary
                  : AppTheme.surfaceRaised,
        ),
      );
    }
  }

  return List<CubeSticker3D>.unmodifiable(stickers);
}

class _FloatVec3 {
  final double x;
  final double y;
  final double z;

  const _FloatVec3(this.x, this.y, this.z);

  _FloatVec3 rotate(CubeAxis axis, double radians) {
    final c = math.cos(radians);
    final s = math.sin(radians);
    return switch (axis) {
      CubeAxis.x => _FloatVec3(x, y * c - z * s, y * s + z * c),
      CubeAxis.y => _FloatVec3(x * c + z * s, y, -x * s + z * c),
      CubeAxis.z => _FloatVec3(x * c - y * s, x * s + y * c, z),
    };
  }
}

/// Isometric 3D self-solving Rubik's cube driven by a normalized [progress]
/// value (`0.0` scrambled → `1.0` solved CornerCut hero cube).
class SelfSolvingCubeMark extends StatelessWidget {
  final double size;
  final double progress;
  final bool reduceMotion;

  const SelfSolvingCubeMark({
    super.key,
    required this.size,
    required this.progress,
    this.reduceMotion = false,
  });

  static final List<CubeSticker3D> _solved = buildCornerCutSolvedStickers();
  static final List<List<CubeSticker3D>> _stepStates = _precomputeStepStates();

  static List<List<CubeSticker3D>> _precomputeStepStates() {
    var current = applyMoves(_solved, invertMoves(kHeroCubeSolveMoves));
    final states = <List<CubeSticker3D>>[current];
    for (final move in kHeroCubeSolveMoves) {
      current = applyMoves(current, [move]);
      states.add(current);
    }
    return states;
  }

  @override
  Widget build(BuildContext context) {
    final effectiveProgress = reduceMotion ? 1.0 : progress.clamp(0.0, 1.0);
    return CustomPaint(
      size: Size.square(size),
      painter: _SelfSolvingCubePainter(
        progress: effectiveProgress,
        moves: kHeroCubeSolveMoves,
        stepStates: _stepStates,
      ),
    );
  }
}

/// Isometric 3D cube performing `R U R' U'` ("Sexy Move") with damped magnetic
/// overshoot physics, starting 4 moves away so the final `U'` locks solved.
class SexyMoveCubeMark extends StatelessWidget {
  final double size;
  final double progress;
  final bool reduceMotion;

  const SexyMoveCubeMark({
    super.key,
    required this.size,
    required this.progress,
    this.reduceMotion = false,
  });

  static final List<CubeSticker3D> _solved = buildCornerCutSolvedStickers();
  static final List<List<CubeSticker3D>> _stepStates = _precomputeStepStates();

  static List<List<CubeSticker3D>> _precomputeStepStates() {
    var current = applyMoves(_solved, invertMoves(kSexyMoves));
    final states = <List<CubeSticker3D>>[current];
    for (final move in kSexyMoves) {
      current = applyMoves(current, [move]);
      states.add(current);
    }
    return states;
  }

  @override
  Widget build(BuildContext context) {
    final effectiveProgress = reduceMotion ? 1.0 : progress.clamp(0.0, 1.0);
    return CustomPaint(
      size: Size.square(size),
      painter: _SelfSolvingCubePainter(
        progress: effectiveProgress,
        moves: kSexyMoves,
        stepStates: _stepStates,
        holdStart: 0.0,
        turnFraction: 0.88,
        turnEase: magneticQuarterTurnCurve,
      ),
    );
  }
}

class _ProjectedQuad {
  final List<Offset> points;
  final double depth;
  final Color color;
  final double shading;

  const _ProjectedQuad({
    required this.points,
    required this.depth,
    required this.color,
    required this.shading,
  });
}

class _SelfSolvingCubePainter extends CustomPainter {
  final double progress;
  final List<CubeMove> moves;
  final List<List<CubeSticker3D>> stepStates;
  final double holdStart;
  final double turnFraction;
  final double Function(double t)? turnEase;

  const _SelfSolvingCubePainter({
    required this.progress,
    required this.moves,
    required this.stepStates,
    this.holdStart = 0.10,
    this.turnFraction = 0.80,
    this.turnEase,
  });

  static const double _cos30 = 0.8660254037844386;
  static const double _sin30 = 0.5;
  static const double _invSqrt3 = 0.5773502691896258;
  static const double _stickerHalf = 0.42;

  Offset _project(_FloatVec3 v, Offset center, double unit) {
    final sx = (v.x - v.z) * _cos30 * unit;
    final sy = (v.x + v.z) * _sin30 * unit - v.y * unit;
    return Offset(center.dx + sx, center.dy + sy);
  }

  double _depth(_FloatVec3 v) => (v.x + v.y + v.z) * _invSqrt3;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    // Matches the visual footprint of the original 80 px isometric hero cube.
    final unit = size.width * 0.153;

    final totalMoves = moves.length;
    List<CubeSticker3D> stickers;
    CubeMove? activeMove;
    double activeAngle = 0.0;

    if (progress <= holdStart) {
      stickers = stepStates.first;
    } else if (progress >= 1.0) {
      stickers = stepStates.last;
    } else {
      final scaled = ((progress - holdStart) / (1.0 - holdStart)) * totalMoves;
      final moveIndex = scaled.floor().clamp(0, totalMoves - 1);
      final slotT = (scaled - moveIndex).clamp(0.0, 1.0);
      final turnT = (slotT / turnFraction).clamp(0.0, 1.0);
      stickers = stepStates[moveIndex];
      activeMove = moves[moveIndex];
      final easeFn = turnEase ?? Curves.easeInOutCubic.transform;
      final eased = easeFn(turnT);
      activeAngle = activeMove.direction * (math.pi / 2) * eased;
    }

    // First pass: dark matte core body under gaps so turning slices look solid.
    final quads = <_ProjectedQuad>[];
    for (final sticker in stickers) {
      final shouldRotate = activeMove != null &&
          sticker.pos.component(activeMove.axis) == activeMove.layer;

      final n = sticker.normal;
      var fNormal = _FloatVec3(
        n.x.toDouble(),
        n.y.toDouble(),
        n.z.toDouble(),
      );
      if (shouldRotate) {
        fNormal = fNormal.rotate(activeMove.axis, activeAngle);
      }

      // Back-face cull relative to isometric camera direction (+1, +1, +1).
      final facing = fNormal.x + fNormal.y + fNormal.z;
      if (facing <= 0.05) {
        continue;
      }

      // Build the 4 local corners around sticker center on the cube face.
      final faceCenter = _FloatVec3(
        sticker.pos.x + n.x * 0.5,
        sticker.pos.y + n.y * 0.5,
        sticker.pos.z + n.z * 0.5,
      );

      final (uAxis, vAxis) = _faceTangents(n);
      final corners3D = <_FloatVec3>[];
      double sumDepth = 0.0;
      for (final (su, sv) in const [
        (-_stickerHalf, -_stickerHalf),
        (_stickerHalf, -_stickerHalf),
        (_stickerHalf, _stickerHalf),
        (-_stickerHalf, _stickerHalf),
      ]) {
        var corner = _FloatVec3(
          faceCenter.x + uAxis.x * su + vAxis.x * sv,
          faceCenter.y + uAxis.y * su + vAxis.y * sv,
          faceCenter.z + uAxis.z * su + vAxis.z * sv,
        );
        if (shouldRotate) {
          corner = corner.rotate(activeMove.axis, activeAngle);
        }
        corners3D.add(corner);
        sumDepth += _depth(corner);
      }

      // Gentle directional sheen from upper-left camera key light.
      final light = (fNormal.y * 0.55 + fNormal.z * 0.20 + fNormal.x * 0.12)
          .clamp(-0.2, 0.7);
      final shading = (0.90 + light * 0.22).clamp(0.82, 1.08);

      quads.add(
        _ProjectedQuad(
          points: [for (final c in corners3D) _project(c, center, unit)],
          depth: sumDepth / 4.0,
          color: sticker.color,
          shading: shading,
        ),
      );
    }

    // Painter's algorithm back-to-front sorting.
    quads.sort((a, b) => a.depth.compareTo(b.depth));

    // Soft dark backing silhouette so turning slice seams never reveal void holes.
    final corePts = <Offset>[];
    for (int i = 0; i < 6; i++) {
      final angle = (math.pi / 6) + i * (math.pi / 3);
      corePts.add(
        Offset(
          center.dx + math.cos(angle) * unit * 2.38,
          center.dy + math.sin(angle) * unit * 2.38,
        ),
      );
    }
    final hex = Path()..addPolygon(corePts, true);
    canvas.drawPath(hex, Paint()..color = const Color(0xCC090B0E));

    final borderPaint = Paint()
      ..color = AppTheme.bg
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..strokeJoin = StrokeJoin.round;

    for (final quad in quads) {
      final path = Path()
        ..moveTo(quad.points[0].dx, quad.points[0].dy)
        ..lineTo(quad.points[1].dx, quad.points[1].dy)
        ..lineTo(quad.points[2].dx, quad.points[2].dy)
        ..lineTo(quad.points[3].dx, quad.points[3].dy)
        ..close();

      final base = quad.color;
      final shaded = Color.fromARGB(
        (base.a * 255.0).round().clamp(0, 255),
        (base.r * 255.0 * quad.shading).round().clamp(0, 255),
        (base.g * 255.0 * quad.shading).round().clamp(0, 255),
        (base.b * 255.0 * quad.shading).round().clamp(0, 255),
      );

      canvas.drawPath(path, Paint()..color = shaded);
      canvas.drawPath(path, borderPaint);
    }
  }

  (_FloatVec3, _FloatVec3) _faceTangents(IntVec3 n) {
    if (n.y != 0) {
      return (const _FloatVec3(1, 0, 0), const _FloatVec3(0, 0, 1));
    }
    if (n.x != 0) {
      return (const _FloatVec3(0, 1, 0), const _FloatVec3(0, 0, 1));
    }
    return (const _FloatVec3(1, 0, 0), const _FloatVec3(0, 1, 0));
  }

  @override
  bool shouldRepaint(covariant _SelfSolvingCubePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.moves != moves ||
      oldDelegate.turnEase != turnEase;
}

/// Momentary diagonal brushed-metallic light ribbon that sweeps across a card
/// (`0.0` off-left → `1.0` off-right) without looping endlessly.
class MetallicSheenOverlay extends StatelessWidget {
  final double progress;
  final double borderRadius;

  const MetallicSheenOverlay({
    super.key,
    required this.progress,
    this.borderRadius = 20,
  });

  @override
  Widget build(BuildContext context) {
    if (progress <= 0.0 || progress >= 1.0) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: CustomPaint(
          painter: _MetallicSheenPainter(progress: progress),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _MetallicSheenPainter extends CustomPainter {
  final double progress;

  const _MetallicSheenPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final eased = AppTheme.motionEaseOut.transform(progress);
    final w = size.width;
    final h = size.height;
    final ribbonW = w * 0.50;
    final x = (-ribbonW * 1.4) + eased * (w + ribbonW * 2.8);
    final fade = math.sin(progress * math.pi).clamp(0.0, 1.0);

    canvas.save();
    canvas.translate(x, h / 2);
    canvas.rotate(-0.38); // ~ -22° brushed titanium bevel highlight

    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: ribbonW,
      height: h * 2.8,
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            AppTheme.primary.withValues(alpha: 0.0),
            AppTheme.primary.withValues(alpha: 0.06 * fade),
            AppTheme.textPrimary.withValues(alpha: 0.30 * fade),
            AppTheme.primary.withValues(alpha: 0.07 * fade),
            AppTheme.primary.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.25, 0.5, 0.72, 1.0],
        ).createShader(rect),
    );

    // Crisp hairline specular core inside the ribbon
    final coreRect = Rect.fromCenter(
      center: Offset.zero,
      width: 6,
      height: h * 2.8,
    );
    canvas.drawRect(
      coreRect,
      Paint()..color = AppTheme.textPrimary.withValues(alpha: 0.22 * fade),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MetallicSheenPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Continuously scrambling and solving 3D isometric Rubik's cube for empty
/// states. Uses a ping-pong (`reverse: true`) loop for seamless zero-jump
/// motion and renders statically under reduced motion.
class LoopingScrambleCube extends StatefulWidget {
  final double size;

  const LoopingScrambleCube({
    super.key,
    this.size = 76,
  });

  @override
  State<LoopingScrambleCube> createState() => _LoopingScrambleCubeState();
}

class _LoopingScrambleCubeState extends State<LoopingScrambleCube>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 1.0;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => SelfSolvingCubeMark(
          size: widget.size,
          progress: reduceMotion ? 1.0 : _controller.value,
          reduceMotion: reduceMotion,
        ),
      ),
    );
  }
}
