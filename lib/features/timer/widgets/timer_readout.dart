import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/features/timer/domain/timer_state.dart';
import 'package:cornercut/features/timer/timer_providers.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

/// Displays the centered timer digits (or inline last-solve result when idle),
/// relaxed state-color & reticle cross-fades, stop-impact settle, and subtle
/// inspection 8s/12s ring pulses.
///
/// The stopwatch digits themselves stay at `0 ms` latency while running.
class TimerReadout extends StatefulWidget {
  final TimerViewState viewState;
  final Widget? topBanner;
  final bool isNewBest;
  final bool isPbAo5;
  final bool isPbAo12;
  final int? ao5DeltaCs;
  final Widget? inlineResultActions;

  const TimerReadout({
    super.key,
    required this.viewState,
    this.topBanner,
    this.isNewBest = false,
    this.isPbAo5 = false,
    this.isPbAo12 = false,
    this.ao5DeltaCs,
    this.inlineResultActions,
  });

  @override
  State<TimerReadout> createState() => _TimerReadoutState();
}

class _TimerReadoutState extends State<TimerReadout>
    with TickerProviderStateMixin {
  late final AnimationController _stopImpactController;
  late final AnimationController _alertPulseController;
  InspectionAlert? _pulseAlert;

  TimerViewState get viewState => widget.viewState;
  Widget? get topBanner => widget.topBanner;
  bool get isNewBest => widget.isNewBest;
  bool get isPbAo5 => widget.isPbAo5;
  bool get isPbAo12 => widget.isPbAo12;
  int? get ao5DeltaCs => widget.ao5DeltaCs;
  Widget? get inlineResultActions => widget.inlineResultActions;

  bool get _showingLastResult =>
      viewState.phase == TimerPhase.idle && viewState.lastSolve != null;

  @override
  void initState() {
    super.initState();
    _stopImpactController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      value: 1.0,
    );
    _alertPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(covariant TimerReadout oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldPhase = oldWidget.viewState.phase;
    final newPhase = widget.viewState.phase;

    // Trigger a crisp micro-scale settle when the clock stops on a solve.
    final justStopped = (oldPhase == TimerPhase.running ||
            oldPhase == TimerPhase.stopped) &&
        newPhase == TimerPhase.idle &&
        widget.viewState.lastSolve != null;
    if (justStopped) {
      _stopImpactController.forward(from: 0.0);
    }

    // Trigger a single clean ring pulse on 8s / 12s inspection alerts.
    final oldAlert = oldWidget.viewState.activeAlert;
    final newAlert = widget.viewState.activeAlert;
    if (newPhase == TimerPhase.inspection &&
        newAlert != null &&
        newAlert != oldAlert) {
      _pulseAlert = newAlert;
      _alertPulseController.forward(from: 0.0);
    } else if (newPhase != TimerPhase.inspection) {
      _pulseAlert = null;
    }
  }

  @override
  void dispose() {
    _stopImpactController.dispose();
    _alertPulseController.dispose();
    super.dispose();
  }

  String get _centerText {
    if (_showingLastResult) {
      final last = viewState.lastSolve!;
      return formatSingle(last.rawMs, last.penalty);
    }
    switch (viewState.phase) {
      case TimerPhase.idle:
      case TimerPhase.stopped:
        return '0.00';
      case TimerPhase.inspection:
        return _inspectionText();
      case TimerPhase.holding:
      case TimerPhase.ready:
        return viewState.inspectionEnabled ? _inspectionText() : '0.00';
      case TimerPhase.running:
        return formatElapsed(viewState.solveElapsed);
    }
  }

  String _inspectionText() {
    return switch (viewState.inspectionPenalty) {
      TimerPenalty.dnf => 'DNF',
      TimerPenalty.plus2 => '+2',
      TimerPenalty.none => '${viewState.inspectionCountdownSeconds}',
    };
  }

  Color get _centerColor {
    if (_showingLastResult) {
      return viewState.lastSolve!.penalty == SolvePenalty.dnf
          ? AppTheme.duel
          : AppTheme.textPrimary;
    }
    return switch (viewState.phase) {
      TimerPhase.idle ||
      TimerPhase.running ||
      TimerPhase.stopped =>
        AppTheme.textPrimary,
      TimerPhase.inspection => switch (viewState.inspectionPenalty) {
          TimerPenalty.dnf => AppTheme.duel,
          TimerPenalty.plus2 || TimerPenalty.none => AppTheme.inspection,
        },
      TimerPhase.holding => AppTheme.holding,
      TimerPhase.ready => AppTheme.ready,
    };
  }

  String? get _hintText {
    return switch (viewState.phase) {
      TimerPhase.idle =>
        viewState.inspectionEnabled ? 'Tap to inspect' : 'Hold to start',
      TimerPhase.inspection => 'Touch and hold',
      TimerPhase.holding => 'Keep holding',
      TimerPhase.ready => 'Release',
      TimerPhase.running || TimerPhase.stopped => null,
    };
  }

  Color get _hintColor {
    return switch (viewState.phase) {
      TimerPhase.ready => AppTheme.primary,
      TimerPhase.holding => AppTheme.duel.withValues(alpha: 0.85),
      _ => AppTheme.textMuted,
    };
  }

  String? get _alertText {
    if (viewState.phase != TimerPhase.inspection) {
      return null;
    }
    return switch (viewState.activeAlert) {
      InspectionAlert.eightSeconds => '8 seconds',
      InspectionAlert.twelveSeconds => '12 seconds',
      null => null,
    };
  }

  String get _semanticsLabel {
    final hint = _hintText;
    if (hint == null) {
      return 'Timer $_centerText';
    }
    return 'Timer $_centerText. $hint';
  }

  @override
  Widget build(BuildContext context) {
    final hint = _hintText;
    final alert = _alertText;
    final phase = viewState.phase;
    final isArmed = phase == TimerPhase.holding || phase == TimerPhase.ready;
    final showReticles = phase == TimerPhase.holding || phase == TimerPhase.ready;
    final showIdleInstrument = phase == TimerPhase.idle && !_showingLastResult;
    final isReady = phase == TimerPhase.ready;
    final reticleColor = isReady
        ? AppTheme.primary
        : AppTheme.duel.withValues(alpha: 0.40);
    final digitsStyle = AppTheme.timerStyle.copyWith(
      color: _centerColor,
      shadows: switch (phase) {
        TimerPhase.idle => [
            Shadow(
              color: AppTheme.primary.withValues(alpha: 0.14),
              blurRadius: 28,
            ),
          ],
        TimerPhase.ready => [
            Shadow(
              color: AppTheme.primary.withValues(alpha: 0.35),
              blurRadius: 30,
            ),
          ],
        TimerPhase.holding => [
            Shadow(
              color: AppTheme.duel.withValues(alpha: 0.25),
              blurRadius: 24,
            ),
          ],
        _ => null,
      },
    );
    final isPlus2Result = _showingLastResult &&
        viewState.lastSolve!.penalty == SolvePenalty.plus2 &&
        _centerText.endsWith('+');
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final styleDuration = reduceMotion || phase == TimerPhase.running
        ? Duration.zero
        : const Duration(milliseconds: 140);
    final chromeDuration = reduceMotion
        ? Duration.zero
        : (phase == TimerPhase.running
            ? AppTheme.chromeExitDuration
            : AppTheme.chromeEnterDuration);
    final beatPrevAo5 =
        _showingLastResult && ao5DeltaCs != null && ao5DeltaCs! < 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: AnimatedOpacity(
                opacity: showIdleInstrument ? 1.0 : 0.0,
                duration: chromeDuration,
                curve: AppTheme.motionRelaxed,
                child: const CustomPaint(
                  painter: _IdleInstrumentReticlePainter(),
                ),
              ),
            ),
            IgnorePointer(
              child: AnimatedOpacity(
                opacity: isReady ? 1.0 : 0.0,
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                curve: AppTheme.motionEaseOut,
                child: Center(
                  child: Container(
                    width: constraints.maxWidth * 0.72,
                    height: constraints.maxWidth * 0.72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppTheme.primary.withValues(alpha: 0.18),
                          AppTheme.primary.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (!reduceMotion && _pulseAlert != null)
              IgnorePointer(
                child: AnimatedBuilder(
                  animation: _alertPulseController,
                  builder: (context, _) {
                    final t = _alertPulseController.value;
                    if (t >= 1.0) {
                      return const SizedBox.shrink();
                    }
                    return CustomPaint(
                      painter: _InspectionAlertRingPainter(
                        progress: t,
                        isTwelveSeconds:
                            _pulseAlert == InspectionAlert.twelveSeconds,
                      ),
                    );
                  },
                ),
              ),
            IgnorePointer(
              child: AnimatedOpacity(
                opacity: showReticles ? 1.0 : 0.0,
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 160),
                curve: AppTheme.motionRelaxed,
                child: CustomPaint(
                  painter: _CornerReticlePainter(
                    color: reticleColor,
                    strokeWidth: isReady ? 2.2 : 1.6,
                  ),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (topBanner != null)
                  AnimatedOpacity(
                    opacity: isArmed ? 0.28 : 1.0,
                    duration: chromeDuration,
                    curve: AppTheme.motionRelaxed,
                    child: topBanner!,
                  ),
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedSwitcher(
                            duration: reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 220),
                            switchInCurve: AppTheme.motionEaseOut,
                            switchOutCurve: AppTheme.motionRelaxed,
                            transitionBuilder: (child, anim) => FadeTransition(
                              opacity: anim,
                              child: ScaleTransition(
                                scale: Tween<double>(begin: 0.90, end: 1.0)
                                    .animate(anim),
                                child: child,
                              ),
                            ),
                            child: (_showingLastResult &&
                                    (isNewBest || isPbAo5 || isPbAo12))
                                ? Padding(
                                    key: const ValueKey('pb_badges'),
                                    padding: const EdgeInsets.only(
                                      bottom: AppTheme.space12,
                                    ),
                                    child: Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      alignment: WrapAlignment.center,
                                      children: [
                                        if (isNewBest)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: AppTheme.space12,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppTheme.mintWash,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                AppTheme.chipRadius,
                                              ),
                                              border: Border.all(
                                                color: AppTheme.primary
                                                    .withValues(alpha: 0.55),
                                                width: 1,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Lottie.asset(
                                                  AppTheme.newBestLottie,
                                                  width: 18,
                                                  height: 18,
                                                  repeat: false,
                                                  animate: !reduceMotion,
                                                ),
                                                const SizedBox(
                                                  width: AppTheme.space4 + 2,
                                                ),
                                                Text(
                                                  'New best',
                                                  style: AppTheme.labelStyle
                                                      .copyWith(
                                                    color: AppTheme.primary,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        if (isPbAo5)
                                          const _PbChip(
                                            label: 'PB Ao5',
                                            color: AppTheme.streak,
                                            wash: AppTheme.amberWash,
                                          ),
                                        if (isPbAo12)
                                          const _PbChip(
                                            label: 'PB Ao12',
                                            color: AppTheme.primary,
                                            wash: AppTheme.mintWash,
                                          ),
                                      ],
                                    ),
                                  )
                                : const SizedBox.shrink(
                                    key: ValueKey('pb_badges_empty'),
                                  ),
                          ),
                          AnimatedBuilder(
                            animation: _stopImpactController,
                            builder: (context, child) {
                              if (reduceMotion) {
                                return child!;
                              }
                              final t = AppTheme.motionEaseOut.transform(
                                _stopImpactController.value,
                              );
                              final stopScale =
                                  _stopImpactController.value < 1.0
                                      ? 1.045 - (0.045 * t)
                                      : 1.0;
                              return Transform.scale(
                                scale: stopScale,
                                child: child,
                              );
                            },
                            child: AnimatedScale(
                              scale: reduceMotion
                                  ? 1.0
                                  : (isReady ? 1.035 : 1.0),
                              duration: const Duration(milliseconds: 140),
                              curve: AppTheme.motionEaseOut,
                              child: Semantics(
                                label: _semanticsLabel,
                                excludeSemantics: phase == TimerPhase.running,
                                child: AnimatedDefaultTextStyle(
                                  duration: styleDuration,
                                  curve: AppTheme.motionRelaxed,
                                  style: digitsStyle,
                                  child: isPlus2Result
                                      ? Text.rich(
                                          TextSpan(
                                            children: [
                                              TextSpan(
                                                text: _centerText.substring(
                                                  0,
                                                  _centerText.length - 1,
                                                ),
                                                style: AppTheme.timerStyle,
                                              ),
                                              TextSpan(
                                                text: '+',
                                                style: AppTheme.timerStyle
                                                    .copyWith(
                                                  color: AppTheme.inspection,
                                                ),
                                              ),
                                            ],
                                          ),
                                          maxLines: 1,
                                        )
                                      : Text(
                                          _centerText,
                                          maxLines: 1,
                                        ),
                                ),
                              ),
                            ),
                          ),
                          if (beatPrevAo5 && !reduceMotion)
                            AnimatedBuilder(
                              animation: _stopImpactController,
                              builder: (context, _) {
                                final t = AppTheme.motionEaseOut.transform(
                                  _stopImpactController.value,
                                );
                                final width = 180.0 * t;
                                final alpha =
                                    ((1.0 - t) * 0.85).clamp(0.0, 1.0);
                                if (alpha <= 0.01) {
                                  return const SizedBox.shrink();
                                }
                                return Container(
                                  margin: const EdgeInsets.only(top: 6),
                                  width: width,
                                  height: 1.5,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        AppTheme.primary.withValues(alpha: 0.0),
                                        AppTheme.primary
                                            .withValues(alpha: alpha),
                                        AppTheme.primary.withValues(alpha: 0.0),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          AnimatedSwitcher(
                            duration: reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 260),
                            switchInCurve: AppTheme.motionEaseOut,
                            switchOutCurve: AppTheme.motionRelaxed,
                            transitionBuilder: (child, anim) => FadeTransition(
                              opacity: anim,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0, 0.25),
                                  end: Offset.zero,
                                ).animate(anim),
                                child: child,
                              ),
                            ),
                            child: (_showingLastResult && ao5DeltaCs != null)
                                ? Padding(
                                    key: ValueKey('delta_$ao5DeltaCs'),
                                    padding: const EdgeInsets.only(
                                      top: AppTheme.space8,
                                    ),
                                    child: Text(
                                      '${formatSignedCentiseconds(ao5DeltaCs!)} vs prev Ao5',
                                      style: AppTheme.monoDeltaStyle.copyWith(
                                        color: ao5DeltaCs! < 0
                                            ? AppTheme.primary
                                            : (ao5DeltaCs! > 0
                                                ? AppTheme.duel
                                                : AppTheme.textMuted),
                                      ),
                                    ),
                                  )
                                : const SizedBox.shrink(
                                    key: ValueKey('delta_empty'),
                                  ),
                          ),
                          if (_showingLastResult &&
                              inlineResultActions != null) ...[
                            const SizedBox(height: AppTheme.space16),
                            inlineResultActions!,
                          ],
                          AnimatedSwitcher(
                            duration: reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 140),
                            switchInCurve: AppTheme.motionEaseOut,
                            switchOutCurve: AppTheme.motionRelaxed,
                            child: hint != null
                                ? Padding(
                                    key: ValueKey('hint_$hint'),
                                    padding: const EdgeInsets.only(
                                      top: AppTheme.space12,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          hint,
                                          textAlign: TextAlign.center,
                                          style: AppTheme.labelStyle.copyWith(
                                            color: _hintColor,
                                            letterSpacing:
                                                isReady ? 0.6 : 0.15,
                                            fontWeight: isReady
                                                ? FontWeight.w800
                                                : FontWeight.w600,
                                          ),
                                        ),
                                        if (showIdleInstrument) ...[
                                          const SizedBox(height: 6),
                                          Container(
                                            width: 64,
                                            height: 1,
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [
                                                  AppTheme.primary
                                                      .withValues(alpha: 0.0),
                                                  AppTheme.primary
                                                      .withValues(alpha: 0.42),
                                                  AppTheme.primary
                                                      .withValues(alpha: 0.0),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  )
                                : const SizedBox.shrink(
                                    key: ValueKey('hint_empty'),
                                  ),
                          ),
                          AnimatedSwitcher(
                            duration: reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 180),
                            switchInCurve: AppTheme.motionEaseOut,
                            switchOutCurve: AppTheme.motionRelaxed,
                            child: alert != null
                                ? Padding(
                                    key: ValueKey('alert_$alert'),
                                    padding: const EdgeInsets.only(
                                      top: AppTheme.space12,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppTheme.space12,
                                        vertical: AppTheme.space4 + 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.inspectWash,
                                        borderRadius: BorderRadius.circular(
                                          AppTheme.chipRadius,
                                        ),
                                        border: Border.all(
                                          color: AppTheme.inspection
                                              .withValues(alpha: 0.55),
                                          width: 1,
                                        ),
                                      ),
                                      child: Text(
                                        alert,
                                        textAlign: TextAlign.center,
                                        style: AppTheme.monoDeltaStyle.copyWith(
                                          color: AppTheme.inspection,
                                        ),
                                      ),
                                    ),
                                  )
                                : const SizedBox.shrink(
                                    key: ValueKey('alert_empty'),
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
        );
      },
    );
  }
}

/// Finite, non-distracting expanding ring emitted at 8s (amber) and 12s
/// (amber + coral double ring) during WCA inspection.
class _InspectionAlertRingPainter extends CustomPainter {
  final double progress;
  final bool isTwelveSeconds;

  const _InspectionAlertRingPainter({
    required this.progress,
    required this.isTwelveSeconds,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = (size.shortestSide * 0.54).clamp(110.0, 220.0);
    final eased = AppTheme.motionEaseOut.transform(progress);
    final alpha = ((1.0 - progress) * 0.65).clamp(0.0, 1.0);
    final primaryColor = isTwelveSeconds ? AppTheme.duel : AppTheme.inspection;

    canvas.drawCircle(
      center,
      46.0 + maxR * eased,
      Paint()
        ..color = primaryColor.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2 * (1.0 - eased * 0.5),
    );

    if (isTwelveSeconds && progress > 0.14) {
      final t2 = ((progress - 0.14) / 0.86).clamp(0.0, 1.0);
      final e2 = AppTheme.motionEaseOut.transform(t2);
      canvas.drawCircle(
        center,
        38.0 + maxR * 0.88 * e2,
        Paint()
          ..color = AppTheme.inspection.withValues(alpha: (1.0 - t2) * 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _InspectionAlertRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.isTwelveSeconds != isTwelveSeconds;
}

class _PbChip extends StatelessWidget {
  final String label;
  final Color color;
  final Color wash;

  const _PbChip({
    required this.label,
    required this.color,
    required this.wash,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.space8 + 2,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: wash,
        borderRadius: BorderRadius.circular(AppTheme.chipRadius),
        border: Border.all(
          color: color.withValues(alpha: 0.5),
          width: 1,
        ),
      ),
      child: Text(
        label,
        style: AppTheme.monoDeltaStyle.copyWith(
          fontSize: 11,
          color: color,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

/// Precision concentric optical rings and subtle corner brackets shown
/// behind the idle `0.00` readout. Hidden completely while running.
class _IdleInstrumentReticlePainter extends CustomPainter {
  const _IdleInstrumentReticlePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseR = (size.shortestSide * 0.37).clamp(80.0, 148.0);

    // Subtle concentric optical rings
    final ringPaintOuter = Paint()
      ..color = AppTheme.primary.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    final ringPaintInner = Paint()
      ..color = AppTheme.primary.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    canvas.drawCircle(center, baseR, ringPaintOuter);
    canvas.drawCircle(center, baseR * 0.72, ringPaintInner);

    // Soft dashed outer tick ring
    final dashPaint = Paint()
      ..color = AppTheme.primary.withValues(alpha: 0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    for (int i = 0; i < 36; i++) {
      final start = (i * 10.0) * 0.017453292519943295;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: baseR * 0.86),
        start,
        0.075,
        false,
        dashPaint,
      );
    }

    // Whisper-subtle optical corner frame around the digits
    final frameW = (size.width * 0.82).clamp(220.0, 320.0);
    final frameH = (size.height * 0.42).clamp(160.0, 210.0);
    final rect = Rect.fromCenter(
      center: center,
      width: frameW,
      height: frameH,
    );
    const double arm = 22;
    final bracketPaint = Paint()
      ..color = AppTheme.primary.withValues(alpha: 0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..strokeCap = StrokeCap.square;

    final path = Path()
      ..moveTo(rect.left, rect.top + arm)
      ..lineTo(rect.left, rect.top)
      ..lineTo(rect.left + arm, rect.top)
      ..moveTo(rect.right - arm, rect.top)
      ..lineTo(rect.right, rect.top)
      ..lineTo(rect.right, rect.top + arm)
      ..moveTo(rect.left, rect.bottom - arm)
      ..lineTo(rect.left, rect.bottom)
      ..lineTo(rect.left + arm, rect.bottom)
      ..moveTo(rect.right - arm, rect.bottom)
      ..lineTo(rect.right, rect.bottom)
      ..lineTo(rect.right, rect.bottom - arm);
    canvas.drawPath(path, bracketPaint);
  }

  @override
  bool shouldRepaint(covariant _IdleInstrumentReticlePainter oldDelegate) =>
      false;
}

/// Precision L-shaped corner brackets shown during holding and ready states.
class _CornerReticlePainter extends CustomPainter {
  final Color color;
  final double strokeWidth;

  const _CornerReticlePainter({
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const double arm = 22;
    const double radius = 8;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;

    final path = Path()
      ..moveTo(0, arm)
      ..lineTo(0, radius)
      ..quadraticBezierTo(0, 0, radius, 0)
      ..lineTo(arm, 0)
      ..moveTo(w - arm, 0)
      ..lineTo(w - radius, 0)
      ..quadraticBezierTo(w, 0, w, radius)
      ..lineTo(w, arm)
      ..moveTo(0, h - arm)
      ..lineTo(0, h - radius)
      ..quadraticBezierTo(0, h, radius, h)
      ..lineTo(arm, h)
      ..moveTo(w - arm, h)
      ..lineTo(w - radius, h)
      ..quadraticBezierTo(w, h, w, h - radius)
      ..lineTo(w, h - arm);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CornerReticlePainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
  }
}
