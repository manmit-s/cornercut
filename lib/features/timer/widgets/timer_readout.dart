import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/core/utils/time_formatter.dart';
import 'package:chronospin/features/timer/domain/timer_state.dart';
import 'package:chronospin/features/timer/timer_providers.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

/// Displays the centered timer digits (or inline last-solve result when idle),
/// instant state colour, corner reticle brackets (holding/ready only), and hint.
///
/// While `running`, renders pure void + digits only (`0 ms` cut).
class TimerReadout extends StatelessWidget {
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

  bool get _showingLastResult =>
      viewState.phase == TimerPhase.idle && viewState.lastSolve != null;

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
    final reticleColor = phase == TimerPhase.ready
        ? AppTheme.primary
        : AppTheme.duel.withValues(alpha: 0.40);
    final isPlus2Result = _showingLastResult &&
        viewState.lastSolve!.penalty == SolvePenalty.plus2 &&
        _centerText.endsWith('+');
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          fit: StackFit.expand,
          children: [
            if (phase == TimerPhase.ready)
              Center(
                child: Container(
                  width: constraints.maxWidth * 0.72,
                  height: constraints.maxWidth * 0.72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppTheme.primary.withValues(alpha: 0.11),
                        AppTheme.primary.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            if (showReticles)
              IgnorePointer(
                child: CustomPaint(
                  painter: _CornerReticlePainter(
                    color: reticleColor,
                    strokeWidth: phase == TimerPhase.ready ? 2.2 : 1.6,
                  ),
                ),
              ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (topBanner != null)
                  Opacity(
                    opacity: isArmed ? 0.35 : 1.0,
                    child: topBanner!,
                  ),
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_showingLastResult &&
                              (isNewBest || isPbAo5 || isPbAo12)) ...[
                            Wrap(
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
                                      borderRadius: BorderRadius.circular(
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
                                          style: AppTheme.labelStyle.copyWith(
                                            color: AppTheme.primary,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                if (isPbAo5)
                                  _PbChip(
                                    label: 'PB Ao5',
                                    color: AppTheme.streak,
                                    wash: AppTheme.amberWash,
                                  ),
                                if (isPbAo12)
                                  _PbChip(
                                    label: 'PB Ao12',
                                    color: AppTheme.primary,
                                    wash: AppTheme.mintWash,
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppTheme.space12),
                          ],
                          Semantics(
                            label: _semanticsLabel,
                            excludeSemantics: phase == TimerPhase.running,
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
                                          style: AppTheme.timerStyle.copyWith(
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
                                    style: AppTheme.timerStyle
                                        .copyWith(color: _centerColor),
                                  ),
                          ),
                          if (_showingLastResult && ao5DeltaCs != null) ...[
                            const SizedBox(height: AppTheme.space8),
                            Text(
                              '${formatSignedCentiseconds(ao5DeltaCs!)} vs prev Ao5',
                              style: AppTheme.monoDeltaStyle.copyWith(
                                color: ao5DeltaCs! < 0
                                    ? AppTheme.primary
                                    : (ao5DeltaCs! > 0
                                        ? AppTheme.duel
                                        : AppTheme.textMuted),
                              ),
                            ),
                          ],
                          if (_showingLastResult &&
                              inlineResultActions != null) ...[
                            const SizedBox(height: AppTheme.space16),
                            inlineResultActions!,
                          ],
                          if (hint != null) ...[
                            const SizedBox(height: AppTheme.space12),
                            Text(
                              hint,
                              textAlign: TextAlign.center,
                              style: AppTheme.labelStyle.copyWith(
                                color: _hintColor,
                                letterSpacing:
                                    phase == TimerPhase.ready ? 0.6 : 0.1,
                                fontWeight: phase == TimerPhase.ready
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                              ),
                            ),
                          ],
                          if (alert != null) ...[
                            const SizedBox(height: AppTheme.space12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppTheme.space12,
                                vertical: AppTheme.space4 + 1,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.inspectWash,
                                borderRadius:
                                    BorderRadius.circular(AppTheme.chipRadius),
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
                          ],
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
