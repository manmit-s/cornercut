import 'dart:math' as math;

import 'package:cornercut/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Multi-layer molten flame rendered with dual-harmonic tip sway, breathing
/// core, rising micro embers, and streak-scaled heat halo.
///
/// Quiet and dormant at `streakDays == 0`; honors reduced motion.
class AnimatedStreakFlame extends StatefulWidget {
  final double size;
  final int streakDays;
  final bool showHalo;

  const AnimatedStreakFlame({
    super.key,
    required this.size,
    required this.streakDays,
    this.showHalo = true,
  });

  @override
  State<AnimatedStreakFlame> createState() => _AnimatedStreakFlameState();
}

class _AnimatedStreakFlameState extends State<AnimatedStreakFlame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncLoop();
  }

  @override
  void didUpdateWidget(covariant AnimatedStreakFlame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.streakDays > 0) != (widget.streakDays > 0)) {
      _syncLoop();
    }
  }

  void _syncLoop() {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final shouldAnimate = !reduceMotion && widget.streakDays > 0;
    if (shouldAnimate) {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    } else {
      _controller.stop();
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
        builder: (context, _) {
          return CustomPaint(
            size: Size.square(widget.size),
            painter: _MoltenFlamePainter(
              phase: reduceMotion ? 0.0 : _controller.value,
              streakDays: widget.streakDays,
              showHalo: widget.showHalo,
            ),
          );
        },
      ),
    );
  }
}

class _MoltenFlamePainter extends CustomPainter {
  final double phase;
  final int streakDays;
  final bool showHalo;

  const _MoltenFlamePainter({
    required this.phase,
    required this.streakDays,
    required this.showHalo,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final baseY = h * 0.86;
    final tau = phase * math.pi * 2;

    if (streakDays <= 0) {
      // Dormant muted outline ember
      final dormant = Path()
        ..moveTo(cx, h * 0.22)
        ..cubicTo(cx + w * 0.28, h * 0.44, cx + w * 0.26, baseY, cx, baseY)
        ..cubicTo(cx - w * 0.26, baseY, cx - w * 0.28, h * 0.44, cx, h * 0.22)
        ..close();
      canvas.drawPath(
        dormant,
        Paint()
          ..color = AppTheme.textTertiary.withValues(alpha: 0.42)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (w * 0.075).clamp(1.2, 3.0)
          ..strokeJoin = StrokeJoin.round,
      );
      return;
    }

    // Intensity scales gently with streak length: calm -> steady -> molten -> white-gold core.
    final tier = streakDays >= 30
        ? 3
        : (streakDays >= 7 ? 2 : (streakDays >= 3 ? 1 : 0));
    final heightFactor = [0.68, 0.74, 0.80, 0.84][tier];
    final widthFactor = [0.27, 0.30, 0.33, 0.35][tier];
    final swayAmp = w * (0.045 + tier * 0.012);
    final sway = math.sin(tau) * swayAmp + math.sin(tau * 2 + 1.1) * swayAmp * 0.35;
    final breathe = math.sin(tau * 2) * h * 0.032;

    if (showHalo) {
      final haloRadius = w * (0.48 + tier * 0.04 + math.sin(tau * 2) * 0.03);
      final haloAlpha = 0.22 + tier * 0.06 + math.sin(tau) * 0.04;
      canvas.drawCircle(
        Offset(cx, h * 0.56),
        haloRadius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              AppTheme.streak.withValues(alpha: haloAlpha),
              AppTheme.streak.withValues(alpha: haloAlpha * 0.28),
              AppTheme.streak.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.52, 1.0],
          ).createShader(
            Rect.fromCircle(center: Offset(cx, h * 0.56), radius: haloRadius),
          ),
      );
    }

    // 1. Outer molten amber-orange flame body with organic tip sway
    final tipY = baseY - h * heightFactor + breathe;
    final outer = Path()
      ..moveTo(cx + sway, tipY)
      ..cubicTo(
        cx + w * widthFactor * 0.55 + sway * 0.35,
        tipY + h * 0.24,
        cx + w * widthFactor,
        h * 0.54,
        cx + w * widthFactor * 0.72,
        baseY - h * 0.08,
      )
      ..quadraticBezierTo(cx, baseY + h * 0.08, cx - w * widthFactor * 0.72, baseY - h * 0.08)
      ..cubicTo(
        cx - w * widthFactor,
        h * 0.54,
        cx - w * widthFactor * 0.55 + sway * 0.2,
        tipY + h * 0.24,
        cx + sway,
        tipY,
      )
      ..close();

    canvas.drawPath(
      outer,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [
            Color(0xFFFFB25E),
            AppTheme.streak,
            Color(0xFFD9532F),
          ],
          stops: const [0.0, 0.56, 1.0],
        ).createShader(Rect.fromLTWH(0, tipY, w, baseY - tipY)),
    );

    // 2. Secondary licking tongue on right shoulder
    final sideTipY = baseY - h * (heightFactor * 0.66) - breathe * 0.7;
    final sideSway = math.cos(tau + 0.8) * swayAmp * 0.6;
    final tongue = Path()
      ..moveTo(cx + w * 0.16 + sideSway, sideTipY)
      ..quadraticBezierTo(
        cx + w * 0.34,
        h * 0.56,
        cx + w * 0.18,
        baseY - h * 0.08,
      )
      ..quadraticBezierTo(cx + w * 0.08, h * 0.58, cx + w * 0.16 + sideSway, sideTipY)
      ..close();
    canvas.drawPath(
      tongue,
      Paint()..color = AppTheme.streak.withValues(alpha: 0.75),
    );

    // 3. Hot inner amber-gold core
    final innerTipY = baseY - h * (heightFactor * 0.54) + breathe * 0.6;
    final innerSway = sway * 0.48;
    final inner = Path()
      ..moveTo(cx + innerSway, innerTipY)
      ..cubicTo(
        cx + w * 0.16,
        innerTipY + h * 0.16,
        cx + w * 0.17,
        baseY - h * 0.08,
        cx,
        baseY - h * 0.02,
      )
      ..cubicTo(
        cx - w * 0.17,
        baseY - h * 0.08,
        cx - w * 0.16,
        innerTipY + h * 0.16,
        cx + innerSway,
        innerTipY,
      )
      ..close();
    canvas.drawPath(
      inner,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            tier >= 3 ? const Color(0xFFFFF6D6) : const Color(0xFFFFE58A),
            AppTheme.inspection,
            AppTheme.streak,
          ],
        ).createShader(Rect.fromLTWH(0, innerTipY, w, baseY - innerTipY)),
    );

    // 4. White-hot base spark dot
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + innerSway * 0.25, baseY - h * 0.14),
        width: w * 0.14,
        height: h * 0.12,
      ),
      Paint()..color = const Color(0xDDFFF4D1),
    );

    // 5. Rising micro embers (visible nicely when flame >= 28 px or high streak)
    final emberCount = w >= 48 ? 4 : (tier >= 1 ? 2 : 1);
    for (int i = 0; i < emberCount; i++) {
      final t = (phase + i * (1.0 / emberCount)) % 1.0;
      final driftX = math.sin(t * math.pi * 2 + i * 1.9) * w * (0.14 + (i % 2) * 0.08);
      final ex = cx + driftX + (i.isEven ? -w * 0.06 : w * 0.06);
      final ey = h * 0.56 - t * h * 0.54;
      final alpha = (math.sin(t * math.pi) * 0.85).clamp(0.0, 1.0);
      final radius = (w * (0.022 + (i % 2) * 0.008)).clamp(0.9, 3.8) * (1.0 - t * 0.45);
      canvas.drawCircle(
        Offset(ex, ey),
        radius,
        Paint()
          ..color = (i.isEven ? AppTheme.inspection : AppTheme.streak)
              .withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MoltenFlamePainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.streakDays != streakDays ||
      oldDelegate.showHalo != showHalo;
}
