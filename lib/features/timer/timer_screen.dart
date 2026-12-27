import 'dart:math' as math;

import 'package:chronospin/app.dart';
import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/core/utils/time_formatter.dart';
import 'package:chronospin/features/timer/domain/timer_state.dart';
import 'package:chronospin/features/timer/result_screen.dart';
import 'package:chronospin/features/timer/timer_providers.dart';
import 'package:chronospin/features/timer/widgets/scramble_banner.dart';
import 'package:chronospin/features/timer/widgets/timer_readout.dart';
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

/// Full-screen touch gesture Rubik's cube timer (`SPEC.md` §5, `UI-FLOW.md` §4).
class TimerScreen extends ConsumerStatefulWidget {
  const TimerScreen({super.key});

  @override
  ConsumerState<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends ConsumerState<TimerScreen>
    with WidgetsBindingObserver {
  bool _backgroundDialogOpen = false;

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
        return AlertDialog(
          backgroundColor: AppTheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
          ),
          title: Text('Solve interrupted', style: AppTheme.titleStyle),
          content: Text(
            'CornerCut moved to the background during this solve ($formatted). Keep or discard this time?',
            style: AppTheme.bodyStyle.copyWith(color: AppTheme.textMuted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                'Discard',
                style: AppTheme.bodyStyle.copyWith(color: AppTheme.holding),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                'Keep',
                style: AppTheme.bodyStyle.copyWith(color: AppTheme.primary),
              ),
            ),
          ],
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

      final completed = next.completedSolve;
      if (completed != null && previous?.completedSolve != completed) {
        controller.acknowledgeNavigation();
        if (mounted) {
          Navigator.of(context).pushReplacement(
            buildAppRoute(ResultScreen(solvePayload: completed)),
          );
        }
      }
    });

    final viewState = ref.watch(timerControllerProvider);
    final isRunning = viewState.phase == TimerPhase.running;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          return;
        }
        controller.onBackPressed();
      },
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            final gestureInsets = MediaQuery.systemGestureInsetsOf(context);
            final viewPadding = MediaQuery.viewPaddingOf(context);
            final size = constraints.biggest;

            return Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (event) {
                final edge = isSystemEdgeTouch(
                  localPosition: event.localPosition,
                  size: size,
                  systemGestureInsets: gestureInsets,
                  viewPadding: viewPadding,
                );
                controller.onPointerDown(
                  pointerId: event.pointer,
                  isSystemEdge: edge,
                );
              },
              onPointerUp: (event) {
                controller.onPointerUp(pointerId: event.pointer);
              },
              onPointerCancel: (event) {
                controller.onPointerCancel(pointerId: event.pointer);
              },
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.screenPadding),
                  child: TimerReadout(
                    viewState: viewState,
                    topBanner: isRunning
                        ? null
                        : const Padding(
                            padding: EdgeInsets.only(top: AppTheme.space16),
                            child: ScrambleBanner(),
                          ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
