import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/core/utils/time_formatter.dart';
import 'package:chronospin/features/timer/domain/timer_state.dart';
import 'package:chronospin/features/timer/timer_providers.dart';
import 'package:material_ui/material_ui.dart';

/// Displays the centered timer digits, instant state colour, and text hint (`UI-FLOW.md` §4).
class TimerReadout extends StatelessWidget {
  final TimerViewState viewState;
  final Widget? topBanner;

  const TimerReadout({
    super.key,
    required this.viewState,
    this.topBanner,
  });

  String get _centerText {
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
    return switch (viewState.phase) {
      TimerPhase.idle ||
      TimerPhase.running ||
      TimerPhase.stopped =>
        AppTheme.textPrimary,
      TimerPhase.inspection => AppTheme.inspection,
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

    return LayoutBuilder(
      builder: (context, constraints) {
        return Semantics(
          label: _semanticsLabel,
          excludeSemantics: viewState.phase == TimerPhase.running,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: topBanner == null
                      ? const SizedBox.shrink()
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: constraints.maxWidth,
                            ),
                            child: topBanner!,
                          ),
                        ),
                ),
              ),
              Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _centerText,
                    maxLines: 1,
                    style: AppTheme.timerStyle.copyWith(color: _centerColor),
                  ),
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: (hint == null && alert == null)
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(top: AppTheme.space16),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.topCenter,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (hint != null)
                                  Text(
                                    hint,
                                    textAlign: TextAlign.center,
                                    style: AppTheme.labelStyle,
                                  ),
                                if (alert != null) ...[
                                  const SizedBox(height: AppTheme.space8),
                                  Text(
                                    alert,
                                    textAlign: TextAlign.center,
                                    style: AppTheme.bodyStyle.copyWith(
                                      color: AppTheme.inspection,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
