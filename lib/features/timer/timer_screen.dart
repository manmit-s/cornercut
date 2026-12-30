import 'dart:async';
import 'dart:math' as math;

import 'package:cornercut/core/models/wca_event.dart';
import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/utils/stats_calculator.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/core/widgets/chunky_button.dart';
import 'package:cornercut/core/widgets/cornercut_icons.dart';
import 'package:cornercut/core/widgets/cornercut_toast.dart';
import 'package:cornercut/core/widgets/event_picker_sheet.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/data/models/app_settings.dart';
import 'package:cornercut/data/models/solve.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/features/history/history_screen.dart';
import 'package:cornercut/features/home/home_providers.dart';
import 'package:cornercut/features/home/widgets/streak_splash_overlay.dart';
import 'package:cornercut/features/timer/domain/cube_net_state.dart';
import 'package:cornercut/features/timer/domain/timer_state.dart';
import 'package:cornercut/features/timer/scramble_providers.dart';
import 'package:cornercut/features/timer/timer_providers.dart';
import 'package:cornercut/features/timer/widgets/pb_celebration_overlay.dart';
import 'package:cornercut/features/timer/widgets/scramble_banner.dart';
import 'package:cornercut/features/timer/widgets/scramble_net_view.dart';
import 'package:cornercut/features/timer/widgets/timer_readout.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Returns true if [localPosition] lies inside a system navigation/gesture edge zone.
bool isSystemEdgeTouch({
  required Offset localPosition,
  required Size size,
  required EdgeInsets systemGestureInsets,
  required EdgeInsets viewPadding,
}) {
  final leftEdge = math.max(systemGestureInsets.left, viewPadding.left);
  final rightEdge = math.max(systemGestureInsets.right, viewPadding.right);
  final topEdge = math.max(systemGestureInsets.top, viewPadding.top);
  final bottomEdge = math.max(systemGestureInsets.bottom, viewPadding.bottom);

  return localPosition.dx < leftEdge ||
      localPosition.dx > size.width - rightEdge ||
      localPosition.dy < topEdge ||
      localPosition.dy > size.height - bottomEdge;
}

/// Returns true when a pointer drag from [start] to [current] is a clear
/// horizontal left swipe (right-to-left) rather than a tap or vertical gesture.
bool isLeftSwipeGesture({
  required Offset start,
  required Offset current,
  double minDistance = 72,
  double horizontalRatio = 1.5,
}) {
  final dx = current.dx - start.dx;
  final dy = current.dy - start.dy;
  return dx <= -minDistance && dx.abs() > dy.abs() * horizontalRatio;
}

Route<void> _buildHistorySwipeRoute() {
  return PageRouteBuilder<void>(
    transitionDuration: AppTheme.microDuration,
    reverseTransitionDuration: AppTheme.microDuration,
    pageBuilder: (context, animation, secondaryAnimation) =>
        const HistoryScreen(openedFromTimer: true),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.disableAnimationsOf(context)) {
        return child;
      }
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppTheme.motionEaseOut,
        reverseCurve: const Cubic(0.4, 0.0, 1.0, 1.0),
      );
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(1.0, 0.0),
          end: Offset.zero,
        ).animate(curved),
        child: FadeTransition(
          opacity: Tween<double>(begin: 0.65, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Full-screen 3×3 timer with 2-line scramble, 2D cube net, refresh control,
/// live session stats, and inline result actions (`+2`, `DNF`, comment, delete).
///
/// While `running`, only the running digits are visible and 100% of the screen
/// stops the clock on pointer down.
class TimerScreen extends ConsumerStatefulWidget {
  const TimerScreen({super.key});

  @override
  ConsumerState<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends ConsumerState<TimerScreen>
    with WidgetsBindingObserver {
  bool _backgroundDialogOpen = false;
  int _celebrationTrigger = 0;
  final Map<int, Offset> _idleSwipeStarts = <int, Offset>{};
  final Set<int> _activeScreenPointers = <int>{};
  bool _openingHistory = false;
  String? _lastStreakCheckedSolveId;
  int? _pendingStreakSplash;
  bool _streakSplashInFlight = false;
  bool _streakCallbackQueued = false;

  static bool _isSameLocalDay(DateTime a, DateTime b) {
    final al = a.toLocal();
    final bl = b.toLocal();
    return al.year == bl.year && al.month == bl.month && al.day == bl.day;
  }

  void _maybeTriggerStreakSplash({
    required Solve savedSolve,
    required List<Solve> allActiveNewestFirst,
    required AppSettings settings,
  }) {
    if (_streakSplashInFlight ||
        _pendingStreakSplash != null ||
        _streakCallbackQueued ||
        _lastStreakCheckedSolveId == savedSolve.id) {
      return;
    }
    if (!allActiveNewestFirst.any((s) => s.id == savedSolve.id)) {
      return;
    }
    final now = ref.read(homeNowProvider)();
    final allChronological = allActiveNewestFirst.reversed.toList();
    final streakDays = StatsCalculator.computeStreakDays(
      allChronological.map((s) => s.toStreakSolve()).toList(),
      now: now,
    );
    final todaySolves = allActiveNewestFirst
        .where((s) => _isSameLocalDay(s.createdAt, now))
        .length;
    final todayKey = localDateKey(now);
    final shouldShow = shouldCelebrateStreak(
      streakDays: streakDays,
      todaySolves: todaySolves,
      todayKey: todayKey,
      lastCelebratedDate: settings.lastStreakCelebratedDate,
      lastCelebratedCount: settings.lastStreakCelebratedCount,
    );
    _lastStreakCheckedSolveId = savedSolve.id;
    if (!shouldShow) {
      return;
    }
    _streakCallbackQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _streakCallbackQueued = false;
      if (!mounted ||
          _streakSplashInFlight ||
          _pendingStreakSplash != null ||
          !(ModalRoute.of(context)?.isCurrent ?? true)) {
        return;
      }
      _streakSplashInFlight = true;
      setState(() => _pendingStreakSplash = streakDays);
      unawaited(
        ref
            .read(settingsRepositoryProvider)
            .markStreakCelebrated(todayKey, streakDays)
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
      _streakSplashInFlight = false;
    });
  }

  void _openHistoryFromSwipe() {
    if (_openingHistory || !mounted) {
      return;
    }
    _openingHistory = true;
    Navigator.of(context).push(_buildHistorySwipeRoute()).whenComplete(() {
      _openingHistory = false;
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      ref.read(timerControllerProvider.notifier).onAppBackgrounded();
    }
  }

  Future<void> _showBackgroundedDialog(StoppedSolvePayload payload) async {
    if (_backgroundDialogOpen || !mounted) {
      return;
    }
    _backgroundDialogOpen = true;
    final formatted = formatSingle(payload.rawMs, payload.penalty);

    final keep = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: AppTheme.screenPadding,
            vertical: AppTheme.space24,
          ),
          child: GlassPanel(
            borderRadius: AppTheme.sheetRadius,
            tone: GlassTone.amber,
            blur: true,
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.all(AppTheme.screenPadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Solve interrupted', style: AppTheme.titleStyle),
                const SizedBox(height: AppTheme.space12),
                Text(
                  'CornerCut moved to the background during this solve ($formatted). Keep or discard this time?',
                  style: AppTheme.bodyStyle.copyWith(color: AppTheme.textMuted),
                ),
                const SizedBox(height: AppTheme.space24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                      child: Text(
                        'Discard',
                        style: AppTheme.bodyStyle.copyWith(color: AppTheme.duel),
                      ),
                    ),
                    const SizedBox(width: AppTheme.space8),
                    TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(true),
                      child: Text(
                        'Keep',
                        style:
                            AppTheme.bodyStyle.copyWith(color: AppTheme.primary),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    _backgroundDialogOpen = false;
    if (!mounted) {
      return;
    }
    final controller = ref.read(timerControllerProvider.notifier);
    if (keep == true) {
      await controller.keepBackgroundedSolve();
    } else {
      controller.discardBackgroundedSolve();
    }
  }

  Future<void> _openEditScrambleDialog(
    WcaEvent event,
    String initialScramble,
  ) async {
    final result = await showDialog<({String scramble, String? svg})?>(
      context: context,
      barrierColor: const Color(0xB30B0C0F),
      builder: (_) => _CustomScrambleDialog(
        event: event,
        initialScramble: initialScramble,
      ),
    );
    if (!mounted || result == null) {
      return;
    }
    ref.read(timerControllerProvider.notifier).setCustomScramble(
          result.scramble,
          svg: result.svg,
        );
    CornerCutToast.show(
      context,
      message: 'Custom scramble loaded',
      tone: CornerCutToastTone.info,
      icon: CornerCutIconType.edit,
      duration: const Duration(milliseconds: 2200),
    );
  }

  Future<void> _openCommentDialog(String? initialComment) async {
    final result = await showDialog<String?>(
      context: context,
      builder: (_) => _CommentDialog(initialComment: initialComment),
    );
    if (!mounted || result == null) {
      return;
    }
    await ref
        .read(timerControllerProvider.notifier)
        .updateLastSolveComment(result);
  }

  Future<void> _handleDeleteLastSolve() async {
    final controller = ref.read(timerControllerProvider.notifier);
    final deleted = await controller.deleteLastSolve();
    if (!mounted || deleted == null) {
      return;
    }
    CornerCutToast.show(
      context,
      message: 'Solve deleted',
      tone: CornerCutToastTone.danger,
      actionLabel: 'Undo',
      onAction: () {
        unawaited(controller.restoreLastSolve(deleted));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.read(timerControllerProvider.notifier);
    controller.attachContext(context);

    ref.listen<TimerViewState>(timerControllerProvider, (previous, next) {
      if (next.shouldNavigateHome && !(previous?.shouldNavigateHome ?? false)) {
        controller.acknowledgeNavigation();
        if (mounted) {
          Navigator.of(context).pop();
        }
        return;
      }

      final bgPayload = next.pendingBackgroundPrompt;
      if (bgPayload != null &&
          previous?.pendingBackgroundPrompt != bgPayload) {
        _showBackgroundedDialog(bgPayload);
        return;
      }

      if (next.completedSolve != null &&
          previous?.completedSolve != next.completedSolve) {
        // Trigger one-shot PB celebration for this solve and stay on TimerScreen.
        setState(() => _celebrationTrigger++);
        controller.acknowledgeNavigation();
      }
    });

    final viewState = ref.watch(timerControllerProvider);
    final activeEvent = ref.watch(activeEventProvider);
    final scrambleAsync = ref.watch(scrambleControllerProvider);
    final activeNewestFirst =
        ref.watch(activeSolvesStreamProvider).value ?? const <Solve>[];
    final allSolvesAsync = ref.watch(allActiveSolvesStreamProvider);
    final settingsAsync = ref.watch(settingsStreamProvider);
    final chronological = activeNewestFirst.reversed.toList();
    final statSolves = chronological.map((s) => s.toStatSolve()).toList();
    final summary = StatsCalculator.computeSummary(statSolves);

    final lastSolve = viewState.lastSolve;
    bool isNewBest = false;
    bool isPbAo5 = false;
    bool isPbAo12 = false;
    int? ao5DeltaCs;
    if (lastSolve != null) {
      final savedId = lastSolve.savedSolve?.id;
      final idx = savedId == null
          ? -1
          : chronological.indexWhere((s) => s.id == savedId);
      final before = idx >= 0 ? chronological.sublist(0, idx) : chronological;
      final upTo = idx >= 0
          ? chronological.sublist(0, idx + 1)
          : [
              ...chronological,
              Solve(
                id: savedId ?? 'pending',
                rawMs: lastSolve.rawMs,
                penalty: lastSolve.penalty,
                scramble: lastSolve.scramble,
                createdAt: DateTime.now().toUtc(),
                updatedAt: DateTime.now().toUtc(),
              ),
            ];
      final upToStats = upTo.map((s) => s.toStatSolve()).toList();
      final beforeSummary = StatsCalculator.computeSummary(
        before.map((s) => s.toStatSolve()).toList(),
      );
      final upToSummary = StatsCalculator.computeSummary(upToStats);

      final currentCs = effectiveCentiseconds(
        lastSolve.rawMs,
        lastSolve.penalty,
      );
      isNewBest = currentCs != null &&
          (beforeSummary.bestSingle.centiseconds == null ||
              currentCs < beforeSummary.bestSingle.centiseconds!);

      final currentAo5Cs = upToSummary.currentAo5.stat.centiseconds;
      isPbAo5 = currentAo5Cs != null &&
          (beforeSummary.bestAo5.centiseconds == null ||
              currentAo5Cs < beforeSummary.bestAo5.centiseconds!);

      final currentAo12Cs = upToSummary.currentAo12.stat.centiseconds;
      isPbAo12 = currentAo12Cs != null &&
          (beforeSummary.bestAo12.centiseconds == null ||
              currentAo12Cs < beforeSummary.bestAo12.centiseconds!);

      ao5DeltaCs = StatsCalculator.computeAo5Delta(upToStats);
    }

    final PbTier? activePbTier = isNewBest
        ? PbTier.single
        : (isPbAo5 ? PbTier.ao5 : (isPbAo12 ? PbTier.ao12 : null));

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final isRunning = viewState.phase == TimerPhase.running;
    final isIdle = viewState.phase == TimerPhase.idle;
    final isArmed = viewState.phase == TimerPhase.holding ||
        viewState.phase == TimerPhase.ready;
    final scrambleText = scrambleAsync.value;
    final commentText = lastSolve?.savedSolve?.comment;
    final chromeOpacity = isRunning ? 0.0 : (isArmed ? 0.28 : 1.0);
    final chromeDuration = reduceMotion
        ? Duration.zero
        : (isRunning
            ? AppTheme.chromeExitDuration
            : AppTheme.chromeEnterDuration);
    final showInlineActions = isIdle && lastSolve != null;
    final savedSolveForStreak =
        (isIdle && lastSolve != null && lastSolve.saveError == null)
            ? lastSolve.savedSolve
            : null;
    if (savedSolveForStreak != null &&
        (ModalRoute.of(context)?.isCurrent ?? true) &&
        allSolvesAsync.hasValue &&
        settingsAsync.hasValue) {
      _maybeTriggerStreakSplash(
        savedSolve: savedSolveForStreak,
        allActiveNewestFirst: allSolvesAsync.requireValue,
        settings: settingsAsync.requireValue,
      );
    }
    final splashStreak = _pendingStreakSplash;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          return;
        }
        controller.onBackPressed();
      },
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            AmbientBackdrop(
              timerCenterGlow: !isRunning,
              child: LayoutBuilder(
          builder: (context, constraints) {
            final gestureInsets = MediaQuery.systemGestureInsetsOf(context);
            final viewPadding = MediaQuery.viewPaddingOf(context);
            final size = constraints.biggest;

            return Stack(
              fit: StackFit.expand,
              children: [
                // Layer 1: Full-screen raw Listener touch surface (never blocked while running).
                Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (event) {
                    final edge = isSystemEdgeTouch(
                      localPosition: event.localPosition,
                      size: size,
                      systemGestureInsets: gestureInsets,
                      viewPadding: viewPadding,
                    );
                    _activeScreenPointers.add(event.pointer);
                    final startedInIdle =
                        ref.read(timerControllerProvider).phase ==
                            TimerPhase.idle;
                    if (!edge && startedInIdle) {
                      _idleSwipeStarts[event.pointer] = event.localPosition;
                    }
                    controller.onPointerDown(
                      pointerId: event.pointer,
                      isSystemEdge: edge,
                    );
                  },
                  onPointerMove: (event) {
                    if (_openingHistory || _activeScreenPointers.length != 1) {
                      return;
                    }
                    final start = _idleSwipeStarts[event.pointer];
                    if (start == null) {
                      return;
                    }
                    final phase = ref.read(timerControllerProvider).phase;
                    if (phase != TimerPhase.idle &&
                        phase != TimerPhase.holding) {
                      _idleSwipeStarts.remove(event.pointer);
                      return;
                    }
                    if (isLeftSwipeGesture(
                      start: start,
                      current: event.localPosition,
                    )) {
                      _idleSwipeStarts.remove(event.pointer);
                      controller.onPointerCancel(pointerId: event.pointer);
                      _openHistoryFromSwipe();
                    }
                  },
                  onPointerUp: (event) {
                    _activeScreenPointers.remove(event.pointer);
                    _idleSwipeStarts.remove(event.pointer);
                    controller.onPointerUp(pointerId: event.pointer);
                  },
                  onPointerCancel: (event) {
                    _activeScreenPointers.remove(event.pointer);
                    _idleSwipeStarts.remove(event.pointer);
                    controller.onPointerCancel(pointerId: event.pointer);
                  },
                  child: const SizedBox.expand(),
                ),

                // Layer 2: Non-blocking readout & softly fading chrome layout.
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.space12,
                      vertical: AppTheme.space12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _FadingChromeSlot(
                          visible: !isRunning,
                          opacity: chromeOpacity,
                          duration: chromeDuration,
                          slideOffset: const Offset(0, -0.06),
                          ignorePointer: isRunning || !isIdle,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Center(
                                  child: EventPickerPill(
                                    compact: true,
                                    prefixLabel: 'Event Type - ',
                                    onBeforeOpen: isIdle
                                        ? null
                                        : () => controller.onBackPressed(),
                                  ),
                                ),
                              ),
                              ScrambleBanner(
                                interactive: isIdle,
                                onRefresh: isIdle
                                    ? () => controller.refreshScramble()
                                    : null,
                                onEdit: isIdle &&
                                        scrambleText != null &&
                                        scrambleText.isNotEmpty
                                    ? () => _openEditScrambleDialog(
                                          activeEvent,
                                          scrambleText,
                                        )
                                    : null,
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (isIdle &&
                                  lastSolve != null &&
                                  activePbTier != null &&
                                  _celebrationTrigger > 0)
                                PbCelebrationOverlay(
                                  tier: activePbTier,
                                  triggerKey: _celebrationTrigger,
                                ),
                              IgnorePointer(
                                child: TimerReadout(
                                  viewState: viewState,
                                  isNewBest: isNewBest,
                                  isPbAo5: isPbAo5,
                                  isPbAo12: isPbAo12,
                                  ao5DeltaCs: ao5DeltaCs,
                                  inlineResultActions: showInlineActions
                                      ? const SizedBox(height: 54)
                                      : null,
                                ),
                              ),
                              Center(
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 118),
                                  child: _FadingChromeSlot(
                                    visible: showInlineActions,
                                    opacity: showInlineActions ? 1.0 : 0.0,
                                    duration: reduceMotion
                                        ? Duration.zero
                                        : (showInlineActions
                                            ? const Duration(milliseconds: 280)
                                            : const Duration(milliseconds: 140)),
                                    slideOffset: const Offset(0, 0.14),
                                    ignorePointer: !showInlineActions,
                                    child: lastSolve == null
                                        ? const SizedBox.shrink()
                                        : Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              if (lastSolve.saveError !=
                                                  null) ...[
                                                GestureDetector(
                                                  onTap: () => controller
                                                      .retryLastSolveSave(),
                                                  child: Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal:
                                                          AppTheme.space12,
                                                      vertical: 6,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: AppTheme.coralWash,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        AppTheme.chipRadius,
                                                      ),
                                                      border: Border.all(
                                                        color: AppTheme.duel
                                                            .withValues(
                                                          alpha: 0.55,
                                                        ),
                                                        width: 1,
                                                      ),
                                                    ),
                                                    child: Text(
                                                      "Couldn't save solve. Tap to retry.",
                                                      style: AppTheme.labelStyle
                                                          .copyWith(
                                                        color: AppTheme.duel,
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(
                                                  height: AppTheme.space8,
                                                ),
                                              ],
                                              _InlineResultActions(
                                                penalty: lastSolve.penalty,
                                                hasComment:
                                                    commentText != null &&
                                                        commentText.isNotEmpty,
                                                onTogglePlus2: () => controller
                                                    .toggleLastSolvePenalty(
                                                  SolvePenalty.plus2,
                                                ),
                                                onToggleDnf: () => controller
                                                    .toggleLastSolvePenalty(
                                                  SolvePenalty.dnf,
                                                ),
                                                onComment: () =>
                                                    _openCommentDialog(
                                                  commentText,
                                                ),
                                                onDelete:
                                                    _handleDeleteLastSolve,
                                              ),
                                              if (commentText != null &&
                                                  commentText.isNotEmpty) ...[
                                                const SizedBox(
                                                  height: AppTheme.space8,
                                                ),
                                                IgnorePointer(
                                                  child: ConstrainedBox(
                                                    constraints:
                                                        const BoxConstraints(
                                                      maxWidth: 280,
                                                    ),
                                                    child: Text(
                                                      '"$commentText"',
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: AppTheme.labelStyle
                                                          .copyWith(
                                                        color: AppTheme
                                                            .textTertiary,
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        _FadingChromeSlot(
                          visible: isIdle,
                          opacity: isIdle ? 1.0 : 0.0,
                          duration: reduceMotion
                              ? Duration.zero
                              : (isIdle
                                  ? AppTheme.chromeEnterDuration
                                  : AppTheme.chromeExitDuration),
                          slideOffset: const Offset(0, 0.25),
                          ignorePointer: true,
                          child: const Padding(
                            padding: EdgeInsets.only(bottom: 6),
                            child: Center(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CornerCutIcon(
                                    CornerCutIconType.arrowBack,
                                    size: 12,
                                    color: AppTheme.textTertiary,
                                  ),
                                  SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      'Swipe left for history',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: AppTheme.headingFontFamily,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        fontVariations: [
                                          FontVariation.weight(600),
                                        ],
                                        letterSpacing: 0.2,
                                        color: AppTheme.textTertiary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppTheme.space4),
                        _FadingChromeSlot(
                          visible: !isRunning,
                          opacity: chromeOpacity,
                          duration: chromeDuration,
                          slideOffset: const Offset(0, 0.08),
                          ignorePointer: true,
                          child: _SessionStatsBar(
                            ao5: summary.currentAo5.stat,
                            ao12: summary.currentAo12.stat,
                            best: summary.bestSingle,
                            mean: summary.mean,
                            solveCount: activeNewestFirst.length,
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
            if (splashStreak != null)
              Positioned.fill(
                child: StreakSplashOverlay(
                  streakDays: splashStreak,
                  onDismissed: _dismissStreakSplash,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Smoothly fades and subtly slides timer chrome in/out while immediately
/// disabling hit-testing when hidden and unmounting once the exit fade ends.
class _FadingChromeSlot extends StatefulWidget {
  final bool visible;
  final double opacity;
  final Duration duration;
  final Offset slideOffset;
  final bool ignorePointer;
  final Widget child;

  const _FadingChromeSlot({
    required this.visible,
    required this.opacity,
    required this.duration,
    required this.slideOffset,
    required this.ignorePointer,
    required this.child,
  });

  @override
  State<_FadingChromeSlot> createState() => _FadingChromeSlotState();
}

class _FadingChromeSlotState extends State<_FadingChromeSlot> {
  late bool _mountedChild;

  @override
  void initState() {
    super.initState();
    _mountedChild = widget.visible;
  }

  @override
  void didUpdateWidget(covariant _FadingChromeSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible && !_mountedChild) {
      _mountedChild = true;
    } else if (!widget.visible &&
        _mountedChild &&
        widget.duration == Duration.zero) {
      _mountedChild = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_mountedChild && !widget.visible) {
      return const SizedBox.shrink();
    }

    final targetOffset = widget.visible ? Offset.zero : widget.slideOffset;
    return IgnorePointer(
      ignoring: widget.ignorePointer || !widget.visible,
      child: AnimatedSlide(
        offset: targetOffset,
        duration: widget.duration,
        curve: widget.visible ? AppTheme.motionEaseOut : AppTheme.motionRelaxed,
        child: AnimatedOpacity(
          opacity: widget.visible ? widget.opacity : 0.0,
          duration: widget.duration,
          curve:
              widget.visible ? AppTheme.motionEaseOut : AppTheme.motionRelaxed,
          onEnd: () {
            if (!widget.visible && _mountedChild && mounted) {
              setState(() => _mountedChild = false);
            }
          },
          child: widget.child,
        ),
      ),
    );
  }
}

class _CustomScrambleDialog extends ConsumerStatefulWidget {
  final WcaEvent event;
  final String initialScramble;

  const _CustomScrambleDialog({
    required this.event,
    required this.initialScramble,
  });

  @override
  ConsumerState<_CustomScrambleDialog> createState() =>
      _CustomScrambleDialogState();
}

class _CustomScrambleDialogState extends ConsumerState<_CustomScrambleDialog> {
  late final TextEditingController _controller;
  late ScrambleValidationResult _validation;
  String? _previewSvg;
  bool _validating = false;
  String? _shownError;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialScramble);
    _validation = widget.event.uses3x3Net
        ? validateAndNormalizeScramble(widget.initialScramble)
        : ScrambleValidationResult.valid(widget.initialScramble.trim());
    if (!widget.event.uses3x3Net) {
      unawaited(_refreshRemotePreview(widget.initialScramble));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _refreshRemotePreview(String raw) async {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      if (mounted) {
        setState(() => _previewSvg = null);
      }
      return;
    }
    try {
      final svg = await ref
          .read(scrambleServiceProvider)
          .validateAndDraw(widget.event, trimmed);
      if (mounted) {
        setState(() => _previewSvg = svg);
      }
    } catch (_) {
      // Final validation error is surfaced on Apply.
    }
  }

  void _onChanged(String value) {
    if (widget.event.uses3x3Net) {
      final result = validateAndNormalizeScramble(value);
      setState(() {
        _validation = result;
        if (_shownError != null) {
          _shownError = result.error;
        }
      });
    } else {
      setState(() {
        _shownError = null;
      });
    }
  }

  Future<void> _apply() async {
    final raw = _controller.text.trim();
    if (widget.event.uses3x3Net) {
      final result = validateAndNormalizeScramble(raw);
      if (!result.isValid) {
        setState(() {
          _validation = result;
          _shownError = result.error;
        });
        return;
      }
      Navigator.of(context).pop((scramble: result.normalized!, svg: null));
      return;
    }

    if (raw.isEmpty) {
      setState(() => _shownError = 'Enter a scramble first.');
      return;
    }

    setState(() {
      _validating = true;
      _shownError = null;
    });
    try {
      final svg = await ref
          .read(scrambleServiceProvider)
          .validateAndDraw(widget.event, raw);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop((scramble: raw, svg: svg));
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _validating = false;
        _shownError = error.toString().replaceFirst('ScrambleException: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final previewScramble =
        widget.event.uses3x3Net ? _validation.normalized : _controller.text.trim();
    final helperText = widget.event.uses3x3Net
        ? "Enter a 3×3 scramble using U, D, L, R, F, B with ' or 2."
        : 'Enter a valid official ${widget.event.label} scramble.';

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppTheme.screenPadding,
        vertical: AppTheme.space24,
      ),
      child: GlassPanel(
        borderRadius: AppTheme.sheetRadius,
        blur: true,
        mintBottomRim: true,
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.screenPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.event == WcaEvent.three33
                    ? 'Edit scramble'
                    : 'Edit ${widget.event.shortLabel} scramble',
                style: AppTheme.titleStyle,
              ),
              const SizedBox(height: AppTheme.space4),
              Text(helperText, style: AppTheme.labelStyle),
              const SizedBox(height: AppTheme.space16),
              GlassPanel(
                borderRadius: 16,
                diagonalSheen: false,
                height: 112,
                padding: const EdgeInsets.all(AppTheme.space12),
                child: Center(
                  child: (previewScramble != null &&
                          previewScramble.isNotEmpty)
                      ? FittedBox(
                          fit: BoxFit.scaleDown,
                          child: ScrambleNetView(
                            event: widget.event,
                            scramble: previewScramble,
                            svg: _previewSvg,
                            height: 84,
                          ),
                        )
                      : Text(
                          'Enter a valid scramble to preview',
                          textAlign: TextAlign.center,
                          style: AppTheme.labelStyle.copyWith(
                            color: AppTheme.textTertiary,
                            fontSize: 12,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: AppTheme.space12),
              TextField(
                controller: _controller,
                autofocus: true,
                autocorrect: false,
                enableSuggestions: false,
                maxLines: widget.event.layoutTier == ScrambleLayoutTier.extraLong
                    ? 5
                    : 3,
                style: AppTheme.monoBodyStyle.copyWith(
                  fontSize: 13.5,
                  height: 1.45,
                ),
                onChanged: _onChanged,
                decoration: glassInputDecoration(
                  hintText: widget.event.uses3x3Net
                      ? "R U2 F' L D B2 R' U F2 D'"
                      : 'Paste ${widget.event.label} scramble…',
                  hintStyle: AppTheme.monoDeltaStyle.copyWith(
                    color: AppTheme.textTertiary,
                  ),
                  errorText: _shownError,
                  errorMaxLines: 2,
                ),
              ),
              const SizedBox(height: AppTheme.space16),
              Row(
                children: [
                  TextButton(
                    onPressed: () {
                      _controller.clear();
                      _onChanged('');
                    },
                    child: Text(
                      'Clear',
                      style: AppTheme.labelStyle.copyWith(
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: AppTheme.space8),
                  SizedBox(
                    width: 96,
                    child: ChunkyButton(
                      height: AppTheme.minTouchTarget,
                      onPressed: _validating ? null : _apply,
                      child: const Text('Apply'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CommentDialog extends StatefulWidget {
  final String? initialComment;

  const _CommentDialog({this.initialComment});

  @override
  State<_CommentDialog> createState() => _CommentDialogState();
}

class _CommentDialogState extends State<_CommentDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialComment ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppTheme.screenPadding,
        vertical: AppTheme.space24,
      ),
      child: GlassPanel(
        borderRadius: AppTheme.sheetRadius,
        blur: true,
        mintBottomRim: true,
        constraints: const BoxConstraints(maxWidth: 400),
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Solve note', style: AppTheme.titleStyle),
            const SizedBox(height: AppTheme.space16),
            TextField(
              controller: _controller,
              autofocus: true,
              maxLines: 3,
              style: AppTheme.bodyStyle,
              textCapitalization: TextCapitalization.sentences,
              decoration: glassInputDecoration(
                hintText: 'Add a comment (e.g. PLL skip, lockup)…',
              ),
            ),
            const SizedBox(height: AppTheme.space24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: AppTheme.space8),
                SizedBox(
                  width: 96,
                  child: ChunkyButton(
                    height: AppTheme.minTouchTarget,
                    onPressed: () =>
                        Navigator.of(context).pop(_controller.text),
                    child: const Text('Save'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineResultActions extends StatelessWidget {
  final SolvePenalty penalty;
  final bool hasComment;
  final VoidCallback onTogglePlus2;
  final VoidCallback onToggleDnf;
  final VoidCallback onComment;
  final VoidCallback onDelete;

  const _InlineResultActions({
    required this.penalty,
    required this.hasComment,
    required this.onTogglePlus2,
    required this.onToggleDnf,
    required this.onComment,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final plus2Active = penalty == SolvePenalty.plus2;
    final dnfActive = penalty == SolvePenalty.dnf;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ActionPill(
          label: '+2',
          semanticsLabel: 'Toggle plus 2 penalty',
          active: plus2Active,
          activeTone: GlassTone.amber,
          activeInk: AppTheme.inspection,
          onTap: onTogglePlus2,
        ),
        const SizedBox(width: AppTheme.space8),
        _ActionPill(
          label: 'DNF',
          semanticsLabel: 'Toggle DNF penalty',
          active: dnfActive,
          activeTone: GlassTone.coral,
          activeInk: AppTheme.duel,
          onTap: onToggleDnf,
        ),
        const SizedBox(width: AppTheme.space8),
        _IconActionPill(
          icon: hasComment
              ? CornerCutIconType.commentFilled
              : CornerCutIconType.comment,
          semanticsLabel: 'Add comment',
          active: hasComment,
          tone: hasComment ? GlassTone.mint : GlassTone.neutral,
          iconColor: hasComment ? AppTheme.primary : AppTheme.textPrimary,
          onTap: onComment,
        ),
        const SizedBox(width: AppTheme.space8),
        _IconActionPill(
          icon: CornerCutIconType.delete,
          semanticsLabel: 'Delete solve',
          active: false,
          tone: GlassTone.coral,
          iconColor: AppTheme.duel,
          onTap: onDelete,
        ),
      ],
    );
  }
}

class _PillPressWrapper extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _PillPressWrapper({
    required this.child,
    required this.onTap,
  });

  @override
  State<_PillPressWrapper> createState() => _PillPressWrapperState();
}

class _PillPressWrapperState extends State<_PillPressWrapper> {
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
      scale: reduceMotion ? 1.0 : (_pressed ? 0.90 : 1.0),
      duration: Duration(milliseconds: _pressed ? 65 : 130),
      curve: AppTheme.motionSnap,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
        child: InkWell(
          onTap: widget.onTap,
          onTapDown: (_) => _setPressed(true),
          onTapUp: (_) => _setPressed(false),
          onTapCancel: () => _setPressed(false),
          borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
          child: widget.child,
        ),
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  final String label;
  final String semanticsLabel;
  final bool active;
  final GlassTone activeTone;
  final Color activeInk;
  final VoidCallback onTap;

  const _ActionPill({
    required this.label,
    required this.semanticsLabel,
    required this.active,
    required this.activeTone,
    required this.activeInk,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label: semanticsLabel,
      child: _PillPressWrapper(
        onTap: onTap,
        child: GlassPanel(
          borderRadius: AppTheme.buttonRadius,
          tone: active ? activeTone : GlassTone.neutral,
          emphasized: active,
          diagonalSheen: false,
          width: label.length <= 2 ? 54 : 60,
          height: 42,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  label,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: AppTheme.monoDeltaStyle.copyWith(
                    color: active ? activeInk : AppTheme.textPrimary,
                    fontSize: 13,
                    height: 1.0,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w600,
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

class _IconActionPill extends StatelessWidget {
  final CornerCutIconType icon;
  final String semanticsLabel;
  final bool active;
  final GlassTone tone;
  final Color iconColor;
  final VoidCallback onTap;

  const _IconActionPill({
    required this.icon,
    required this.semanticsLabel,
    required this.active,
    required this.tone,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: _PillPressWrapper(
        onTap: onTap,
        child: GlassPanel(
          borderRadius: AppTheme.buttonRadius,
          tone: tone,
          emphasized: active,
          diagonalSheen: false,
          width: 44,
          height: 42,
          child: Center(
            child: CornerCutIcon(
              icon,
              size: 18,
              color: iconColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _SessionStatsBar extends StatelessWidget {
  final FormattedStat ao5;
  final FormattedStat ao12;
  final FormattedStat best;
  final FormattedStat mean;
  final int solveCount;

  const _SessionStatsBar({
    required this.ao5,
    required this.ao12,
    required this.best,
    required this.mean,
    required this.solveCount,
  });

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      borderRadius: 18,
      mintBottomRim: !best.isMissing && !best.isDnf,
      blur: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: _MetricCell(
                  label: 'AO5',
                  value: ao5.format(),
                  isDnf: ao5.isDnf,
                ),
              ),
              Container(
                width: 1,
                height: 44,
                color: const Color(0x2E7D8D93),
              ),
              Expanded(
                child: _MetricCell(
                  label: 'AO12',
                  value: ao12.format(),
                  isDnf: ao12.isDnf,
                ),
              ),
            ],
          ),
          Container(height: 1, color: const Color(0x2E7D8D93)),
          Row(
            children: [
              Expanded(
                child: _MetricCell(
                  label: 'BEST',
                  value: best.format(),
                  isDnf: best.isDnf,
                  accent: !best.isMissing && !best.isDnf,
                ),
              ),
              Container(
                width: 1,
                height: 44,
                color: const Color(0x2E7D8D93),
              ),
              Expanded(
                child: _MetricCell(
                  label: 'MEAN',
                  value: mean.format(),
                  isDnf: mean.isDnf,
                ),
              ),
              Container(
                width: 1,
                height: 44,
                color: const Color(0x2E7D8D93),
              ),
              Expanded(
                child: _MetricCell(
                  label: 'SOLVES',
                  value: '$solveCount',
                  isDnf: false,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricCell extends StatelessWidget {
  final String label;
  final String value;
  final bool isDnf;
  final bool accent;

  const _MetricCell({
    required this.label,
    required this.value,
    required this.isDnf,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.space8,
        vertical: 7,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: AppTheme.sectionLabelStyle.copyWith(
                fontSize: 9,
                letterSpacing: 0.7,
                color: AppTheme.textTertiary,
              ),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              switchInCurve: AppTheme.motionEaseOut,
              switchOutCurve: AppTheme.motionRelaxed,
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, -0.30),
                    end: Offset.zero,
                  ).animate(anim),
                  child: child,
                ),
              ),
              child: Text(
                value,
                key: ValueKey('${label}_$value'),
                style: AppTheme.monoBodyStyle.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: isDnf
                      ? AppTheme.duel
                      : (accent ? AppTheme.primary : AppTheme.textPrimary),
                  shadows: accent
                      ? [
                          Shadow(
                            color: AppTheme.primary.withValues(alpha: 0.38),
                            blurRadius: 12,
                          ),
                        ]
                      : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
