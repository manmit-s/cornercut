import 'dart:io';

import 'package:chronospin/app.dart';
import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/core/widgets/cornercut_icons.dart';
import 'package:chronospin/core/widgets/cornercut_toast.dart';
import 'package:chronospin/data/models/profile.dart';
import 'package:chronospin/features/history/history_screen.dart';
import 'package:chronospin/features/home/home_providers.dart';
import 'package:chronospin/features/profile/profile_screen.dart';
import 'package:chronospin/features/timer/timer_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

/// Home launchpad: machined CornerCut masthead, identity + streak bar,
/// Daily Focus progress card, dominant Start solving hero tile, and
/// asymmetric Quick Access bento. No raw solve times are shown on Home.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  void _openHistory(BuildContext context) {
    Navigator.of(context).push(buildAppRoute(const HistoryScreen()));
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
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final hasStreak = data.streakDays > 0;
    final progress = (data.todaySolves / data.dailyGoal).clamp(0.0, 1.0);
    final goalReached = data.todaySolves >= data.dailyGoal;

    return Scaffold(
      body: SafeArea(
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
                    // Top chrome: Masthead + Identity row grouped tightly
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1. Machined CornerCut masthead
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const _BrandCornerMark(size: 18),
                                  const SizedBox(width: AppTheme.space8),
                                  Flexible(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text.rich(
                                        TextSpan(
                                          children: [
                                            TextSpan(
                                              text: 'Corner',
                                              style: AppTheme.titleStyle
                                                  .copyWith(
                                                fontSize: 18,
                                                letterSpacing: 0.2,
                                                color: AppTheme.textPrimary,
                                              ),
                                            ),
                                            TextSpan(
                                              text: 'Cut',
                                              style: AppTheme.titleStyle
                                                  .copyWith(
                                                fontSize: 18,
                                                letterSpacing: 0.2,
                                                color: AppTheme.primary,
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
                            const SizedBox(width: AppTheme.space8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppTheme.space8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.surface,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: AppTheme.borderStrong,
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                '3×3',
                                style: AppTheme.monoDeltaStyle.copyWith(
                                  fontSize: 11,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppTheme.space12),
                        Container(height: 1, color: AppTheme.border),
                        const SizedBox(height: AppTheme.space16),

                        // 2. Identity + Streak bar
                        Row(
                          children: [
                            _ProfileAvatarButton(
                              profile: data.profile,
                              onTap: () => _openProfile(context),
                            ),
                            const SizedBox(width: AppTheme.space12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    data.profile.displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.titleStyle.copyWith(
                                      fontSize: 19,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Semantics(
                                    label: 'Streak ${data.streakDays} days',
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Lottie.asset(
                                          AppTheme.streakFlameLottie,
                                          width: 16,
                                          height: 16,
                                          animate: !reduceMotion && hasStreak,
                                        ),
                                        const SizedBox(width: AppTheme.space4),
                                        Flexible(
                                          child: Text(
                                            'Streak: ${data.streakDays} ${data.streakDays == 1 ? 'day' : 'days'}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTheme.monoDeltaStyle
                                                .copyWith(
                                              fontSize: 11,
                                              color: hasStreak
                                                  ? AppTheme.streak
                                                  : AppTheme.textTertiary,
                                              letterSpacing: 0.4,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTheme.space24),

                    // 3. Daily Focus card
                    Container(
                      padding: const EdgeInsets.all(AppTheme.space16),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius:
                            BorderRadius.circular(AppTheme.cornerRadius),
                        border: Border.all(
                          color: goalReached
                              ? AppTheme.primary.withValues(alpha: 0.45)
                              : AppTheme.border,
                          width: 1,
                        ),
                      ),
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
                                  accentColor: AppTheme.textPrimary,
                                  washTopColor: AppTheme.elevated,
                                  washBottomColor: AppTheme.surfaceRaised,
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
                                  accentColor: AppTheme.primary,
                                  washTopColor: AppTheme.mintWash,
                                  washBottomColor: const Color(0xFF0A1D18),
                                  onTap: () => _openProfile(context),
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
    );
  }
}

/// Sharp geometric "cut corner" badge mark for the CornerCut wordmark.
class _BrandCornerMark extends StatelessWidget {
  final double size;

  const _BrandCornerMark({required this.size});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: const _BrandCornerMarkPainter(),
    );
  }
}

class _BrandCornerMarkPainter extends CustomPainter {
  const _BrandCornerMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cut = w * 0.42;

    // Main dark slate chamfered square
    final body = Path()
      ..moveTo(0, 0)
      ..lineTo(w - cut, 0)
      ..lineTo(w, cut)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    canvas.drawPath(
      body,
      Paint()..color = AppTheme.surfaceRaised,
    );
    canvas.drawPath(
      body,
      Paint()
        ..color = AppTheme.borderStrong
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Sliced electric-mint corner wedge
    final wedge = Path()
      ..moveTo(w - cut + 2.2, 0)
      ..lineTo(w, 0)
      ..lineTo(w, cut - 2.2)
      ..close();

    canvas.drawPath(
      wedge,
      Paint()..color = AppTheme.primary,
    );
  }

  @override
  bool shouldRepaint(covariant _BrandCornerMarkPainter oldDelegate) => false;
}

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
          width: AppTheme.minTouchTarget,
          height: AppTheme.minTouchTarget,
          child: Center(
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppTheme.borderStrong,
                  width: 1.5,
                ),
              ),
              child: CircleAvatar(
                radius: 19,
                backgroundColor: AppTheme.surfaceRaised,
                backgroundImage: hasFile ? FileImage(File(avatarPath)) : null,
                child: hasFile
                    ? null
                    : Text(
                        profile.initial,
                        style: AppTheme.bodyStyle.copyWith(fontSize: 16),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final double value;
  final bool reduceMotion;

  const _ProgressBar({
    required this.value,
    required this.reduceMotion,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 6,
      decoration: BoxDecoration(
        color: AppTheme.elevated,
        borderRadius: BorderRadius.circular(999),
      ),
      clipBehavior: Clip.antiAlias,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: value, end: value),
        duration: reduceMotion ? Duration.zero : AppTheme.microDuration,
        curve: AppTheme.motionEaseOut,
        builder: (context, animatedValue, _) {
          return Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: animatedValue,
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          );
        },
      ),
    );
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
    final borderRadius = BorderRadius.circular(AppTheme.cornerRadius + 2);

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
          height: 204,
          child: Stack(
            children: [
              Positioned.fill(
                top: ledge,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppTheme.primaryLedge.withValues(alpha: 0.72),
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
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF10241E),
                        Color(0xFF0C1714),
                      ],
                    ),
                    borderRadius: borderRadius,
                    border: Border.all(
                      color: AppTheme.primary,
                      width: 1.5,
                    ),
                  ),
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
                                const _HeroCubeMark(size: 76),
                                const SizedBox(height: AppTheme.space16),
                                Text(
                                  'Start solving',
                                  style: AppTheme.titleStyle.copyWith(
                                    fontSize: 20,
                                    color: AppTheme.textPrimary,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                                const SizedBox(height: AppTheme.space4),
                                Text(
                                  'Tap to enter timer',
                                  style: AppTheme.labelStyle.copyWith(
                                    color: AppTheme.primary.withValues(
                                      alpha: 0.85,
                                    ),
                                    fontSize: 12,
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sleek horizontal action card used in the paired History / Bests row.
class _CompactAccessCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget icon;
  final Color accentColor;
  final Color washTopColor;
  final Color washBottomColor;
  final VoidCallback onTap;

  const _CompactAccessCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.washTopColor,
    required this.washBottomColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
        child: Container(
          constraints: const BoxConstraints(minHeight: 68),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.space12,
            vertical: AppTheme.space12,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
            border: Border.all(color: AppTheme.border, width: 1),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [washTopColor, washBottomColor],
                  ),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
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
                      style: AppTheme.bodyStyle.copyWith(fontSize: 14),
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

/// Full-width private-arena teaser card for upcoming 1v1 Duels.
class _ArenaTeaserBanner extends StatelessWidget {
  final VoidCallback onTap;

  const _ArenaTeaserBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Color(0xFF1E1216),
                AppTheme.surface,
              ],
            ),
            borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
            border: Border.all(
              color: AppTheme.duel.withValues(alpha: 0.35),
              width: 1,
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 68),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.space16,
                vertical: AppTheme.space12,
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFF33161E),
                          Color(0xFF211015),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: AppTheme.duel.withValues(alpha: 0.32),
                        width: 1,
                      ),
                    ),
                    child: const Center(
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
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.space8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.coralWash,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: AppTheme.duel.withValues(alpha: 0.45),
                            width: 1,
                          ),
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
