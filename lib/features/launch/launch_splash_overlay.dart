import 'dart:async';
import 'dart:math' as math;

import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/features/home/widgets/self_solving_cube.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Exposes whether the app launch splash overlay is currently covering the tree.
///
/// Screens underneath (e.g. `HomeScreen`) wait until launch completes before
/// showing secondary overlays such as the daily streak ignition splash.
class LaunchSplashScope extends InheritedWidget {
  final bool isActive;

  const LaunchSplashScope({
    super.key,
    required this.isActive,
    required super.child,
  });

  static bool isActiveOf(BuildContext context, {bool listen = true}) {
    final scope = listen
        ? context.dependOnInheritedWidgetOfExactType<LaunchSplashScope>()
        : context.getInheritedWidgetOfExactType<LaunchSplashScope>();
    return scope?.isActive ?? false;
  }

  @override
  bool updateShouldNotify(covariant LaunchSplashScope oldWidget) =>
      oldWidget.isActive != isActive;
}

/// Mounts [child] immediately underneath while playing [LaunchSplashOverlay]
/// once on cold app launch, so Drift streams and assets warm up in parallel.
class LaunchSplashGate extends StatefulWidget {
  final Widget child;
  final bool enabled;

  const LaunchSplashGate({
    super.key,
    required this.child,
    this.enabled = true,
  });

  @override
  State<LaunchSplashGate> createState() => _LaunchSplashGateState();
}

class _LaunchSplashGateState extends State<LaunchSplashGate> {
  late bool _showingSplash;

  @override
  void initState() {
    super.initState();
    _showingSplash = widget.enabled;
  }

  void _finishSplash() {
    if (!mounted || !_showingSplash) {
      return;
    }
    setState(() => _showingSplash = false);
  }

  @override
  Widget build(BuildContext context) {
    return LaunchSplashScope(
      isActive: _showingSplash,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          if (_showingSplash)
            Positioned.fill(
              child: LaunchSplashOverlay(onFinished: _finishSplash),
            ),
        ],
      ),
    );
  }
}

/// Playful, tactile 3-second launch splash built around speedcubing's most
/// iconic trigger: **"You Are" + `R U R' U'` ("Sexy Move")**.
///
/// Motion reasoning:
/// - **0.00–0.12 (`0–360 ms`):** Horizontal laser slash + `"You Are"` clip-rise
///   with `easeOutBack` bounce while the 3D cube enters 4 moves away from solved.
/// - **0.12–0.72 (`360–2160 ms`, `450 ms`/move):** Readable `R`, `U`, `R'`, `U'`
///   sequence using [magneticQuarterTurnCurve] (anticipation dip `-4°` → snappy
///   overshoot `~99°` → damped spring settle `90°`), paired with coupled whole-cube
///   wrist recoil, sequential glowing notation pills, and `selectionClick` ticks.
/// - **0.72–0.88 (`2160–2640 ms`):** Final `U'` locks the cube **solved**, firing
///   a light haptic pop, dual mint/amber shockwaves, 12 corner-cut shards, corner
///   reticle brackets, metallic sheen, and subtle `CornerCut.` mark.
/// - **0.88–1.00 (`2640–3000 ms`):** Smooth scale-lift dissolve straight into
///   the live `HomeScreen` mounted beneath.
class LaunchSplashOverlay extends StatefulWidget {
  final VoidCallback onFinished;
  final bool enableHaptics;

  static const Duration totalDuration = Duration(milliseconds: 3000);

  const LaunchSplashOverlay({
    super.key,
    required this.onFinished,
    this.enableHaptics = true,
  });

  @override
  State<LaunchSplashOverlay> createState() => _LaunchSplashOverlayState();
}

class _LaunchSplashOverlayState extends State<LaunchSplashOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;
  bool _dismissing = false;
  int _lastHapticStep = -1;
  bool _lockHapticFired = false;

  static const List<String> _moveLabels = ['R', 'U', "R'", "U'"];
  static const double _seqStart = 0.12;
  static const double _seqEnd = 0.72;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: LaunchSplashOverlay.totalDuration,
    )..addListener(_onTick);
  }

  void _onTick() {
    if (!widget.enableHaptics) {
      return;
    }
    final t = _controller.value;
    if (t >= _seqStart && t < _seqEnd) {
      final seqP = (t - _seqStart) / (_seqEnd - _seqStart);
      final step = (seqP * 4).floor().clamp(0, 3);
      if (step > _lastHapticStep) {
        _lastHapticStep = step;
        unawaited(HapticFeedback.selectionClick().catchError((_) {}));
      }
    } else if (!_lockHapticFired && t >= _seqEnd) {
      _lockHapticFired = true;
      unawaited(HapticFeedback.lightImpact().catchError((_) {}));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) {
      return;
    }
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
      return;
    }
    _controller.forward().whenComplete(_finish);
  }

  void _finish() {
    if (_dismissing || !mounted) {
      return;
    }
    _dismissing = true;
    widget.onFinished();
  }

  void _handleTap() {
    if (_controller.value >= 0.085) {
      _controller.stop();
      _finish();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTick);
    _controller.dispose();
    super.dispose();
  }

  /// Coupled rigid-body recoil tilt + vertical kick matching each finger trick
  /// so the cube feels flicked by real wrists instead of clamped in a vice.
  (double tiltRad, double offsetY, double scaleBoost) _wristRecoil(double seqP) {
    if (seqP <= 0.0 || seqP >= 1.0) {
      return (0.0, 0.0, 1.0);
    }
    final scaled = seqP * 4.0;
    final idx = scaled.floor().clamp(0, 3);
    final localT = (scaled - idx).clamp(0.0, 1.0);
    // Single damped pulse peaking ~35% into each move and relaxing back to 0.
    final env = math.sin(localT * math.pi) * (1.0 - localT * 0.35);

    return switch (idx) {
      // R (lift right face up): slight CCW lean + crisp upward kick.
      0 => (-0.060 * env, -6.5 * env, 1.0 + 0.045 * env),
      // U (sweep top face left): subtle CW counter-torque + tight lift.
      1 => (0.048 * env, -4.5 * env, 1.0 + 0.036 * env),
      // R' (pull right face down): slight CW dip + downward recoil.
      2 => (0.060 * env, 6.0 * env, 1.0 + 0.045 * env),
      // U' (snap top face right -> solved): crisp final torque settle.
      _ => (-0.052 * env, -5.0 * env, 1.0 + 0.050 * env),
    };
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      return const ColoredBox(color: AppTheme.bg);
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;

        // Beat timings across the 3.0 s sequence
        final beamT = _interval(t, 0.0, 0.14);
        final headerRaw = _interval(t, 0.0, 0.13);
        final headerBounce = Curves.easeOutBack.transform(headerRaw);
        final headerOpacity = _interval(t, 0.0, 0.09);
        final cubeEnter = Curves.easeOutBack.transform(_interval(t, 0.02, 0.14));
        final cubeOpacity = _interval(t, 0.02, 0.10);
        final seqP = _interval(t, _seqStart, _seqEnd);
        final isLocked = t >= _seqEnd;
        final lockT = _interval(t, _seqEnd, 0.92);
        final sheenT = _interval(t, _seqEnd, 0.87);
        final brandT = _easeOutExpo(_interval(t, 0.72, 0.86));
        final ringSweep = _easeOutCubic(_interval(t, 0.02, 0.72));
        final skipOpacity =
            _interval(t, 0.09, 0.18) * (1.0 - _interval(t, 0.83, 0.90));
        final exitT = _easeInOutQuart(_interval(t, 0.88, 1.0));
        final overlayOpacity = (1.0 - exitT).clamp(0.0, 1.0);
        final overlayScale = 1.0 + exitT * 0.055;

        // Celebratory elastic pop when the final U' locks the cube solved
        final lockPop = lockT > 0.0 && lockT < 0.50
            ? 1.0 + 0.11 * math.sin((lockT / 0.50) * math.pi)
            : 1.0;

        // Coupled whole-cube wrist recoil during R U R' U'
        final (recoilTilt, recoilY, recoilScale) = _wristRecoil(seqP);

        // Current active move slot (0..3), or -1 before start
        final activeIdx = t < _seqStart
            ? -1
            : (isLocked ? 4 : (seqP * 4.0).floor().clamp(0, 3));

        return IgnorePointer(
          ignoring: exitT > 0.05,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _handleTap,
            child: Opacity(
              opacity: overlayOpacity,
              child: Transform.scale(
                scale: overlayScale,
                child: Material(
                  color: AppTheme.bg,
                  child: RepaintBoundary(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Subtle atmospheric arena mist + faint dot-grid texture
                        CustomPaint(
                          painter: _SexyArenaPainter(
                            t: t,
                            ringSweep: ringSweep,
                            isLocked: isLocked,
                          ),
                        ),

                        SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppTheme.screenPadding,
                            ),
                            child: Column(
                              children: [
                                const Spacer(flex: 5),

                                // Headline punchline setup: "You Are"
                                ClipRect(
                                  child: Transform.translate(
                                    offset: Offset(0, (1.0 - headerBounce) * 34.0),
                                    child: Opacity(
                                      opacity: headerOpacity.clamp(0.0, 1.0),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          'You Are',
                                          maxLines: 1,
                                          style: AppTheme.titleStyle.copyWith(
                                            fontSize: 38,
                                            height: 1.08,
                                            letterSpacing:
                                                -0.8 + (1.0 - headerRaw) * 3.0,
                                            color: AppTheme.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppTheme.space4),
                                // Delicate mint underline rule beneath "You Are"
                                AnimatedContainer(
                                  duration: Duration.zero,
                                  width: 44.0 * headerRaw,
                                  height: 2,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    gradient: LinearGradient(
                                      colors: [
                                        AppTheme.primary.withValues(alpha: 0.0),
                                        AppTheme.primary,
                                        AppTheme.streak,
                                        AppTheme.streak.withValues(alpha: 0.0),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppTheme.space16),

                                // Centerpiece: 3D cube performing R U R' U' with magnetic bounce + recoil
                                SizedBox(
                                  width: 192,
                                  height: 192,
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    alignment: Alignment.center,
                                    children: [
                                      Positioned.fill(
                                        child: CustomPaint(
                                          painter: _CubeBurstPainter(
                                            beamT: beamT,
                                            lockT: lockT,
                                            screenWidth:
                                                MediaQuery.sizeOf(context).width,
                                          ),
                                        ),
                                      ),
                                      Transform.translate(
                                        offset: Offset(0, recoilY),
                                        child: Transform.rotate(
                                          angle: recoilTilt,
                                          child: Transform.scale(
                                            scale: (0.76 + cubeEnter * 0.24) *
                                                recoilScale *
                                                lockPop,
                                            child: Stack(
                                              alignment: Alignment.center,
                                              children: [
                                                CustomPaint(
                                                  size: const Size.square(192),
                                                  painter: _CubeDialPainter(
                                                    ringSweep: ringSweep,
                                                    lockT: lockT,
                                                    isLocked: isLocked,
                                                    activeIdx: activeIdx,
                                                  ),
                                                ),
                                                Opacity(
                                                  opacity:
                                                      cubeOpacity.clamp(0.0, 1.0),
                                                  child: SizedBox(
                                                    width: 148,
                                                    height: 148,
                                                    child: Stack(
                                                      alignment: Alignment.center,
                                                      children: [
                                                        SexyMoveCubeMark(
                                                          size: 148,
                                                          progress: seqP,
                                                        ),
                                                        if (sheenT > 0.0 &&
                                                            sheenT < 1.0)
                                                          Positioned.fill(
                                                            child:
                                                                MetallicSheenOverlay(
                                                              progress: sheenT,
                                                              borderRadius: 30,
                                                            ),
                                                          ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: AppTheme.space24),

                                // Live synced R U R' U' notation strip with spring bounce pills
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      // Connecting trigger beam sweeping left -> right
                                      Positioned(
                                        left: 24,
                                        right: 24,
                                        child: SizedBox(
                                          height: 2,
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              color: AppTheme.borderStrong
                                                  .withValues(alpha: 0.45),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Align(
                                              alignment: Alignment.centerLeft,
                                              child: FractionallySizedBox(
                                                widthFactor:
                                                    seqP.clamp(0.0, 1.0),
                                                child: Container(
                                                  decoration: BoxDecoration(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            999),
                                                    gradient:
                                                        const LinearGradient(
                                                      colors: [
                                                        AppTheme.primary,
                                                        AppTheme.streak,
                                                        AppTheme.primary,
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          for (int i = 0;
                                              i < _moveLabels.length;
                                              i++) ...[
                                            if (i > 0)
                                              const SizedBox(
                                                width: AppTheme.space12,
                                              ),
                                            _SexyMovePill(
                                              label: _moveLabels[i],
                                              isRightMove: i.isEven,
                                              isActive: activeIdx == i,
                                              isDone: isLocked || i < activeIdx,
                                              // Progress within this specific move slot (0..1)
                                              slotT: t < _seqStart
                                                  ? 0.0
                                                  : ((seqP * 4.0) - i)
                                                      .clamp(0.0, 1.0),
                                              isLocked: isLocked,
                                              lockT: lockT,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: AppTheme.space24),

                                // Subtle CornerCut. brand mark fading in on solved lock
                                Opacity(
                                  opacity: brandT.clamp(0.0, 1.0),
                                  child: Transform.translate(
                                    offset: Offset(0, (1.0 - brandT) * 14.0),
                                    child: Text.rich(
                                      TextSpan(
                                        style: AppTheme.titleStyle.copyWith(
                                          fontSize: 18,
                                          letterSpacing: -0.3,
                                        ),
                                        children: const [
                                          TextSpan(
                                            text: 'CornerCut',
                                            style: TextStyle(
                                              color: AppTheme.textMuted,
                                            ),
                                          ),
                                          TextSpan(
                                            text: '.',
                                            style: TextStyle(
                                              color: AppTheme.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                      maxLines: 1,
                                    ),
                                  ),
                                ),
                                const Spacer(flex: 6),

                                // Quiet skip hint
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppTheme.space24,
                                  ),
                                  child: Opacity(
                                    opacity:
                                        (skipOpacity * 0.58).clamp(0.0, 1.0),
                                    child: Text(
                                      'TAP TO SKIP',
                                      style: AppTheme.monoDeltaStyle.copyWith(
                                        fontSize: 10,
                                        letterSpacing: 1.8,
                                        color: AppTheme.textTertiary,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Tactile bouncy notation tile for one step of `R U R' U'`.
/// `R`/`R'` light electric mint; `U`/`U'` light molten amber-orange;
/// all four lock bright electric mint together on completion.
class _SexyMovePill extends StatelessWidget {
  final String label;
  final bool isRightMove;
  final bool isActive;
  final bool isDone;
  final double slotT;
  final bool isLocked;
  final double lockT;

  const _SexyMovePill({
    required this.label,
    required this.isRightMove,
    required this.isActive,
    required this.isDone,
    required this.slotT,
    required this.isLocked,
    required this.lockT,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isRightMove ? AppTheme.primary : AppTheme.streak;
    final popScale = isActive
        ? 1.0 + 0.22 * math.sin((slotT.clamp(0.0, 0.72) / 0.72) * math.pi)
        : (isLocked && lockT < 0.35
            ? 1.0 + 0.12 * math.sin((lockT / 0.35) * math.pi)
            : 1.0);
    final liftY = isActive
        ? -6.0 * math.sin((slotT.clamp(0.0, 0.85) / 0.85) * math.pi)
        : 0.0;

    final Color bgColor;
    final Color borderColor;
    final Color textColor;
    if (isLocked) {
      bgColor = AppTheme.mintWash;
      borderColor = AppTheme.primary;
      textColor = AppTheme.primary;
    } else if (isActive) {
      bgColor = isRightMove ? AppTheme.mintWash : AppTheme.amberWash;
      borderColor = accent;
      textColor = accent;
    } else if (isDone) {
      bgColor = AppTheme.surfaceRaised;
      borderColor = accent.withValues(alpha: 0.58);
      textColor = AppTheme.textPrimary;
    } else {
      bgColor = AppTheme.surface;
      borderColor = AppTheme.borderStrong;
      textColor = AppTheme.textTertiary;
    }

    return Transform.translate(
      offset: Offset(0, liftY),
      child: Transform.scale(
        scale: popScale,
        child: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: borderColor,
              width: isActive || isLocked ? 1.8 : 1.1,
            ),
            boxShadow: (isActive || isLocked)
                ? [
                    BoxShadow(
                      color: (isLocked ? AppTheme.primary : accent)
                          .withValues(alpha: isLocked ? 0.32 : 0.38),
                      blurRadius: 16,
                      spreadRadius: 0.5,
                    ),
                  ]
                : const [],
          ),
          child: Center(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: AppTheme.monoBodyStyle.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                height: 1.0,
                // Tighten monospace prime mark spacing so R' / U' sit visually centered.
                letterSpacing: label.endsWith("'") ? -3.0 : 0.0,
                color: textColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

double _interval(double t, double start, double end) {
  if (t <= start) return 0.0;
  if (t >= end) return 1.0;
  return (t - start) / (end - start);
}

double _easeOutCubic(double x) {
  final inv = 1.0 - x;
  return 1.0 - inv * inv * inv;
}

double _easeOutExpo(double x) =>
    x >= 1.0 ? 1.0 : 1.0 - math.pow(2.0, -10.0 * x).toDouble();

double _easeInOutQuart(double x) {
  if (x < 0.5) {
    return 8.0 * x * x * x * x;
  }
  final inv = -2.0 * x + 2.0;
  return 1.0 - (inv * inv * inv * inv) / 2.0;
}

/// Full-bleed atmospheric backdrop painter matching CornerCut's dark arena.
class _SexyArenaPainter extends CustomPainter {
  final double t;
  final double ringSweep;
  final bool isLocked;

  const _SexyArenaPainter({
    required this.t,
    required this.ringSweep,
    required this.isLocked,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.45);

    // Upper-center electric mint glow waking gently with the sequence
    final mistAlpha = (0.04 + 0.08 * ringSweep + (isLocked ? 0.04 : 0.0))
        .clamp(0.0, 0.16);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0.0, -0.18),
          radius: 0.90,
          colors: [
            AppTheme.primary.withValues(alpha: mistAlpha),
            AppTheme.primary.withValues(alpha: mistAlpha * 0.18),
            AppTheme.bg.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.50, 1.0],
        ).createShader(Offset.zero & size),
    );

    // Subtle molten amber-orange warmth echoing U / U' energy from lower right
    final amberAlpha = (_interval(t, 0.25, 0.72) * 0.075).clamp(0.0, 0.09);
    if (amberAlpha > 0.002) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(0.76, 0.80),
            radius: 0.88,
            colors: [
              AppTheme.streak.withValues(alpha: amberAlpha),
              AppTheme.bg.withValues(alpha: 0.0),
            ],
          ).createShader(Offset.zero & size),
      );
    }

    // Whisper-fine optical dot matrix around center
    final dotAlpha = (0.05 * ringSweep * (1.0 - _interval(t, 0.84, 1.0)))
        .clamp(0.0, 0.06);
    if (dotAlpha > 0.004) {
      final dotPaint = Paint()
        ..color = AppTheme.textPrimary.withValues(alpha: dotAlpha);
      const double step = 32.0;
      for (double y = center.dy - 192; y <= center.dy + 192; y += step) {
        for (double x = center.dx - 160; x <= center.dx + 160; x += step) {
          if ((Offset(x, y) - center).distance < 178) {
            canvas.drawCircle(Offset(x, y), 1.0, dotPaint);
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SexyArenaPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.ringSweep != ringSweep ||
      oldDelegate.isLocked != isLocked;
}

/// Anchored directly to the 3D cube center so laser slash, dual shockwaves,
/// radial bloom, and 12 corner-cut shards align on every aspect ratio.
class _CubeBurstPainter extends CustomPainter {
  final double beamT;
  final double lockT;
  final double screenWidth;

  const _CubeBurstPainter({
    required this.beamT,
    required this.lockT,
    required this.screenWidth,
  });

  static const List<_LaunchShard> _shards = [
    _LaunchShard(angleDeg: -90, speed: 1.08, size: 9, color: AppTheme.primary, spin: 1.4),
    _LaunchShard(angleDeg: -56, speed: 0.90, size: 7, color: AppTheme.textPrimary, spin: -1.6),
    _LaunchShard(angleDeg: -30, speed: 1.15, size: 10, color: AppTheme.primary, spin: 1.7),
    _LaunchShard(angleDeg: 2, speed: 0.92, size: 8, color: AppTheme.streak, spin: -1.2),
    _LaunchShard(angleDeg: 32, speed: 1.10, size: 9, color: AppTheme.primary, spin: 1.5),
    _LaunchShard(angleDeg: 64, speed: 0.86, size: 6.5, color: AppTheme.textPrimary, spin: -1.9),
    _LaunchShard(angleDeg: 90, speed: 1.04, size: 9, color: AppTheme.primary, spin: 1.3),
    _LaunchShard(angleDeg: 124, speed: 0.88, size: 7.5, color: AppTheme.streak, spin: -1.5),
    _LaunchShard(angleDeg: 152, speed: 1.14, size: 10, color: AppTheme.primary, spin: 1.8),
    _LaunchShard(angleDeg: 178, speed: 0.94, size: 7.5, color: AppTheme.textPrimary, spin: -1.3),
    _LaunchShard(angleDeg: -148, speed: 1.08, size: 9, color: AppTheme.primary, spin: 1.6),
    _LaunchShard(angleDeg: -116, speed: 0.86, size: 6.5, color: AppTheme.streak, spin: -1.7),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = (screenWidth * 0.56).clamp(160.0, 240.0);

    // Opening horizontal electric-mint laser slash
    if (beamT > 0.0 && beamT < 1.0) {
      final expand = _easeOutExpo(beamT);
      final fade = (1.0 - _interval(beamT, 0.36, 1.0)).clamp(0.0, 1.0);
      final halfW = screenWidth * 0.5 * expand;
      final beamRect = Rect.fromCenter(
        center: center,
        width: math.max(halfW * 2, 1),
        height: 4,
      );
      canvas.drawLine(
        Offset(center.dx - halfW, center.dy),
        Offset(center.dx + halfW, center.dy),
        Paint()
          ..shader = LinearGradient(
            colors: [
              AppTheme.primary.withValues(alpha: 0.0),
              AppTheme.primary.withValues(alpha: fade * 0.72),
              AppTheme.textPrimary.withValues(alpha: fade * 0.92),
              AppTheme.primary.withValues(alpha: fade * 0.72),
              AppTheme.primary.withValues(alpha: 0.0),
            ],
          ).createShader(beamRect)
          ..strokeWidth = 2.0 * fade + 0.6,
      );
    }

    // Solved lock impact burst when U' finishes
    if (lockT > 0.0) {
      final flashIn = _interval(lockT, 0.0, 0.14);
      final flashOut = _easeOutCubic(_interval(lockT, 0.14, 0.95));
      final bloomAlpha = (flashIn * (1.0 - flashOut)) * 0.28;
      if (bloomAlpha > 0.002) {
        final r = maxR * (0.45 + 0.58 * flashOut);
        canvas.drawCircle(
          center,
          r,
          Paint()
            ..shader = RadialGradient(
              colors: [
                AppTheme.primary.withValues(alpha: bloomAlpha),
                AppTheme.primary.withValues(alpha: bloomAlpha * 0.25),
                AppTheme.primary.withValues(alpha: 0.0),
              ],
            ).createShader(Rect.fromCircle(center: center, radius: r)),
        );
      }

      // Primary electric-mint shockwave
      final wave1 = _easeOutExpo(_interval(lockT, 0.0, 0.78));
      final wave1Alpha = (1.0 - _interval(lockT, 0.18, 0.88)).clamp(0.0, 1.0);
      if (wave1Alpha > 0.005) {
        canvas.drawCircle(
          center,
          62 + maxR * 0.85 * wave1,
          Paint()
            ..color = AppTheme.primary.withValues(alpha: wave1Alpha * 0.82)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.0 * (1.0 - wave1 * 0.65),
        );
      }

      // Delayed molten amber-orange echo ring
      final wave2 = _easeOutExpo(_interval(lockT, 0.14, 0.96));
      final wave2Alpha = (1.0 - _interval(lockT, 0.30, 1.0)).clamp(0.0, 1.0);
      if (wave2 > 0.0 && wave2Alpha > 0.005) {
        canvas.drawCircle(
          center,
          54 + maxR * 0.76 * wave2,
          Paint()
            ..color = AppTheme.streak.withValues(alpha: wave2Alpha * 0.48)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      }

      // 12 chamfered corner-cut shards
      final shardP = _easeOutExpo(_interval(lockT, 0.02, 0.96));
      final shardFade = (1.0 - _interval(lockT, 0.44, 1.0)).clamp(0.0, 1.0);
      if (shardFade > 0.005) {
        for (final shard in _shards) {
          final rad = shard.angleDeg * math.pi / 180.0;
          final dist = maxR * (0.28 + 0.72 * shard.speed * shardP);
          final pos = Offset(
            center.dx + math.cos(rad) * dist,
            center.dy + math.sin(rad) * dist,
          );
          final s = shard.size * (1.0 - shardP * 0.45);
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
            Paint()..color = shard.color.withValues(alpha: shardFade * 0.90),
          );
          canvas.restore();
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CubeBurstPainter oldDelegate) =>
      oldDelegate.beamT != beamT ||
      oldDelegate.lockT != lockT ||
      oldDelegate.screenWidth != screenWidth;
}

/// 4-quadrant chronograph dial ring synchronized to the 4 moves of `R U R' U'`,
/// locking bright electric mint with corner reticles on completion.
class _CubeDialPainter extends CustomPainter {
  final double ringSweep;
  final double lockT;
  final bool isLocked;
  final int activeIdx;

  const _CubeDialPainter({
    required this.ringSweep,
    required this.lockT,
    required this.isLocked,
    required this.activeIdx,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.47;

    // 4 segmented quarter arcs — one per move (R / U / R' / U')
    const double gapRad = 0.14;
    const double segSweep = (math.pi / 2) - gapRad;
    for (int q = 0; q < 4; q++) {
      final start = -math.pi / 2 + q * (math.pi / 2) + gapRad / 2;
      final isRight = q.isEven;
      final color = isLocked
          ? AppTheme.primary
          : (q == activeIdx
              ? (isRight ? AppTheme.primary : AppTheme.streak)
              : (q < activeIdx
                  ? (isRight ? AppTheme.primary : AppTheme.streak)
                      .withValues(alpha: 0.62)
                  : AppTheme.borderStrong.withValues(alpha: 0.55)));
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        segSweep,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = (q == activeIdx || isLocked) ? 2.6 : 1.5
          ..strokeCap = StrokeCap.round,
      );
    }

    // Subtle sweeping inner calibration ticks
    const int tickCount = 24;
    final visibleTicks = (tickCount * ringSweep).round();
    for (int i = 0; i < visibleTicks; i++) {
      final angle = -math.pi / 2 + i * (2 * math.pi / tickCount);
      final inner = radius - 8.5;
      final outer = radius - 5.5;
      canvas.drawLine(
        Offset(
          center.dx + math.cos(angle) * inner,
          center.dy + math.sin(angle) * inner,
        ),
        Offset(
          center.dx + math.cos(angle) * outer,
          center.dy + math.sin(angle) * outer,
        ),
        Paint()
          ..color = (isLocked ? AppTheme.primary : AppTheme.textMuted)
              .withValues(alpha: isLocked ? 0.5 : 0.25)
          ..strokeWidth = 1.1
          ..strokeCap = StrokeCap.round,
      );
    }

    // Corner reticle brackets snapping sharply inward on solved lock
    if (lockT > 0.0) {
      final lockIn = _easeOutExpo(_interval(lockT, 0.0, 0.36));
      final inset = 14.0 - (1.0 - lockIn) * 14.0;
      final l = inset;
      final top = inset;
      final r = size.width - inset;
      final b = size.height - inset;
      const double arm = 20.0;
      const double cornerR = 6.0;

      final paint = Paint()
        ..color = AppTheme.primary.withValues(alpha: (0.88 * lockIn).clamp(0.0, 1.0))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final path = Path()
        ..moveTo(l, top + arm)
        ..lineTo(l, top + cornerR)
        ..quadraticBezierTo(l, top, l + cornerR, top)
        ..lineTo(l + arm, top)
        ..moveTo(r - arm, top)
        ..lineTo(r - cornerR, top)
        ..quadraticBezierTo(r, top, r, top + cornerR)
        ..lineTo(r, top + arm)
        ..moveTo(l, b - arm)
        ..lineTo(l, b - cornerR)
        ..quadraticBezierTo(l, b, l + cornerR, b)
        ..lineTo(l + arm, b)
        ..moveTo(r - arm, b)
        ..lineTo(r - cornerR, b)
        ..quadraticBezierTo(r, b, r, b - cornerR)
        ..lineTo(r, b - arm);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CubeDialPainter oldDelegate) =>
      oldDelegate.ringSweep != ringSweep ||
      oldDelegate.lockT != lockT ||
      oldDelegate.isLocked != isLocked ||
      oldDelegate.activeIdx != activeIdx;
}

class _LaunchShard {
  final double angleDeg;
  final double speed;
  final double size;
  final Color color;
  final double spin;

  const _LaunchShard({
    required this.angleDeg,
    required this.speed,
    required this.size,
    required this.color,
    required this.spin,
  });
}
