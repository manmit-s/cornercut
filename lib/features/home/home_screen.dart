import 'dart:io';
import 'dart:math' as math;

import 'package:cornercut/app.dart';
import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/widgets/cornercut_icons.dart';
import 'package:cornercut/core/widgets/cornercut_toast.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/data/models/profile.dart';
import 'package:cornercut/features/bests/bests_screen.dart';
import 'package:cornercut/features/history/history_screen.dart';
import 'package:cornercut/features/home/home_providers.dart';
import 'package:cornercut/features/profile/profile_screen.dart';
import 'package:cornercut/features/timer/timer_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

/// Home launchpad: editorial greeting header, avatar + streak pill,
/// Daily Focus glass card, dominant Start solving hero tile, and
/// Quick Access bento.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greetingForHour(int hour) {
    if (hour < 12) return 'GOOD MORNING';
    if (hour < 17) return 'GOOD AFTERNOON';
    return 'GOOD EVENING';
  }

  void _openHistory(BuildContext context) {
    Navigator.of(context).push(buildAppRoute(const HistoryScreen()));
  }

  void _openBests(BuildContext context) {
    Navigator.of(context).push(buildAppRoute(const BestsScreen()));
  }

  void _openProfile(BuildContext context) {
    Navigator.of(context).push(buildAppRoute(const ProfileScreen()));
  }

  void _openTimer(BuildContext context) {
    Navigator.of(context).push(buildAppRoute(const TimerScreen()));
  }

  void _showDuelsComingSoon(BuildContext context) {
    CornerCutToast.show(
      context,
      message: '1v1 Duels arrive in the next phase.',
      tone: CornerCutToastTone.warning,
      icon: CornerCutIconType.bolt,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(homeViewDataProvider);
    final now = ref.watch(homeNowProvider)().toLocal();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final hasStreak = data.streakDays > 0;
    final progress = (data.todaySolves / data.dailyGoal).clamp(0.0, 1.0);
    final goalReached = data.todaySolves >= data.dailyGoal;
    final dateLabel = DateFormat('EEEE, MMM d').format(now);
    final hasBestSingle = !data.summary.bestSingle.isMissing &&
        !data.summary.bestSingle.isDnf;

    return Scaffold(
      body: AmbientBackdrop(
        topLeftMist: true,
        timerCenterGlow: true,
        bottomCoralMist: true,
        child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.screenPadding,
                vertical: AppTheme.space16,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - AppTheme.space32,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // 1. Editorial greeting header (top-left) + Avatar & Streak (top-right)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _greetingForHour(now.hour),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.sectionLabelStyle.copyWith(
                                      fontSize: 11.5,
                                      letterSpacing: 1.4,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      '${data.profile.displayName}.',
                                      maxLines: 1,
                                      style: AppTheme.titleStyle.copyWith(
                                        fontSize: 36,
                                        height: 1.08,
                                        letterSpacing: -0.9,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppTheme.space12),
                            _ProfileAvatarButton(
                              profile: data.profile,
                              onTap: () => _openProfile(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppTheme.space8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text.rich(
                                TextSpan(
                                  style: AppTheme.labelStyle.copyWith(
                                    fontSize: 12.5,
                                    color: AppTheme.textTertiary,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: hasBestSingle
                                          ? '$dateLabel · Ready to chase '
                                          : '$dateLabel · First solve awaits',
                                    ),
                                    if (hasBestSingle) ...[
                                      TextSpan(
                                        text: data.summary.bestSingle.format(),
                                        style: AppTheme.monoDeltaStyle.copyWith(
                                          fontSize: 12.5,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                      const TextSpan(text: '?'),
                                    ],
                                  ],
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: AppTheme.space8),
                            Semantics(
                              label: 'Streak ${data.streakDays} days',
                              child: GlassPanel(
                                borderRadius: 999,
                                tone: hasStreak
                                    ? GlassTone.amber
                                    : GlassTone.neutral,
                                emphasized: hasStreak,
                                diagonalSheen: false,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Lottie.asset(
                                      AppTheme.streakFlameLottie,
                                      width: 14,
                                      height: 14,
                                      animate: !reduceMotion && hasStreak,
                                    ),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      child: Text(
                                        '${data.streakDays} day streak',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTheme.monoDeltaStyle.copyWith(
                                          fontSize: 11,
                                          color: hasStreak
                                              ? AppTheme.streak
                                              : AppTheme.textMuted,
                                          letterSpacing: 0.2,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTheme.space24),

                    // 3. Daily Focus frosted glass card
                    GlassPanel(
                      borderRadius: 18,
                      tone: goalReached ? GlassTone.mint : GlassTone.neutral,
                      emphasized: goalReached,
                      blur: true,
                      padding: const EdgeInsets.all(AppTheme.space16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'DAILY FOCUS',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.sectionLabelStyle,
                                ),
                              ),
                              const SizedBox(width: AppTheme.space8),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    '${data.todaySolves} / ${data.dailyGoal}',
                                    style: AppTheme.monoDeltaStyle.copyWith(
                                      color: goalReached
                                          ? AppTheme.primary
                                          : AppTheme.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppTheme.space12),
                          Row(
                            children: [
                              if (data.totalSolves == 0) ...[
                                Lottie.asset(
                                  AppTheme.emptyStateLottie,
                                  width: 36,
                                  height: 36,
                                  animate: !reduceMotion,
                                ),
                                const SizedBox(width: AppTheme.space12),
                              ],
                              Expanded(
                                child: Text(
                                  goalReached
                                      ? 'Daily goal reached. Keep the momentum going.'
                                      : 'Complete ${data.dailyGoal} solves today',
                                  style: AppTheme.bodyStyle.copyWith(
                                    color: goalReached
                                        ? AppTheme.primary
                                        : AppTheme.textPrimary,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppTheme.space12),
                          _ProgressBar(
                            value: progress,
                            reduceMotion: reduceMotion,
                          ),
                          const SizedBox(height: AppTheme.space12),
                          Text(
                            '${data.totalSolves} total ${data.totalSolves == 1 ? 'solve' : 'solves'}',
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.monoDeltaStyle.copyWith(
                              color: AppTheme.textTertiary,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTheme.space24),

                    // 4. Dominant Start Solving hero tile
                    _QuickStartHeroCard(
                      onTap: () => _openTimer(context),
                    ),
                    const SizedBox(height: AppTheme.space24),

                    // 5. Quick Access bento: 2 aligned utility cards + 1 full-width Arena card
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(
                            left: AppTheme.space4,
                            bottom: AppTheme.space12,
                          ),
                          child: Text(
                            'QUICK ACCESS',
                            style: AppTheme.sectionLabelStyle,
                          ),
                        ),
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: _CompactAccessCard(
                                  title: 'History',
                                  subtitle: 'All solves',
                                  icon: const CornerCutIcon(
                                    CornerCutIconType.history,
                                    size: 21,
                                    color: AppTheme.textPrimary,
                                  ),
                                  tone: GlassTone.neutral,
                                  onTap: () => _openHistory(context),
                                ),
                              ),
                              const SizedBox(width: AppTheme.space12),
                              Expanded(
                                child: _CompactAccessCard(
                                  title: 'Bests',
                                  subtitle: 'Records',
                                  icon: const CornerCutIcon(
                                    CornerCutIconType.bests,
                                    size: 21,
                                    color: AppTheme.primary,
                                  ),
                                  tone: GlassTone.mint,
                                  onTap: () => _openBests(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppTheme.space12),
                        _ArenaTeaserBanner(
                          onTap: () => _showDuelsComingSoon(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        ),
      ),
    );
  }
}

/// Profile avatar button with luminous electric-mint halo ring.
class _ProfileAvatarButton extends StatelessWidget {
  final Profile profile;
  final VoidCallback onTap;

  const _ProfileAvatarButton({
    required this.profile,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final avatarPath = profile.avatarPath;
    final hasFile = avatarPath != null && File(avatarPath).existsSync();

    return Semantics(
      button: true,
      label: 'Profile',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.minTouchTarget / 2),
        child: SizedBox(
          width: 56,
          height: 56,
          child: Center(
            child: Container(
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xCC9AFCE0),
                    AppTheme.primary,
                    Color(0x9900B87A),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primary.withValues(alpha: 0.30),
                    blurRadius: 18,
                  ),
                ],
              ),
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  color: Color(0xFF0A0D0E),
                  shape: BoxShape.circle,
                ),
                child: CircleAvatar(
                  radius: 22,
                  backgroundColor: AppTheme.surfaceRaised,
                  backgroundImage: hasFile ? FileImage(File(avatarPath)) : null,
                  child: hasFile
                      ? null
                      : Text(
                          profile.initial,
                          style: AppTheme.bodyStyle.copyWith(fontSize: 18),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Liquid, fluid, animated electric-mint progress bar housed inside a frosted
/// glass calibration tube. Honors reduced-motion automatically.
class _ProgressBar extends StatefulWidget {
  final double value;
  final bool reduceMotion;

  const _ProgressBar({
    required this.value,
    required this.reduceMotion,
  });

  @override
  State<_ProgressBar> createState() => _ProgressBarState();
}

class _ProgressBarState extends State<_ProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveController;
  double _previousValue = 0.0;

  @override
  void initState() {
    super.initState();
    _previousValue = widget.reduceMotion ? widget.value : 0.0;
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    if (!widget.reduceMotion) {
      _waveController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _ProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _previousValue = oldWidget.value;
    }
    if (oldWidget.reduceMotion != widget.reduceMotion) {
      if (widget.reduceMotion) {
        _waveController.stop();
      } else {
        _waveController.repeat();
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
    return Container(
      height: 15,
      decoration: BoxDecoration(
        color: const Color(0x66161E21),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: const Color(0x52809299),
          width: 0.9,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: _previousValue, end: widget.value),
        duration: widget.reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 680),
        curve: AppTheme.motionEaseOut,
        builder: (context, animatedValue, _) {
          return AnimatedBuilder(
            animation: _waveController,
            builder: (context, _) {
              return CustomPaint(
                size: const Size(double.infinity, 15),
                painter: _LiquidProgressPainter(
                  progress: animatedValue.clamp(0.0, 1.0),
                  phase: widget.reduceMotion ? 0.0 : _waveController.value,
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _LiquidProgressPainter extends CustomPainter {
  final double progress;
  final double phase;

  const _LiquidProgressPainter({
    required this.progress,
    required this.phase,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final tubeRRect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(h / 2),
    );

    canvas.save();
    canvas.clipRRect(tubeRRect);

    // Subtle dark recessed inner ceiling inside glass tube
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h * 0.45),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0x44000000),
            Color(0x00000000),
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.45)),
    );

    if (progress > 0.004) {
      final fillW = (w * progress).clamp(h * 0.85, w);
      final isComplete = progress >= 0.995;
      final twoPiPhase = phase * math.pi * 2;

      // Soft ambient glow cast behind the liquid edge
      final glowRect = Rect.fromLTWH(
        (fillW - 24).clamp(0.0, w),
        0,
        28,
        h,
      );
      canvas.drawRect(
        glowRect,
        Paint()
          ..shader = RadialGradient(
            center: Alignment.center,
            radius: 0.9,
            colors: [
              AppTheme.primary.withValues(alpha: 0.55),
              const Color(0x0000E5A0),
            ],
          ).createShader(glowRect),
      );

      // 1. Back translucent wave layer (slightly slower phase offset for liquid depth)
      final backWave = Path()..moveTo(0, h);
      final ampBack = isComplete ? 0.8 : 1.7;
      final backEdgeX = (fillW + 2.5).clamp(0.0, w);
      for (double x = 0; x <= backEdgeX; x += 3) {
        final waveY =
            h * 0.24 + math.sin((x / 22.0) - twoPiPhase + 1.4) * ampBack;
        backWave.lineTo(x, waveY);
      }
      if (!isComplete) {
        // Gentle curved leading meniscus at right edge
        final sway = math.sin(twoPiPhase * 2) * 1.4;
        backWave
          ..quadraticBezierTo(
            (backEdgeX + 2.5 + sway).clamp(0.0, w),
            h * 0.55,
            backEdgeX,
            h,
          )
          ..close();
      } else {
        backWave
          ..lineTo(w, h)
          ..close();
      }
      canvas.drawPath(
        backWave,
        Paint()..color = AppTheme.primaryLedge.withValues(alpha: 0.55),
      );

      // 2. Front luminous electric-mint liquid body
      final frontWave = Path()..moveTo(0, h);
      final ampFront = isComplete ? 0.6 : 1.5;
      for (double x = 0; x <= fillW; x += 3) {
        final waveY = h * 0.30 + math.sin((x / 18.0) - twoPiPhase) * ampFront;
        frontWave.lineTo(x, waveY);
      }
      if (!isComplete) {
        final sway = math.cos(twoPiPhase * 2) * 1.3;
        frontWave
          ..quadraticBezierTo(
            (fillW + 3.0 + sway).clamp(0.0, w),
            h * 0.62,
            fillW,
            h,
          )
          ..close();
      } else {
        frontWave
          ..lineTo(w, h)
          ..close();
      }

      canvas.drawPath(
        frontWave,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: const [
              Color(0xFF00A872),
              AppTheme.primary,
              Color(0xFF8CFFDE),
            ],
            stops: const [0.0, 0.72, 1.0],
          ).createShader(Rect.fromLTWH(0, 0, fillW, h)),
      );

      // 3. Soft shimmering fluid reflection gliding smoothly across the liquid
      final shimmerX = (phase * (fillW + 80)) - 40;
      canvas.save();
      canvas.clipPath(frontWave);
      canvas.drawRect(
        Rect.fromLTWH(shimmerX - 28, 0, 56, h),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              Color(0x00F4F1EA),
              Color(0x4DF4F1EA),
              Color(0x00F4F1EA),
            ],
          ).createShader(Rect.fromLTWH(shimmerX - 28, 0, 56, h)),
      );

      // Micro suspended bubbles drifting gently along the liquid
      final bubblePaint = Paint()..color = const Color(0x55E9FFF8);
      for (int i = 0; i < 3; i++) {
        final bx = ((i * 0.34 + phase * (0.45 + i * 0.12)) % 1.0) * fillW;
        final by =
            h * (0.52 + (i.isEven ? 0.12 : -0.10)) +
            math.sin(twoPiPhase + i * 2.1) * 1.6;
        final br = 1.0 + (i % 2) * 0.55;
        canvas.drawCircle(Offset(bx, by), br, bubblePaint);
      }
      canvas.restore();

      // 4. Crisp luminous meniscus highlight crest along the top wave curve
      final crest = Path();
      bool started = false;
      for (double x = 0; x <= fillW; x += 3) {
        final waveY = h * 0.30 + math.sin((x / 18.0) - twoPiPhase) * ampFront;
        if (!started) {
          crest.moveTo(x, waveY);
          started = true;
        } else {
          crest.lineTo(x, waveY);
        }
      }
      canvas.drawPath(
        crest,
        Paint()
          ..color = const Color(0xB8D6FFF2)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.15
          ..strokeCap = StrokeCap.round,
      );

      // 5. Subtle glowing leading meniscus dot when mid-progress
      if (!isComplete) {
        final dotY = h * 0.56 + math.sin(twoPiPhase * 2) * 0.9;
        canvas.drawCircle(
          Offset(fillW, dotY),
          4.5,
          Paint()
            ..color = const Color(0x66A8FFE4)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
        canvas.drawCircle(
          Offset(fillW, dotY),
          1.7,
          Paint()..color = const Color(0xFFE6FFF7),
        );
      }
    } else {
      // Quiet living pulse at the left origin when 0 / 25
      final pulseAlpha = 0.28 + 0.22 * math.sin(phase * math.pi * 2);
      canvas.drawCircle(
        Offset(h / 2, h / 2),
        3.2,
        Paint()
          ..color = AppTheme.primary.withValues(alpha: pulseAlpha)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      canvas.drawCircle(
        Offset(h / 2, h / 2),
        1.5,
        Paint()..color = AppTheme.primary.withValues(alpha: pulseAlpha + 0.2),
      );
    }

    // 6. Calibrated glass tick lines above the fluid
    final tickPaint = Paint()
      ..color = const Color(0x280A0D0E)
      ..strokeWidth = 1.0;
    for (int i = 1; i < 10; i++) {
      final tx = (w / 10) * i;
      canvas.drawLine(Offset(tx, 0), Offset(tx, h), tickPaint);
    }

    // 7. Glossy horizontal specular reflection along upper edge of the glass tube
    canvas.drawLine(
      const Offset(8, 2.0),
      Offset(w - 8, 2.0),
      Paint()
        ..color = const Color(0x28F4F1EA)
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LiquidProgressPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.phase != phase;
  }
}

class _QuickStartHeroCard extends StatefulWidget {
  final VoidCallback onTap;

  const _QuickStartHeroCard({required this.onTap});

  @override
  State<_QuickStartHeroCard> createState() => _QuickStartHeroCardState();
}

class _QuickStartHeroCardState extends State<_QuickStartHeroCard> {
  bool _isPressed = false;

  void _setPressed(bool pressed) {
    if (_isPressed != pressed) {
      setState(() => _isPressed = pressed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ledge = AppTheme.buttonLedge;
    final topOffset = _isPressed ? ledge : 0.0;
    final bottomInset = _isPressed ? 0.0 : ledge;
    final borderRadius = BorderRadius.circular(20);

    return Semantics(
      button: true,
      label: 'Start solving',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) {
          _setPressed(false);
          widget.onTap();
        },
        onTapCancel: () => _setPressed(false),
        child: SizedBox(
          height: 212,
          child: Stack(
            children: [
              Positioned.fill(
                top: ledge,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppTheme.primaryLedge.withValues(alpha: 0.45),
                    borderRadius: borderRadius,
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 50),
                curve: AppTheme.motionSnap,
                left: 0,
                right: 0,
                top: topOffset,
                bottom: bottomInset,
                child: GlassPanel(
                  borderRadius: 20,
                  tone: GlassTone.mint,
                  emphasized: true,
                  topBottomGlow: true,
                  blur: true,
                  child: Stack(
                    children: [
                      const Positioned.fill(
                        child: CustomPaint(
                          painter: _HeroCornerTicksPainter(),
                        ),
                      ),
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(AppTheme.space16),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppTheme.primary
                                            .withValues(alpha: 0.24),
                                        blurRadius: 34,
                                        spreadRadius: 4,
                                      ),
                                    ],
                                  ),
                                  child: const _HeroCubeMark(size: 80),
                                ),
                                const SizedBox(height: AppTheme.space16),
                                Text(
                                  'Start solving',
                                  style: AppTheme.titleStyle.copyWith(
                                    fontSize: 22,
                                    color: AppTheme.textPrimary,
                                    letterSpacing: 0.2,
                                    shadows: [
                                      Shadow(
                                        color: AppTheme.primary
                                            .withValues(alpha: 0.22),
                                        blurRadius: 16,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 24,
                                      height: 1,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            AppTheme.primary
                                                .withValues(alpha: 0.0),
                                            AppTheme.primary
                                                .withValues(alpha: 0.48),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Tap to enter timer',
                                      style: AppTheme.labelStyle.copyWith(
                                        color: AppTheme.primary
                                            .withValues(alpha: 0.92),
                                        fontSize: 12.5,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      width: 24,
                                      height: 1,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            AppTheme.primary
                                                .withValues(alpha: 0.48),
                                            AppTheme.primary
                                                .withValues(alpha: 0.0),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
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
            ],
          ),
        ),
      ),
    );
  }
}

/// Sleek frosted glass action card used in the paired History / Bests row.
class _CompactAccessCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget icon;
  final GlassTone tone;
  final VoidCallback onTap;

  const _CompactAccessCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tone,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isMint = tone == GlassTone.mint;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: GlassPanel(
          borderRadius: 18,
          tone: GlassTone.neutral,
          mintBottomRim: false,
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.space12,
            vertical: AppTheme.space12,
          ),
          child: Row(
            children: [
              GlassPanel(
                borderRadius: 12,
                tone: tone,
                emphasized: isMint,
                diagonalSheen: false,
                width: 42,
                height: 42,
                child: Center(child: icon),
              ),
              const SizedBox(width: AppTheme.space12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.bodyStyle.copyWith(fontSize: 14.5),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.labelStyle.copyWith(
                        fontSize: 11,
                        color: AppTheme.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-width private-arena frosted coral glass card for upcoming 1v1 Duels.
class _ArenaTeaserBanner extends StatelessWidget {
  final VoidCallback onTap;

  const _ArenaTeaserBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: GlassPanel(
          borderRadius: 18,
          tone: GlassTone.coral,
          emphasized: true,
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.space16,
            vertical: AppTheme.space12,
          ),
          child: Row(
            children: [
              const GlassPanel(
                borderRadius: 12,
                tone: GlassTone.coral,
                emphasized: true,
                diagonalSheen: false,
                width: 42,
                height: 42,
                child: Center(
                  child: CornerCutIcon(
                    CornerCutIconType.duels,
                    size: 22,
                    color: AppTheme.duel,
                  ),
                ),
              ),
              const SizedBox(width: AppTheme.space12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Duels',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.bodyStyle.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '1v1 private arena',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.labelStyle.copyWith(
                        fontSize: 12,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTheme.space8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: GlassPanel(
                    borderRadius: 8,
                    tone: GlassTone.coral,
                    emphasized: false,
                    diagonalSheen: false,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.space8 + 2,
                      vertical: 4,
                    ),
                    child: Text(
                      'SOON',
                      style: AppTheme.monoDeltaStyle.copyWith(
                        fontSize: 10,
                        color: AppTheme.duel,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Subtle corner crosshairs inside the Quick Start hero tile.
class _HeroCornerTicksPainter extends CustomPainter {
  const _HeroCornerTicksPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const double inset = 14;
    const double arm = 12;
    final paint = Paint()
      ..color = AppTheme.primary.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    final w = size.width;
    final h = size.height;

    final path = Path()
      // Top-left
      ..moveTo(inset, inset + arm)
      ..lineTo(inset, inset)
      ..lineTo(inset + arm, inset)
      // Top-right
      ..moveTo(w - inset - arm, inset)
      ..lineTo(w - inset, inset)
      ..lineTo(w - inset, inset + arm)
      // Bottom-left
      ..moveTo(inset, h - inset - arm)
      ..lineTo(inset, h - inset)
      ..lineTo(inset + arm, h - inset)
      // Bottom-right
      ..moveTo(w - inset - arm, h - inset)
      ..lineTo(w - inset, h - inset)
      ..lineTo(w - inset, h - inset - arm);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _HeroCornerTicksPainter oldDelegate) => false;
}

/// Geometric isometric 3×3 Rubik's cube mark tinted strictly in CornerCut tokens.
class _HeroCubeMark extends StatelessWidget {
  final double size;

  const _HeroCubeMark({required this.size});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: const _HeroCubePainter(),
    );
  }
}

class _HeroCubePainter extends CustomPainter {
  const _HeroCubePainter();

  Offset _iso(Offset origin, Offset u, Offset v, double a, double b) {
    return Offset(
      origin.dx + u.dx * a + v.dx * b,
      origin.dy + u.dy * a + v.dy * b,
    );
  }

  void _drawFace(
    Canvas canvas, {
    required Offset origin,
    required Offset u,
    required Offset v,
    required Color Function(int r, int c) tileColor,
  }) {
    const double pad = 0.08;
    const double step = 1 / 3;
    final borderPaint = Paint()
      ..color = AppTheme.bg
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeJoin = StrokeJoin.round;

    for (int r = 0; r < 3; r++) {
      for (int c = 0; c < 3; c++) {
        final a0 = c * step + pad * step;
        final a1 = (c + 1) * step - pad * step;
        final b0 = r * step + pad * step;
        final b1 = (r + 1) * step - pad * step;

        final path = Path()
          ..moveTo(_iso(origin, u, v, a0, b0).dx, _iso(origin, u, v, a0, b0).dy)
          ..lineTo(_iso(origin, u, v, a1, b0).dx, _iso(origin, u, v, a1, b0).dy)
          ..lineTo(_iso(origin, u, v, a1, b1).dx, _iso(origin, u, v, a1, b1).dy)
          ..lineTo(_iso(origin, u, v, a0, b1).dx, _iso(origin, u, v, a0, b1).dy)
          ..close();

        canvas.drawPath(path, Paint()..color = tileColor(r, c));
        canvas.drawPath(path, borderPaint);
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width * 0.46;
    final dx = r * 0.866;
    final dy = r * 0.5;

    final top = Offset(cx, cy - r);
    final topRight = Offset(cx + dx, cy - dy);
    final topLeft = Offset(cx - dx, cy - dy);
    final center = Offset(cx, cy);
    final bottom = Offset(cx, cy + r);

    // Top face (electric mint highlights)
    _drawFace(
      canvas,
      origin: top,
      u: topRight - top,
      v: topLeft - top,
      tileColor: (row, col) => (row == 1 && col == 1) || (row == 0 && col == 2)
          ? AppTheme.textPrimary
          : AppTheme.primary,
    );

    // Left face (dark instrument slate + mint accents)
    _drawFace(
      canvas,
      origin: topLeft,
      u: center - topLeft,
      v: Offset(0, r),
      tileColor: (row, col) => (row + col) % 3 == 0
          ? AppTheme.primaryLedge
          : AppTheme.elevated,
    );

    // Right face (deeper shadow slate + mint corner accents)
    _drawFace(
      canvas,
      origin: center,
      u: topRight - center,
      v: bottom - center,
      tileColor: (row, col) => (row == 0 && col == 2) || (row == 2 && col == 1)
          ? AppTheme.primary.withValues(alpha: 0.78)
          : AppTheme.surfaceRaised,
    );
  }

  @override
  bool shouldRepaint(covariant _HeroCubePainter oldDelegate) => false;
}
