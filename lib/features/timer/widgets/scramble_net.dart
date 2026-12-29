import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/features/timer/domain/cube_net_state.dart';
import 'package:material_ui/material_ui.dart';

/// Compact 2D unfolded 3×3 Rubik's cube net rendered from a WCA scramble string.
///
/// Layout: `U` on top, `L F R B` across the middle, `D` on the bottom.
/// When [scramble] updates, each sticker flips cleanly left-to-right in a wave.
class ScrambleNet extends StatefulWidget {
  final String scramble;
  final double height;

  const ScrambleNet({
    super.key,
    required this.scramble,
    this.height = 84,
  });

  @override
  State<ScrambleNet> createState() => _ScrambleNetState();
}

class _ScrambleNetState extends State<ScrambleNet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveController;
  late CubeNetState _currentState;
  late CubeNetState _previousState;

  @override
  void initState() {
    super.initState();
    _currentState = CubeNetState.fromScramble(widget.scramble);
    _previousState = _currentState;
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(covariant ScrambleNet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scramble != widget.scramble) {
      _previousState = _currentState;
      _currentState = CubeNetState.fromScramble(widget.scramble);
      if (MediaQuery.disableAnimationsOf(context)) {
        _waveController.value = 1.0;
      } else {
        _waveController.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 4 faces wide (12 stickers) x 3 faces tall (9 stickers) + face gaps.
    final aspectWidth = widget.height * (4.0 / 3.0) * 1.04;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      label: '2D scramble preview',
      child: AnimatedBuilder(
        animation: _waveController,
        builder: (context, _) => CustomPaint(
          size: Size(aspectWidth, widget.height),
          painter: _ScrambleNetPainter(
            previous: _previousState,
            current: _currentState,
            wave: reduceMotion ? 1.0 : _waveController.value,
          ),
        ),
      ),
    );
  }
}

class _ScrambleNetPainter extends CustomPainter {
  final CubeNetState previous;
  final CubeNetState current;
  final double wave;

  const _ScrambleNetPainter({
    required this.previous,
    required this.current,
    required this.wave,
  });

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
          Rect.fromLTWH(
            originX - 0.8,
            originY - 0.8,
            faceSize + 1.6,
            faceSize + 1.6,
          ),
          const Radius.circular(2.5),
        ),
        Paint()..color = AppTheme.border,
      );

      final prevStickers = previous.face(face);
      final currStickers = current.face(face);

      for (int r = 0; r < 3; r++) {
        for (int c = 0; c < 3; c++) {
          final sx = originX + c * (stickerSize + stickerGap);
          final sy = originY + r * (stickerSize + stickerGap);
          final idx = r * 3 + c;

          // Global column index (0..11) + subtle row slant for diagonal wave ripple.
          final globalCol = gridCol * 3 + c;
          final globalRow = gridRow * 3 + r;
          final order = (globalCol + globalRow * 0.25) / 13.0;
          final start = (order * 0.62).clamp(0.0, 0.62);
          const span = 0.38;
          final localT = ((wave - start) / span).clamp(0.0, 1.0);

          final showNew = localT >= 0.5 || wave >= 1.0;
          final color = _colorFor(showNew ? currStickers[idx] : prevStickers[idx]);

          // Horizontal flip width factor (1 -> 0 -> 1) when sticker color changes.
          final changed = prevStickers[idx] != currStickers[idx];
          final flipScale = (!changed || wave >= 1.0)
              ? 1.0
              : (localT < 0.5
                      ? 1.0 - (localT * 2.0)
                      : (localT - 0.5) * 2.0)
                  .clamp(0.06, 1.0);

          final drawW = stickerSize * flipScale;
          final drawX = sx + (stickerSize - drawW) / 2;

          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(drawX, sy, drawW, stickerSize),
              const Radius.circular(1.4),
            ),
            Paint()..color = color,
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
    return oldDelegate.wave != wave ||
        oldDelegate.current != current ||
        oldDelegate.previous != previous;
  }
}
