import 'dart:async';
import 'dart:math' as math;

import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/widgets/streak_flame.dart';
import 'package:material_ui/material_ui.dart';

/// Formats [dt] into a local calendar key (`YYYY-MM-DD`).
String localDateKey(DateTime dt) {
  final l = dt.toLocal();
  final y = l.year.toString().padLeft(4, '0');
  final m = l.month.toString().padLeft(2, '0');
  final d = l.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Returns true once per local day when a solve extends or lights the streak.
bool shouldCelebrateStreak({
  required int streakDays,
  required int todaySolves,
  required String todayKey,
  required String? lastCelebratedDate,
  required int lastCelebratedCount,
}) {
  if (streakDays <= 0 || todaySolves <= 0) {
    return false;
  }
  if (lastCelebratedDate == todayKey && lastCelebratedCount >= streakDays) {
    return false;
  }
  return true;
}

/// Full-screen daily streak ignition overlay shown once per calendar day when
/// the user's streak increments. Plays `~1.8 s`, tap anywhere to skip after
/// `350 ms`, and bypasses motion cleanly under reduced motion.
class StreakSplashOverlay extends StatefulWidget {
  final int streakDays;
  final VoidCallback onDismissed;

  const StreakSplashOverlay({
    super.key,
    required this.streakDays,
    required this.onDismissed,
  });

  @override
  State<StreakSplashOverlay> createState() => _StreakSplashOverlayState();
}

class _StreakSplashOverlayState extends State<StreakSplashOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _autoDismissTimer;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1850),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _controller.value = 0.72;
      _autoDismissTimer ??= Timer(const Duration(milliseconds: 1500), _dismiss);
    } else if (!_controller.isAnimating && _controller.value == 0.0) {
      _controller.forward().whenComplete(() {
        if (mounted) {
          _dismiss();
        }
      });
    }
  }

  void _dismiss() {
    if (_dismissing || !mounted) {
      return;
    }
    _dismissing = true;
    _autoDismissTimer?.cancel();
    widget.onDismissed();
  }

  void _handleTap() {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion || _controller.value >= 0.18) {
      _dismiss();
    }
  }

  @override
  void dispose() {
    _autoDismissTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  double _interval(double t, double a, double b) {
    if (t <= a) return 0.0;
    if (t >= b) return 1.0;
    return (t - a) / (b - a);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final previousCount = (widget.streakDays - 1).clamp(0, 99999);
    final litDays = widget.streakDays.clamp(1, 7);
    final subtitle = widget.streakDays <= 1
        ? 'First spark lit.'
        : 'Momentum holds.';

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _handleTap,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final bgIn = reduceMotion ? 1.0 : _interval(t, 0.0, 0.14);
          final outFade =
              reduceMotion ? 1.0 : 1.0 - _interval(t, 0.80, 1.0);
          final overlayOpacity = (bgIn * outFade).clamp(0.0, 1.0);
          final flameRise = reduceMotion
              ? 1.0
              : AppTheme.motionEaseOut.transform(_interval(t, 0.06, 0.36));
          final countRoll = reduceMotion
              ? 1.0
              : AppTheme.motionSnap.transform(_interval(t, 0.24, 0.50));
          final countSnapScale = reduceMotion
              ? 1.0
              : 0.90 +
                  0.14 *
                      math.sin(
                        _interval(t, 0.34, 0.58) * math.pi,
                      ) +
                  0.10 * _interval(t, 0.34, 0.58);
          final textIn = reduceMotion
              ? 1.0
              : AppTheme.motionEaseOut.transform(_interval(t, 0.34, 0.56));
          final stripIn = reduceMotion
              ? 1.0
              : AppTheme.motionEaseOut.transform(_interval(t, 0.44, 0.68));

          return Opacity(
            opacity: overlayOpacity,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, 0.18),
                  radius: 1.1,
                  colors: [
                    AppTheme.streak.withValues(alpha: 0.24 * flameRise),
                    AppTheme.amberWash.withValues(alpha: 0.92),
                    const Color(0xF50B0C0F),
                  ],
                  stops: const [0.0, 0.42, 0.92],
                ),
              ),
              child: SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppTheme.screenPadding),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Large living flame rising from ember bloom
                        Transform.translate(
                          offset: Offset(0, (1.0 - flameRise) * 44),
                          child: Transform.scale(
                            scale: 0.65 + flameRise * 0.35,
                            child: AnimatedStreakFlame(
                              size: 136,
                              streakDays: widget.streakDays,
                              showHalo: true,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppTheme.space12),

                        // Crisp odometer flip from previous -> new streak count
                        Transform.scale(
                          scale: countSnapScale.clamp(0.85, 1.12),
                          child: SizedBox(
                            height: 82,
                            child: ClipRect(
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  if (countRoll < 1.0 && widget.streakDays > 1)
                                    Transform.translate(
                                      offset: Offset(0, -countRoll * 72),
                                      child: Opacity(
                                        opacity:
                                            (1.0 - countRoll).clamp(0.0, 1.0),
                                        child: Text(
                                          '$previousCount',
                                          style:
                                              AppTheme.heroStatStyle.copyWith(
                                            fontSize: 72,
                                            height: 1.0,
                                            color: AppTheme.textMuted,
                                          ),
                                        ),
                                      ),
                                    ),
                                  Transform.translate(
                                    offset: Offset(0, (1.0 - countRoll) * 72),
                                    child: Opacity(
                                      opacity: countRoll.clamp(0.0, 1.0),
                                      child: Text(
                                        '${widget.streakDays}',
                                        style: AppTheme.heroStatStyle.copyWith(
                                          fontSize: 72,
                                          height: 1.0,
                                          color: AppTheme.textPrimary,
                                          shadows: [
                                            Shadow(
                                              color: AppTheme.streak
                                                  .withValues(alpha: 0.48),
                                              blurRadius: 24,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppTheme.space8),

                        Opacity(
                          opacity: textIn,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'DAY STREAK',
                                style: AppTheme.sectionLabelStyle.copyWith(
                                  fontSize: 13,
                                  letterSpacing: 2.2,
                                  color: AppTheme.streak,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                subtitle,
                                style: AppTheme.bodyStyle.copyWith(
                                  color: AppTheme.textMuted,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppTheme.space24),

                        // 7-day ignition strip showing momentum cadence
                        Opacity(
                          opacity: stripIn,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(7, (index) {
                              final isLit = index < litDays;
                              final isToday = index == litDays - 1;
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 5),
                                child: Container(
                                  width: isToday ? 14 : 10,
                                  height: isToday ? 14 : 10,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isToday
                                        ? AppTheme.inspection
                                        : (isLit
                                            ? AppTheme.streak
                                            : AppTheme.elevated),
                                    boxShadow: isToday
                                        ? [
                                            BoxShadow(
                                              color: AppTheme.streak
                                                  .withValues(alpha: 0.72),
                                              blurRadius: 12,
                                              spreadRadius: 2,
                                            ),
                                          ]
                                        : null,
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                        const SizedBox(height: AppTheme.space32),
                        Opacity(
                          opacity: stripIn * 0.65,
                          child: Text(
                            'Tap to continue',
                            style: AppTheme.labelStyle.copyWith(
                              fontSize: 12,
                              color: AppTheme.textTertiary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
