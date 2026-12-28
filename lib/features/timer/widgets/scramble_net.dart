import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/features/timer/domain/cube_net_state.dart';
import 'package:material_ui/material_ui.dart';

/// Compact 2D unfolded 3×3 Rubik's cube net rendered from a WCA scramble string.
///
/// Layout: `U` on top, `L F R B` across the middle, `D` on the bottom.
class ScrambleNet extends StatelessWidget {
  final String scramble;
  final double height;

  const ScrambleNet({
    super.key,
    required this.scramble,
    this.height = 84,
  });

  @override
  Widget build(BuildContext context) {
    final state = CubeNetState.fromScramble(scramble);
    // 4 faces wide (12 stickers) x 3 faces tall (9 stickers) + face gaps.
    final aspectWidth = height * (4.0 / 3.0) * 1.04;

    return Semantics(
      label: '2D scramble preview',
      child: CustomPaint(
        size: Size(aspectWidth, height),
        painter: _ScrambleNetPainter(state),
      ),
    );
  }
}

class _ScrambleNetPainter extends CustomPainter {
  final CubeNetState state;

  const _ScrambleNetPainter(this.state);

  static Color _colorFor(CubeColor color) {
    return switch (color) {
      CubeColor.white => const Color(0xFFEAE6DC),
      CubeColor.yellow => const Color(0xFFE7C229),
      CubeColor.green => const Color(0xFF00C98D),
      CubeColor.blue => const Color(0xFF3E7FF0),
      CubeColor.orange => const Color(0xFFF08A3C),
      CubeColor.red => const Color(0xFFE44C62),
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    const double faceGap = 3.5;
    const double stickerGap = 1.2;

    final faceSize = (size.height - faceGap * 2) / 3;
    final stickerSize = (faceSize - stickerGap * 2) / 3;

    final netWidth = faceSize * 4 + faceGap * 3;
    final startX = (size.width - netWidth) / 2;

    void drawFace(CubeFace face, int gridCol, int gridRow) {
      final originX = startX + gridCol * (faceSize + faceGap);
      final originY = gridRow * (faceSize + faceGap);

      // Subtle dark face backing
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(originX - 0.8, originY - 0.8, faceSize + 1.6, faceSize + 1.6),
          const Radius.circular(2.5),
        ),
        Paint()..color = AppTheme.border,
      );

      final stickers = state.face(face);
      for (int r = 0; r < 3; r++) {
        for (int c = 0; c < 3; c++) {
          final sx = originX + c * (stickerSize + stickerGap);
          final sy = originY + r * (stickerSize + stickerGap);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(sx, sy, stickerSize, stickerSize),
              const Radius.circular(1.4),
            ),
            Paint()..color = _colorFor(stickers[r * 3 + c]),
          );
        }
      }
    }

    drawFace(CubeFace.u, 1, 0);
    drawFace(CubeFace.l, 0, 1);
    drawFace(CubeFace.f, 1, 1);
    drawFace(CubeFace.r, 2, 1);
    drawFace(CubeFace.b, 3, 1);
    drawFace(CubeFace.d, 1, 2);
  }

  @override
  bool shouldRepaint(covariant _ScrambleNetPainter oldDelegate) {
    return oldDelegate.state != state;
  }
}
