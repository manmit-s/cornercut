import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:cornercut/app.dart';
import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/widgets/cornercut_icons.dart';
import 'package:cornercut/core/widgets/cornercut_toast.dart';
import 'package:cornercut/core/widgets/event_picker_sheet.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/data/models/app_settings.dart';
import 'package:cornercut/data/models/profile.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/features/bests/bests_screen.dart';
import 'package:cornercut/features/history/history_screen.dart';
import 'package:cornercut/features/home/home_providers.dart';
import 'package:cornercut/features/home/widgets/self_solving_cube.dart';
import 'package:cornercut/features/home/widgets/streak_splash_overlay.dart';
import 'package:cornercut/features/launch/launch_splash_overlay.dart';
import 'package:cornercut/features/profile/profile_screen.dart';
import 'package:cornercut/features/timer/timer_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

/// Home launchpad: editorial greeting header, avatar + streak pill,
/// Daily Focus glass card, dominant Start solving hero tile, and
/// Quick Access bento.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  int? _pendingStreakSplash;
  bool _splashInFlight = false;
  bool _splashCallbackQueued = false;
  String? _sessionCelebratedKey;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _entranceController.value = 1.0;
    } else if (_entranceController.status == AnimationStatus.dismissed &&
        _entranceController.value == 0.0) {
      _entranceController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  void _maybeTriggerStreakSplash(HomeViewData data, AppSettings settings) {
    if (_splashInFlight ||
        _splashCallbackQueued ||
        _pendingStreakSplash != null) {
      return;
    }
    final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;
    final launchActive = LaunchSplashScope.isActiveOf(context);
    if (!isCurrentRoute || launchActive) {
      return;
    }
    final now = ref.read(homeNowProvider)();
    final todayKey = localDateKey(now);
    final attemptKey = '$todayKey#${data.streakDays}';
    if (_sessionCelebratedKey == attemptKey) {
      return;
    }
    final shouldShow = shouldCelebrateStreak(
      streakDays: data.streakDays,
      todaySolves: data.todaySolves,
      todayKey: todayKey,
      lastCelebratedDate: settings.lastStreakCelebratedDate,
      lastCelebratedCount: settings.lastStreakCelebratedCount,
    );
    if (!shouldShow) {
      return;
    }
    _splashCallbackQueued = true;
    final streakToShow = data.streakDays;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _splashCallbackQueued = false;
      if (!mounted) {
        return;
      }
      if (!(ModalRoute.of(context)?.isCurrent ?? true) ||
          LaunchSplashScope.isActiveOf(context, listen: false)) {
        return;
      }
      if (_splashInFlight || _pendingStreakSplash != null) {
        return;
      }
      _splashInFlight = true;
      _sessionCelebratedKey = attemptKey;
      setState(() => _pendingStreakSplash = streakToShow);
      unawaited(
        ref
            .read(settingsRepositoryProvider)
            .markStreakCelebrated(todayKey, streakToShow)
            .catchError((_) {}),
      );
    });
  }

  void _dismissStreakSplash() {
    if (!mounted) {
      return;
    }
    setState(() {
      _pendingStreakSplash = null;
      _splashInFlight = false;
    });
  }

  Widget _stagger(int index, Widget child, bool reduceMotion) {
    if (reduceMotion) {
      return child;
    }
    final start = (index * 0.12).clamp(0.0, 0.55);
    final end = (start + 0.52).clamp(0.0, 1.0);
    final curved = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, end, curve: AppTheme.motionEaseOut),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.045),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }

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
  Widget build(BuildContext context) {
    final data = ref.watch(homeViewDataProvider);
    final solvesReady = ref.watch(allActiveSolvesStreamProvider).hasValue;
    final settingsAsync = ref.watch(settingsStreamProvider);
    // Subscribing to ModalRoute ensures Home rebuilds immediately when popped back into view.
    final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;
    final launchActive = LaunchSplashScope.isActiveOf(context);
    if (isCurrentRoute && !launchActive && solvesReady && settingsAsync.hasValue) {
      _maybeTriggerStreakSplash(data, settingsAsync.requireValue);
    }
    final now = ref.watch(homeNowProvider)().toLocal();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final hasStreak = data.streakDays > 0;
    final progress = (data.todaySolves / data.dailyGoal).clamp(0.0, 1.0);
    final goalReached = data.todaySolves >= data.dailyGoal;
    final hasBestSingle = !data.summary.bestSingle.isMissing &&
        !data.summary.bestSingle.isDnf;
    final splashStreak = _pendingStreakSplash;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          AmbientBackdrop(
            topLeftMist: true,
            timerCenterGlow: true,
            bottomCoralMist: true,
            ambientPulse: true,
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
                          _stagger(
                            0,
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            _greetingForHour(now.hour),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTheme.sectionLabelStyle
                                                .copyWith(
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
                                              style: AppTheme.titleStyle
                                                  .copyWith(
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
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () {
                                          showEventPickerSheet(
                                            context,
                                            title: 'PB TO CHASE',
                                            selectedEvent: data.focusEvent,
                                            onSelected: (event) {
                                              ref
                                                  .read(
                                                    settingsRepositoryProvider,
                                                  )
                                                  .setFocusEvent(event.id);
                                            },
                                          );
                                        },
                                        child: Text.rich(
                                          TextSpan(
                                            style: AppTheme.labelStyle.copyWith(
                                              fontSize: 12.5,
                                              color: AppTheme.textTertiary,
                                            ),
                                            children: [
                                              TextSpan(
                                                text: hasBestSingle
                                                    ? 'Ready to chase ${data.focusEvent.shortLabel} · '
                                                    : '${data.focusEvent.shortLabel} · First solve awaits',
                                              ),
                                              if (hasBestSingle) ...[
                                                TextSpan(
                                                  text: data.summary.bestSingle
                                                      .format(),
                                                  style: AppTheme.monoDeltaStyle
                                                      .copyWith(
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
                                    ),
                                    const SizedBox(width: AppTheme.space8),
                                    Semantics(
                                      button: true,
                                      label: 'Streak ${data.streakDays} days',
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () {
                                          if (_splashInFlight ||
                                              _pendingStreakSplash != null) {
                                            return;
                                          }
                                          if (data.streakDays <= 0) {
                                            CornerCutToast.show(
                                              context,
                                              message:
                                                  'Complete a solve to light your streak.',
                                              tone: CornerCutToastTone.info,
                                            );
                                            return;
                                          }
                                          setState(() {
                                            _splashInFlight = true;
                                            _pendingStreakSplash =
                                                data.streakDays;
                                          });
                                        },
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
                                              DecoratedBox(
                                                decoration: hasStreak
                                                    ? BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        boxShadow: [
                                                          BoxShadow(
                                                            color: AppTheme
                                                                .streak
                                                                .withValues(
                                                              alpha: 0.45,
                                                            ),
                                                            blurRadius: 10,
                                                            spreadRadius: 1,
                                                          ),
                                                        ],
                                                      )
                                                    : const BoxDecoration(),
                                                child: Lottie.asset(
                                                  AppTheme.streakFlameLottie,
                                                  width: 15,
                                                  height: 15,
                                                  animate: !reduceMotion &&
                                                      hasStreak,
                                                ),
                                              ),
                                              const SizedBox(width: 5),
                                              Flexible(
                                                child: Text(
                                                  '${data.streakDays} day streak',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: AppTheme.monoDeltaStyle
                                                      .copyWith(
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
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            reduceMotion,
                          ),
                          const SizedBox(height: AppTheme.space24),

                          // 3. Daily Focus frosted glass card (with 100% goal rim glow sweep)
                          _stagger(
                            1,
                            _GoalGlowSweepWrapper(
                              goalReached: goalReached,
                              reduceMotion: reduceMotion,
                              child: AnimatedContainer(
                              duration: reduceMotion
                                  ? Duration.zero
                                  : const Duration(milliseconds: 420),
                              curve: AppTheme.motionEaseOut,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: goalReached
                                    ? [
                                        BoxShadow(
                                          color: AppTheme.primary
                                              .withValues(alpha: 0.20),
                                          blurRadius: 24,
                                          spreadRadius: 1,
                                        ),
                                      ]
                                    : const [],
                              ),
                              child: GlassPanel(
                                borderRadius: 18,
                                tone: goalReached
                                    ? GlassTone.mint
                                    : GlassTone.neutral,
                                emphasized: goalReached,
                                blur: true,
                                padding:
                                    const EdgeInsets.all(AppTheme.space16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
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
                                            child: AnimatedSwitcher(
                                              duration: reduceMotion
                                                  ? Duration.zero
                                                  : const Duration(
                                                      milliseconds: 240,
                                                    ),
                                              transitionBuilder: (child, anim) {
                                                return FadeTransition(
                                                  opacity: anim,
                                                  child: SlideTransition(
                                                    position: Tween<Offset>(
                                                      begin: const Offset(
                                                        0,
                                                        -0.35,
                                                      ),
                                                      end: Offset.zero,
                                                    ).animate(anim),
                                                    child: child,
                                                  ),
                                                );
                                              },
                                              child: Text(
                                                '${data.todaySolves} / ${data.dailyGoal}',
                                                key: ValueKey(
                                                  'goal_${data.todaySolves}_${data.dailyGoal}',
                                                ),
                                                style: AppTheme.monoDeltaStyle
                                                    .copyWith(
                                                  color: goalReached
                                                      ? AppTheme.primary
                                                      : AppTheme.textPrimary,
                                                ),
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
                                          const SizedBox(
                                            width: AppTheme.space12,
                                          ),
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
                            ),
                            ),
                            reduceMotion,
                          ),
                          const SizedBox(height: AppTheme.space24),

                          // 4. Dominant Start Solving hero tile (self-solving 3D cube + metallic shine)
                          _stagger(
                            2,
                            _QuickStartHeroCard(
                              onTap: () => _openTimer(context),
                            ),
                            reduceMotion,
                          ),
                          const SizedBox(height: AppTheme.space24),

                          // 5. Quick Access bento: 2 aligned utility cards + 1 full-width Arena card
                          _stagger(
                            3,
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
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
                            reduceMotion,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          if (splashStreak != null)
            Positioned.fill(
              child: StreakSplashOverlay(
                streakDays: splashStreak,
                onDismissed: _dismissStreakSplash,
              ),
            ),
        ],
      ),
    );
  }
}

/// One-shot mint rim glow & sheen sweep triggered when the Daily Focus goal
/// reaches 100% (or mounts already complete).
class _GoalGlowSweepWrapper extends StatefulWidget {
  final bool goalReached;
  final bool reduceMotion;
  final Widget child;

  const _GoalGlowSweepWrapper({
    required this.goalReached,
    required this.reduceMotion,
    required this.child,
  });

  @override
  State<_GoalGlowSweepWrapper> createState() => _GoalGlowSweepWrapperState();
}

class _GoalGlowSweepWrapperState extends State<_GoalGlowSweepWrapper>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    if (widget.goalReached && !widget.reduceMotion) {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void didUpdateWidget(covariant _GoalGlowSweepWrapper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.goalReached &&
        !oldWidget.goalReached &&
        !widget.reduceMotion) {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final active = widget.goalReached && !widget.reduceMotion && t > 0 && t < 1;
        final glowAlpha = active ? math.sin(t * math.pi) * 0.45 : 0.0;
        return Stack(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                boxShadow: glowAlpha > 0.01
                    ? [
                        BoxShadow(
                          color: AppTheme.primary.withValues(alpha: glowAlpha),
                          blurRadius: 28,
                          spreadRadius: 2,
                        ),
                      ]
                    : const [],
              ),
              child: child,
            ),
            if (active)
              Positioned.fill(
                child: MetallicSheenOverlay(
                  progress: t,
                  borderRadius: 18,
                ),
              ),
          ],
        );
      },
      child: widget.child,
    );
  }
}

/// Profile avatar button with breathing luminous electric-mint halo ring.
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
            child: AvatarHaloRing(
              padding: 2.5,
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

class _QuickStartHeroCardState extends State<_QuickStartHeroCard>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  bool _isPressed = false;
  late final AnimationController _cubeController;
  late final AnimationController _sheenController;
  Timer? _startDelayTimer;
  Timer? _sheenTimer;
  bool _scheduledInitialPlay = false;
  DateTime? _pausedAt;

  static const Duration _sheenInterval = Duration(milliseconds: 2400);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 8-move 3D cube solve (~5.4 s including scrambled hold & click dwells).
    _cubeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5400),
    );
    // Diagonal brushed-metallic sheen sweep (~0.75 s), repeated periodically.
    _sheenController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _stopTimers();
      _cubeController.value = 1.0;
      _sheenController.value = 0.0;
    } else if (!_scheduledInitialPlay) {
      _scheduledInitialPlay = true;
      // Wait for the first frame + Android launch zoom to finish before solving.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || MediaQuery.disableAnimationsOf(context)) {
          return;
        }
        _schedulePlay(const Duration(milliseconds: 450));
      });
    }
  }

  void _stopTimers() {
    _startDelayTimer?.cancel();
    _startDelayTimer = null;
    _sheenTimer?.cancel();
    _sheenTimer = null;
  }

  void _startPeriodicSheen() {
    _sheenTimer?.cancel();
    _sheenTimer = Timer.periodic(_sheenInterval, (_) {
      if (!mounted || MediaQuery.disableAnimationsOf(context)) {
        _stopTimers();
        return;
      }
      if (!_sheenController.isAnimating) {
        _sheenController.forward(from: 0.0);
      }
    });
  }

  void _schedulePlay(Duration delay) {
    _stopTimers();
    _cubeController.value = 0.0;
    _sheenController.value = 0.0;
    _startDelayTimer = Timer(delay, () {
      if (!mounted || MediaQuery.disableAnimationsOf(context)) {
        return;
      }
      _cubeController.forward(from: 0.0).whenComplete(() {
        if (!mounted || MediaQuery.disableAnimationsOf(context)) {
          return;
        }
        _sheenController.forward(from: 0.0);
        _startPeriodicSheen();
      });
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
      _stopTimers();
    } else if (state == AppLifecycleState.resumed) {
      final pausedAt = _pausedAt;
      _pausedAt = null;
      if (!mounted || MediaQuery.disableAnimationsOf(context)) {
        return;
      }
      if (pausedAt != null &&
          DateTime.now().difference(pausedAt) >= const Duration(seconds: 30)) {
        _schedulePlay(const Duration(milliseconds: 250));
      } else {
        _cubeController.value = 1.0;
        _startPeriodicSheen();
      }
    }
  }

  @override
  void dispose() {
    _stopTimers();
    WidgetsBinding.instance.removeObserver(this);
    _cubeController.dispose();
    _sheenController.dispose();
    super.dispose();
  }

  void _setPressed(bool pressed) {
    if (_isPressed != pressed) {
      setState(() => _isPressed = pressed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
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
          child: AnimatedBuilder(
            animation: Listenable.merge([_cubeController, _sheenController]),
            builder: (context, _) {
              final cubeProgress =
                  reduceMotion ? 1.0 : _cubeController.value.clamp(0.0, 1.0);
              final sheenProgress =
                  reduceMotion ? 0.0 : _sheenController.value.clamp(0.0, 1.0);
              final glintPulse = sheenProgress > 0 && sheenProgress < 1
                  ? math.sin(sheenProgress * math.pi)
                  : 0.0;

              return Stack(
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
                                    Transform.scale(
                                      scale: 1.0 + glintPulse * 0.035,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppTheme.primary
                                                  .withValues(
                                                alpha: 0.12 + glintPulse * 0.12,
                                              ),
                                              blurRadius: 24 + glintPulse * 10,
                                              spreadRadius: 1 + glintPulse * 2,
                                            ),
                                          ],
                                        ),
                                        child: SelfSolvingCubeMark(
                                          size: 80,
                                          progress: cubeProgress,
                                          reduceMotion: reduceMotion,
                                        ),
                                      ),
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
                                                .withValues(
                                              alpha: 0.22 + glintPulse * 0.16,
                                            ),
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
                          Positioned.fill(
                            child: MetallicSheenOverlay(
                              progress: sheenProgress,
                              borderRadius: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Tactile press-down scale wrapper giving glass cards physical ground feel.
class _TactileGlassPress extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _TactileGlassPress({
    required this.child,
    required this.onTap,
  });

  @override
  State<_TactileGlassPress> createState() => _TactileGlassPressState();
}

class _TactileGlassPressState extends State<_TactileGlassPress> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) {
      setState(() => _pressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedScale(
      scale: reduceMotion ? 1.0 : (_pressed ? 0.972 : 1.0),
      duration: Duration(milliseconds: _pressed ? 70 : 140),
      curve: AppTheme.motionSnap,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: widget.onTap,
          onTapDown: (_) => _setPressed(true),
          onTapUp: (_) => _setPressed(false),
          onTapCancel: () => _setPressed(false),
          borderRadius: BorderRadius.circular(18),
          child: widget.child,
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
    return _TactileGlassPress(
      onTap: onTap,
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
    );
  }
}

/// Full-width private-arena frosted coral glass card for upcoming 1v1 Duels.
class _ArenaTeaserBanner extends StatelessWidget {
  final VoidCallback onTap;

  const _ArenaTeaserBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _TactileGlassPress(
      onTap: onTap,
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
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const _CoralPulseDot(),
                        const SizedBox(width: 5),
                        Text(
                          'SOON',
                          style: AppTheme.monoDeltaStyle.copyWith(
                            fontSize: 10,
                            color: AppTheme.duel,
                            letterSpacing: 0.8,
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

/// Quiet breathing coral arena dot indicating upcoming live 1v1 Duels.
class _CoralPulseDot extends StatefulWidget {
  const _CoralPulseDot();

  @override
  State<_CoralPulseDot> createState() => _CoralPulseDotState();
}

class _CoralPulseDotState extends State<_CoralPulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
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
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final wave = reduceMotion
            ? 0.5
            : 0.5 + 0.5 * math.sin(_controller.value * math.pi * 2);
        return Transform.scale(
          scale: reduceMotion ? 1.0 : (0.86 + wave * 0.34),
          child: Container(
            width: 6.5,
            height: 6.5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.duel.withValues(alpha: 0.56 + wave * 0.36),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.duel.withValues(alpha: 0.28 + wave * 0.44),
                  blurRadius: 4 + wave * 8,
                  spreadRadius: wave * 1.2,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
