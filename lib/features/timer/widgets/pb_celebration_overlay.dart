import 'dart:math' as math;

import 'package:chronospin/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Tier of personal best celebration, ordered from highest to lowest intensity.
enum PbTier {
  single,
  ao5,
  ao12,
}

/// Choreographed, non-blocking (`IgnorePointer`) PB celebration overlay.
///
/// - **`PbTier.single`** (*Apex Chronograph Burst*): Radial flash, snapping
///   corner reticles, dual shockwave rings, 24 sequential dial ticks, and 12
///   chamfered "corner-cut" geometric shards.
/// - **`PbTier.ao5`** (*Momentum Surge*): Dual concentric mint + amber rings
///   with brief corner reticle lock-in.
/// - **`PbTier.ao12`** (*Horizon Mastery*): Crisp horizontal light-rule sweep
///   across the center axis.
///
/// Plays once with a finite duration and always honors reduced motion.
class PbCelebrationOverlay extends StatefulWidget {
  final PbTier tier;
  final int triggerKey;

  const PbCelebrationOverlay({
    super.key,
    required this.tier,
    required this.triggerKey,
  });

  static Duration durationFor(PbTier tier) {
    return switch (tier) {
      PbTier.single => const Duration(milliseconds: 1450),
      PbTier.ao5 => const Duration(milliseconds: 1150),
      PbTier.ao12 => const Duration(milliseconds: 950),
    };
  }

  @override
  State<PbCelebrationOverlay> createState() => _PbCelebrationOverlayState();
}

class _PbCelebrationOverlayState extends State<PbCelebrationOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: PbCelebrationOverlay.durationFor(widget.tier),
    );
    _controller.forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant PbCelebrationOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.triggerKey != widget.triggerKey ||
        oldWidget.tier != widget.tier) {
      _controller.duration = PbCelebrationOverlay.durationFor(widget.tier);
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;
            if (t >= 1.0) {
              return const SizedBox.shrink();
            }
            return CustomPaint(
              size: Size.infinite,
              painter: switch (widget.tier) {
                PbTier.single => _PbSinglePainter(t),
                PbTier.ao5 => _PbAo5Painter(t),
                PbTier.ao12 => _PbAo12Painter(t),
              },
            );
          },
        ),
      ),
    );
  }
}

double _interval(double t, double start, double end) {
  if (t <= start) {
    return 0.0;
  }
  if (t >= end) {
    return 1.0;
  }
  return (t - start) / (end - start);
}

double _easeOutExpo(double x) =>
    x >= 1.0 ? 1.0 : 1.0 - math.pow(2.0, -10.0 * x).toDouble();

double _easeOutCubic(double x) {
  final inv = 1.0 - x;
  return 1.0 - inv * inv * inv;
}

/// Signature PB Single animation: camera-shutter focus lock, dual shockwaves,
/// 24 radial chronograph dial ticks, and 12 chamfered corner-cut shards.
class _PbSinglePainter extends CustomPainter {
  final double t;

  const _PbSinglePainter(this.t);

  static const List<_ShardSpec> _shards = [
    _ShardSpec(angleDeg: -90, speed: 1.08, size: 10, color: AppTheme.primary, spin: 1.4),
    _ShardSpec(angleDeg: -58, speed: 0.92, size: 8, color: AppTheme.textPrimary, spin: -1.6),
    _ShardSpec(angleDeg: -32, speed: 1.15, size: 11, color: AppTheme.primary, spin: 1.8),
    _ShardSpec(angleDeg: 0, speed: 0.95, size: 9, color: AppTheme.streak, spin: -1.2),
    _ShardSpec(angleDeg: 28, speed: 1.12, size: 10, color: AppTheme.primary, spin: 1.5),
    _ShardSpec(angleDeg: 62, speed: 0.88, size: 7.5, color: AppTheme.textPrimary, spin: -2.0),
    _ShardSpec(angleDeg: 90, speed: 1.05, size: 10, color: AppTheme.primary, spin: 1.3),
    _ShardSpec(angleDeg: 122, speed: 0.90, size: 8, color: AppTheme.streak, spin: -1.5),
    _ShardSpec(angleDeg: 150, speed: 1.16, size: 11, color: AppTheme.primary, spin: 1.9),
    _ShardSpec(angleDeg: 180, speed: 0.94, size: 8.5, color: AppTheme.textPrimary, spin: -1.3),
    _ShardSpec(angleDeg: -148, speed: 1.10, size: 10, color: AppTheme.primary, spin: 1.6),
    _ShardSpec(angleDeg: -118, speed: 0.88, size: 7.5, color: AppTheme.streak, spin: -1.7),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = math.min(size.width, size.height) * 0.56;

    // 1. Core electric mint bloom flash (fast attack, velvet decay)
    final flashIn = _interval(t, 0.0, 0.09);
    final flashOut = _easeOutCubic(_interval(t, 0.09, 0.72));
    final flashOpacity = (flashIn * (1.0 - flashOut)) * 0.28;
    if (flashOpacity > 0.002) {
      final bloomRadius = maxR * (0.65 + 0.55 * flashOut);
      canvas.drawCircle(
        center,
        bloomRadius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              AppTheme.primary.withValues(alpha: flashOpacity),
              AppTheme.primary.withValues(alpha: flashOpacity * 0.35),
              AppTheme.primary.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.45, 1.0],
          ).createShader(Rect.fromCircle(center: center, radius: bloomRadius)),
      );
    }

    // 2. Primary sharp shockwave ring
    final ring1 = _easeOutExpo(_interval(t, 0.02, 0.56));
    final ring1Opacity = (1.0 - _interval(t, 0.14, 0.62)).clamp(0.0, 1.0);
    if (ring1 > 0 && ring1Opacity > 0.005) {
      canvas.drawCircle(
        center,
        maxR * (0.14 + 0.96 * ring1),
        Paint()
          ..color = AppTheme.primary.withValues(alpha: ring1Opacity * 0.88)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2 * (1.0 - ring1 * 0.7),
      );
    }

    // 3. Delayed secondary hairline echo ring (warm amber hint)
    final ring2 = _easeOutExpo(_interval(t, 0.10, 0.70));
    final ring2Opacity = (1.0 - _interval(t, 0.24, 0.72)).clamp(0.0, 1.0);
    if (ring2 > 0 && ring2Opacity > 0.005) {
      canvas.drawCircle(
        center,
        maxR * (0.18 + 0.82 * ring2),
        Paint()
          ..color = AppTheme.streak.withValues(alpha: ring2Opacity * 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }

    // 4. 24 precision radial chronograph dial ticks igniting outward
    const int tickCount = 24;
    final tickProgress = _easeOutCubic(_interval(t, 0.04, 0.62));
    final tickFade = 1.0 - _interval(t, 0.36, 0.80);
    if (tickFade > 0.005) {
      for (int i = 0; i < tickCount; i++) {
        final angle = (i * (2 * math.pi / tickCount)) - math.pi / 2;
        final isMajor = i % 6 == 0;
        final inner = maxR * (0.34 + 0.32 * tickProgress);
        final length = (isMajor ? 16.0 : 9.0) * (1.0 - tickProgress * 0.3);
        final p0 = Offset(
          center.dx + math.cos(angle) * inner,
          center.dy + math.sin(angle) * inner,
        );
        final p1 = Offset(
          center.dx + math.cos(angle) * (inner + length),
          center.dy + math.sin(angle) * (inner + length),
        );
        canvas.drawLine(
          p0,
          p1,
          Paint()
            ..color = (isMajor ? AppTheme.textPrimary : AppTheme.primary)
                .withValues(alpha: tickFade * (isMajor ? 0.9 : 0.65))
            ..strokeWidth = isMajor ? 2.2 : 1.3
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    // 5. 12 chamfered "corner-cut" geometric shards bursting radially
    final shardP = _easeOutExpo(_interval(t, 0.05, 0.82));
    final shardFade = 1.0 - _interval(t, 0.44, 0.90);
    if (shardFade > 0.005) {
      for (final shard in _shards) {
        final rad = shard.angleDeg * math.pi / 180;
        final dist = maxR * (0.16 + 0.88 * shard.speed * shardP);
        final pos = Offset(
          center.dx + math.cos(rad) * dist,
          center.dy + math.sin(rad) * dist,
        );
        final scale = 1.0 - shardP * 0.45;
        final s = shard.size * scale;

        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        canvas.rotate(rad + shard.spin * shardP * 1.4);

        final path = Path()
          ..moveTo(s, 0)
          ..lineTo(-s * 0.6, -s * 0.55)
          ..lineTo(-s * 0.2, s * 0.55)
          ..close();

        canvas.drawPath(
          path,
          Paint()..color = shard.color.withValues(alpha: shardFade * 0.92),
        );
        canvas.restore();
      }
    }

    // 6. Snapping apex corner reticles locking in around the readout
    final lockIn = _easeOutCubic(_interval(t, 0.0, 0.22));
    final lockFade = 1.0 - _interval(t, 0.58, 0.98);
    if (lockFade > 0.005) {
      final inset = 8.0 + (1.0 - lockIn) * -12.0;
      _drawCornerBrackets(
        canvas,
        size,
        inset: inset.clamp(0.0, 24.0),
        arm: 24,
        color: AppTheme.primary.withValues(alpha: lockFade * 0.85),
        strokeWidth: 2.2,
      );
    }

    // 7. Crisp horizontal apex sheen wiping across the center line
    final sheen = _interval(t, 0.08, 0.58);
    final sheenFade = math.sin(sheen * math.pi);
    if (sheen > 0 && sheen < 1 && sheenFade > 0.01) {
      final halfW = size.width * 0.46 * _easeOutCubic(sheen);
      canvas.drawLine(
        Offset(center.dx - halfW, center.dy - 1),
        Offset(center.dx + halfW, center.dy - 1),
        Paint()
          ..shader = LinearGradient(
            colors: [
              AppTheme.primary.withValues(alpha: 0.0),
              AppTheme.primary.withValues(alpha: sheenFade * 0.65),
              AppTheme.textPrimary.withValues(alpha: sheenFade * 0.85),
              AppTheme.primary.withValues(alpha: sheenFade * 0.65),
              AppTheme.primary.withValues(alpha: 0.0),
            ],
          ).createShader(
            Rect.fromCenter(center: center, width: halfW * 2, height: 4),
          )
          ..strokeWidth = 1.6,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PbSinglePainter oldDelegate) =>
      oldDelegate.t != t;
}

class _ShardSpec {
  final double angleDeg;
  final double speed;
  final double size;
  final Color color;
  final double spin;

  const _ShardSpec({
    required this.angleDeg,
    required this.speed,
    required this.size,
    required this.color,
    required this.spin,
  });
}

/// PB Ao5 animation: Dual concentric momentum rings (mint + amber) + reticles.
class _PbAo5Painter extends CustomPainter {
  final double t;

  const _PbAo5Painter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = math.min(size.width, size.height) * 0.48;

    // Soft radial mint glow
    final glowFade = math.sin(_interval(t, 0.0, 0.72) * math.pi) * 0.16;
    if (glowFade > 0.004) {
      canvas.drawCircle(
        center,
        maxR * 0.82,
        Paint()
          ..shader = RadialGradient(
            colors: [
              AppTheme.primary.withValues(alpha: glowFade),
              AppTheme.primary.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: maxR * 0.82)),
      );
    }

    // Inner mint ring
    final r1 = _easeOutExpo(_interval(t, 0.0, 0.66));
    final o1 = 1.0 - _interval(t, 0.22, 0.72);
    if (r1 > 0 && o1 > 0.005) {
      canvas.drawCircle(
        center,
        maxR * (0.20 + 0.72 * r1),
        Paint()
          ..color = AppTheme.primary.withValues(alpha: o1 * 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4 * (1.0 - r1 * 0.5),
      );
    }

    // Outer amber momentum ring
    final r2 = _easeOutExpo(_interval(t, 0.12, 0.86));
    final o2 = 1.0 - _interval(t, 0.34, 0.90);
    if (r2 > 0 && o2 > 0.005) {
      canvas.drawCircle(
        center,
        maxR * (0.24 + 0.76 * r2),
        Paint()
          ..color = AppTheme.streak.withValues(alpha: o2 * 0.48)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    // Subtle corner lock-in
    final lockFade = 1.0 - _interval(t, 0.48, 0.94);
    if (lockFade > 0.005) {
      _drawCornerBrackets(
        canvas,
        size,
        inset: 10,
        arm: 18,
        color: AppTheme.primary.withValues(alpha: lockFade * 0.6),
        strokeWidth: 1.8,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PbAo5Painter oldDelegate) => oldDelegate.t != t;
}

/// PB Ao12 animation: Restrained horizontal horizon sweep representing mastery.
class _PbAo12Painter extends CustomPainter {
  final double t;

  const _PbAo12Painter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final expand = _easeOutCubic(_interval(t, 0.0, 0.45));
    final fade = 1.0 - _interval(t, 0.48, 0.96);
    if (fade <= 0.005) {
      return;
    }

    final halfW = size.width * 0.46 * expand;
    final y = center.dy;

    // Subtle vertical wash band
    final bandHeight = 44.0 * fade;
    canvas.drawRect(
      Rect.fromCenter(center: center, width: halfW * 2, height: bandHeight),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppTheme.primary.withValues(alpha: 0.0),
            AppTheme.primary.withValues(alpha: fade * 0.12),
            AppTheme.primary.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCenter(center: center, width: halfW * 2, height: bandHeight),
        ),
    );

    // Crisp horizontal rule
    canvas.drawLine(
      Offset(center.dx - halfW, y),
      Offset(center.dx + halfW, y),
      Paint()
        ..color = AppTheme.primary.withValues(alpha: fade * 0.65)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _PbAo12Painter oldDelegate) => oldDelegate.t != t;
}

void _drawCornerBrackets(
  Canvas canvas,
  Size size, {
  required double inset,
  required double arm,
  required Color color,
  required double strokeWidth,
}) {
  const double radius = 8;
  final paint = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = strokeWidth
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  final l = inset;
  final t = inset;
  final r = size.width - inset;
  final b = size.height - inset;

  final path = Path()
    ..moveTo(l, t + arm)
    ..lineTo(l, t + radius)
    ..quadraticBezierTo(l, t, l + radius, t)
    ..lineTo(l + arm, t)
    ..moveTo(r - arm, t)
    ..lineTo(r - radius, t)
    ..quadraticBezierTo(r, t, r, t + radius)
    ..lineTo(r, t + arm)
    ..moveTo(l, b - arm)
    ..lineTo(l, b - radius)
    ..quadraticBezierTo(l, b, l + radius, b)
    ..lineTo(l + arm, b)
    ..moveTo(r - arm, b)
    ..lineTo(r - radius, b)
    ..quadraticBezierTo(r, b, r, b - radius)
    ..lineTo(r, b - arm);

  canvas.drawPath(path, paint);
}
