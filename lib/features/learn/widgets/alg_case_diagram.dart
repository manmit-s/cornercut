import 'dart:math' as math;

import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/features/learn/domain/f2l_cases.dart';
import 'package:cornercut/features/learn/domain/oll_cases.dart';
import 'package:cornercut/features/learn/domain/pll_cases.dart';
import 'package:cornercut/features/timer/domain/cube_net_state.dart';
import 'package:material_ui/material_ui.dart';

/// Isometric 3D diagram of an F2L case targeting the `FR` slot
/// (`U = yellow`, `D = white`, `F = green`, `R = orange`).
///
/// Highlights the target white–green–orange corner and green–orange edge in
/// full brightness, dims irrelevant U-layer stickers to dark slate, and adds a
/// crisp edge tab behind `UB`/`UL` so back/left edge colors remain visible.
class F2lCaseDiagram extends StatelessWidget {
  final F2lCase f2lCase;

  const F2lCaseDiagram({
    super.key,
    required this.f2lCase,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          '${f2lCase.label} F2L case diagram, corner ${f2lCase.cornerSlot.name}, '
          'edge ${f2lCase.edgeSlot.name}.',
      image: true,
      child: AspectRatio(
        aspectRatio: 1,
        child: CustomPaint(
          key: ValueKey('alg_diagram_${f2lCase.id}'),
          painter: _F2lCaseDiagramPainter(f2lCase: f2lCase),
        ),
      ),
    );
  }
}

class _F2lCaseDiagramPainter extends CustomPainter {
  final F2lCase f2lCase;

  const _F2lCaseDiagramPainter({required this.f2lCase});

  static Color _colorFor(CubeColor color) {
    return switch (color) {
      CubeColor.white => const Color(0xFFEAE6DC),
      CubeColor.yellow => const Color(0xFF2B3438),
      CubeColor.green => const Color(0xFF00C98D),
      CubeColor.blue => const Color(0xFF3E7FF0),
      CubeColor.orange => const Color(0xFFF08A3C),
      CubeColor.red => const Color(0xFFE44C62),
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    // Isometric cube spans ~5.2*step horizontally and ~6.0*step vertically.
    final step = side / 6.2;
    final cos30 = 0.8660254;
    final sin30 = 0.5;
    final vx = Offset(cos30 * step, sin30 * step);
    final vy = Offset(-cos30 * step, sin30 * step);
    final vz = Offset(0, step);

    // Center cube cleanly inside square bounds with room for back/left tabs.
    final topCenter = Offset(
      size.width / 2,
      (size.height - 6.0 * step) / 2 + 0.16 * step,
    );

    final state = f2lCase.expectedState;
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, step * 0.08)
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF0B0C0F);

    void drawQuad(
      Offset p0,
      Offset dx,
      Offset dy,
      Color fill, {
      double inset = 0.08,
      Paint? outline,
    }) {
      final a = p0 + dx * inset + dy * inset;
      final b = p0 + dx * (1 - inset) + dy * inset;
      final c = p0 + dx * (1 - inset) + dy * (1 - inset);
      final d = p0 + dx * inset + dy * (1 - inset);
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..lineTo(c.dx, c.dy)
        ..lineTo(d.dx, d.dy)
        ..close();
      canvas.drawPath(path, Paint()..color = fill);
      canvas.drawPath(path, outline ?? borderPaint);
    }

    Color resolveSticker(CubeFace face, int idx, Color baseColor) {
      if (state.sticker(face, idx) == CubeColor.yellow) {
        return const Color(0xFF283135);
      }
      // Subtle dim on non-target solved lower-layer stickers so the FR pair pops.
      final isFrSlot = (face == CubeFace.f && (idx == 5 || idx == 8)) ||
          (face == CubeFace.r && (idx == 3 || idx == 6));
      final isULayer = (face == CubeFace.u) || idx < 3;
      if (!isFrSlot && !isULayer) {
        return baseColor.withValues(alpha: 0.56);
      }
      return baseColor;
    }

    // Back/left hidden sticker tabs for UB and UL edges so no case is ambiguous.
    if (f2lCase.edgeSlot == F2lEdgeSlot.ub) {
      final bColor = _colorFor(state.sticker(CubeFace.b, 1));
      final base = topCenter + vx;
      drawQuad(base + Offset(0, -step * 0.28), vx, Offset(0, step * 0.24), bColor, inset: 0.08);
    } else if (f2lCase.edgeSlot == F2lEdgeSlot.ul) {
      final lColor = _colorFor(state.sticker(CubeFace.l, 1));
      final base = topCenter + vy;
      drawQuad(base + Offset(-step * 0.24, -step * 0.14), Offset(step * 0.22, step * 0.12), vy, lColor, inset: 0.08);
    }

    // U face (top diamond).
    for (int r = 0; r < 3; r++) {
      for (int c = 0; c < 3; c++) {
        final idx = r * 3 + c;
        final p0 = topCenter + vy * r.toDouble() + vx * c.toDouble();
        final color = resolveSticker(
          CubeFace.u,
          idx,
          _colorFor(state.sticker(CubeFace.u, idx)),
        );
        drawQuad(p0, vx, vy, color);
      }
    }

    // F face (front-left, green front).
    final fOrigin = topCenter + vy * 3.0;
    for (int r = 0; r < 3; r++) {
      for (int c = 0; c < 3; c++) {
        final idx = r * 3 + c;
        final p0 = fOrigin + vx * c.toDouble() + vz * r.toDouble();
        final raw = state.sticker(CubeFace.f, idx);
        final isEmptyFrSlot = raw == CubeColor.yellow && (idx == 5 || idx == 8);
        final color = isEmptyFrSlot
            ? const Color(0xFF141A1D)
            : resolveSticker(CubeFace.f, idx, _colorFor(raw));
        final outline = isEmptyFrSlot
            ? (Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = math.max(1.0, step * 0.08)
              ..color = AppTheme.primary.withValues(alpha: 0.55))
            : null;
        drawQuad(p0, vx, vz, color, outline: outline);
      }
    }

    // R face (front-right, orange right).
    final rOrigin = fOrigin + vx * 3.0;
    for (int r = 0; r < 3; r++) {
      for (int c = 0; c < 3; c++) {
        final idx = r * 3 + c;
        final p0 = rOrigin - vy * c.toDouble() + vz * r.toDouble();
        final raw = state.sticker(CubeFace.r, idx);
        final isEmptyFrSlot = raw == CubeColor.yellow && (idx == 3 || idx == 6);
        final color = isEmptyFrSlot
            ? const Color(0xFF141A1D)
            : resolveSticker(CubeFace.r, idx, _colorFor(raw));
        final outline = isEmptyFrSlot
            ? (Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = math.max(1.0, step * 0.08)
              ..color = AppTheme.primary.withValues(alpha: 0.55))
            : null;
        drawQuad(p0, -vy, vz, color, outline: outline);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _F2lCaseDiagramPainter oldDelegate) {
    return oldDelegate.f2lCase.id != f2lCase.id;
  }
}

/// Diagram of an OLL case's yellow orientation pattern (top-down U face plus
/// adjacent top-row strips). Oriented yellow stickers pop in bright yellow;
/// non-yellow stickers render muted dark grey for instant recognition.
class OllCaseDiagram extends StatelessWidget {
  final OllCase ollCase;

  const OllCaseDiagram({
    super.key,
    required this.ollCase,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${ollCase.label} OLL orientation diagram.',
      image: true,
      child: AspectRatio(
        aspectRatio: 1,
        child: CustomPaint(
          key: ValueKey('alg_diagram_${ollCase.id}'),
          painter: _AlgCaseDiagramPainter(
            state: ollCase.expectedState,
            ollMaskOnly: true,
          ),
        ),
      ),
    );
  }
}

/// Diagram of a PLL case's expected U-layer state with permutation arrows.
///
/// Draws the yellow U face surrounded by the adjacent top-row stickers of
/// `B` (top), `R` (right), `F` (bottom), and `L` (left), then overlays curved
/// arrows following the case's explicit corner/edge cycles (from each piece's
/// current position to the position it must move to).
class AlgCaseDiagram extends StatelessWidget {
  final PllCase pllCase;
  final bool showArrows;

  const AlgCaseDiagram({
    super.key,
    required this.pllCase,
    this.showArrows = true,
  });

  static String _describeCycles(List<List<String>> cycles) {
    if (cycles.isEmpty) {
      return 'none';
    }
    return cycles.map((cycle) => cycle.join(' to ')).join('; ');
  }

  @override
  Widget build(BuildContext context) {
    final description =
        '${pllCase.label} PLL case diagram. '
        'Corner cycles: ${_describeCycles(pllCase.cornerCycles)}. '
        'Edge cycles: ${_describeCycles(pllCase.edgeCycles)}.';
    return Semantics(
      label: description,
      image: true,
      child: AspectRatio(
        aspectRatio: 1,
        child: CustomPaint(
          key: ValueKey('alg_diagram_${pllCase.id}'),
          painter: _AlgCaseDiagramPainter(
            state: pllCase.expectedState,
            cornerCycles: pllCase.cornerCycles,
            edgeCycles: pllCase.edgeCycles,
            showArrows: showArrows,
          ),
        ),
      ),
    );
  }
}

class _AlgCaseDiagramPainter extends CustomPainter {
  final CubeNetState state;
  final List<List<String>> cornerCycles;
  final List<List<String>> edgeCycles;
  final bool showArrows;
  final bool ollMaskOnly;

  const _AlgCaseDiagramPainter({
    required this.state,
    this.cornerCycles = const [],
    this.edgeCycles = const [],
    this.showArrows = false,
    this.ollMaskOnly = false,
  });

  static Color _colorFor(CubeColor color, {required bool ollMaskOnly}) {
    if (ollMaskOnly) {
      return color == CubeColor.yellow
          ? const Color(0xFFE7C229)
          : const Color(0xFF2B3438);
    }
    return switch (color) {
      CubeColor.white => const Color(0xFFEAE6DC),
      CubeColor.yellow => const Color(0xFFE7C229),
      CubeColor.green => const Color(0xFF00C98D),
      CubeColor.blue => const Color(0xFF3E7FF0),
      CubeColor.orange => const Color(0xFFF08A3C),
      CubeColor.red => const Color(0xFFE44C62),
    };
  }

  static const Map<String, Offset> _cornerCells = {
    'UBL': Offset(0, 0),
    'UBR': Offset(2, 0),
    'UFL': Offset(0, 2),
    'UFR': Offset(2, 2),
  };

  static const Map<String, Offset> _edgeCells = {
    'UB': Offset(1, 0),
    'UL': Offset(0, 1),
    'UR': Offset(2, 1),
    'UF': Offset(1, 2),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    final origin = Offset(
      (size.width - side) / 2,
      (size.height - side) / 2,
    );
    // U face is 3 cells wide; side strips add 0.46 cells on each edge.
    const strip = 0.46;
    const outerCells = 3 + strip * 2;
    final cell = side / outerCells;
    final gap = cell * 0.06;
    final uOrigin = origin + Offset(strip * cell, strip * cell);

    void drawSticker(Rect rect, CubeColor color) {
      final radius = Radius.circular(cell * 0.11);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, radius),
        Paint()..color = const Color(0xFF0B0C0F),
      );
      final inner = rect.deflate(gap);
      canvas.drawRRect(
        RRect.fromRectAndRadius(inner, radius),
        Paint()..color = _colorFor(color, ollMaskOnly: ollMaskOnly),
      );
    }

    void drawFaceCell(int row, int col, CubeColor color) {
      final rect = Rect.fromLTWH(
        uOrigin.dx + col * cell,
        uOrigin.dy + row * cell,
        cell,
        cell,
      );
      drawSticker(rect, color);
    }

    // Side strips around U, oriented consistently with the unfolded cube net.
    // Top (B): B[2], B[1], B[0] left to right.
    for (int col = 0; col < 3; col++) {
      final rect = Rect.fromLTWH(
        uOrigin.dx + col * cell,
        uOrigin.dy - strip * cell,
        cell,
        strip * cell,
      );
      drawSticker(rect, state.sticker(CubeFace.b, 2 - col));
    }
    // Bottom (F): F[0], F[1], F[2] left to right.
    for (int col = 0; col < 3; col++) {
      final rect = Rect.fromLTWH(
        uOrigin.dx + col * cell,
        uOrigin.dy + 3 * cell,
        cell,
        strip * cell,
      );
      drawSticker(rect, state.sticker(CubeFace.f, col));
    }
    // Left (L): top to bottom L[0], L[1], L[2].
    for (int row = 0; row < 3; row++) {
      final rect = Rect.fromLTWH(
        uOrigin.dx - strip * cell,
        uOrigin.dy + row * cell,
        strip * cell,
        cell,
      );
      drawSticker(rect, state.sticker(CubeFace.l, row));
    }
    // Right (R): top to bottom R[2], R[1], R[0].
    for (int row = 0; row < 3; row++) {
      final rect = Rect.fromLTWH(
        uOrigin.dx + 3 * cell,
        uOrigin.dy + row * cell,
        strip * cell,
        cell,
      );
      drawSticker(rect, state.sticker(CubeFace.r, 2 - row));
    }

    // U face stickers.
    for (int row = 0; row < 3; row++) {
      for (int col = 0; col < 3; col++) {
        drawFaceCell(row, col, state.sticker(CubeFace.u, row * 3 + col));
      }
    }

    // Crisp dark frame around the U face so arrows read clearly.
    final frame = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        uOrigin.dx - gap,
        uOrigin.dy - gap,
        3 * cell + gap * 2,
        3 * cell + gap * 2,
      ),
      Radius.circular(cell * 0.14),
    );
    canvas.drawRRect(
      frame,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, cell * 0.045)
        ..color = const Color(0xCC0B0C0F),
    );

    if (!showArrows) {
      return;
    }

    Offset centerOf(Offset cellCoord) {
      return uOrigin + Offset(
        (cellCoord.dx + 0.5) * cell,
        (cellCoord.dy + 0.5) * cell,
      );
    }

    for (final cycle in cornerCycles) {
      _drawCycleArrows(
        canvas,
        cycle: cycle,
        cells: _cornerCells,
        centerOf: centerOf,
        cell: cell,
        curvature: 0.2,
      );
    }
    for (final cycle in edgeCycles) {
      _drawCycleArrows(
        canvas,
        cycle: cycle,
        cells: _edgeCells,
        centerOf: centerOf,
        cell: cell,
        curvature: 0.14,
      );
    }
  }

  void _drawCycleArrows(
    Canvas canvas, {
    required List<String> cycle,
    required Map<String, Offset> cells,
    required Offset Function(Offset cellCoord) centerOf,
    required double cell,
    required double curvature,
  }) {
    for (int i = 0; i < cycle.length; i++) {
      final fromCell = cells[cycle[i]];
      final toCell = cells[cycle[(i + 1) % cycle.length]];
      if (fromCell == null || toCell == null) {
        continue;
      }
      final from = centerOf(fromCell);
      final to = centerOf(toCell);
      final delta = to - from;
      final distance = delta.distance;
      if (distance <= 0.001) {
        continue;
      }
      final direction = delta / distance;
      final normal = Offset(-direction.dy, direction.dx);
      final trim = cell * 0.2;
      final start = from + direction * trim;
      final end = to - direction * trim;
      final span = end - start;
      final control =
          start + span * 0.5 + normal * span.distance * curvature;

      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);

      // Dark halo underneath keeps arrows legible on any sticker color.
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(2.6, cell * 0.17)
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xE60B0C0F),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.25, cell * 0.075)
          ..strokeCap = StrokeCap.round
          ..color = AppTheme.textPrimary,
      );

      final tangent = end - control;
      final tangentLength = tangent.distance;
      if (tangentLength <= 0.001) {
        continue;
      }
      final arrowDir = tangent / tangentLength;
      final arrowPerp = Offset(-arrowDir.dy, arrowDir.dx);
      final headLength = math.max(4.6, cell * 0.27);
      final headWidth = math.max(3.0, cell * 0.17);
      final base = end - arrowDir * headLength;
      final head = Path()
        ..moveTo(end.dx, end.dy)
        ..lineTo(
          base.dx + arrowPerp.dx * headWidth,
          base.dy + arrowPerp.dy * headWidth,
        )
        ..lineTo(
          base.dx - arrowPerp.dx * headWidth,
          base.dy - arrowPerp.dy * headWidth,
        )
        ..close();

      canvas.drawPath(
        head,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(2.4, cell * 0.15)
          ..strokeJoin = StrokeJoin.round
          ..color = const Color(0xE60B0C0F),
      );
      canvas.drawPath(
        head,
        Paint()
          ..style = PaintingStyle.fill
          ..color = AppTheme.textPrimary,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AlgCaseDiagramPainter oldDelegate) {
    return oldDelegate.state != state ||
        oldDelegate.showArrows != showArrows ||
        oldDelegate.ollMaskOnly != ollMaskOnly;
  }
}
