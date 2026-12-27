import 'package:chronospin/app.dart';
import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/core/utils/time_formatter.dart';
import 'package:chronospin/core/widgets/chunky_button.dart';
import 'package:chronospin/features/timer/timer_providers.dart';
import 'package:chronospin/features/timer/timer_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Post-solve Result screen (placeholder shell wired in Task 6; full stats/penalties/undo in Task 7).
class ResultScreen extends StatelessWidget {
  final StoppedSolvePayload solvePayload;

  const ResultScreen({
    super.key,
    required this.solvePayload,
  });

  @override
  Widget build(BuildContext context) {
    final formatted = formatSingle(solvePayload.rawMs, solvePayload.penalty);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Text(
                formatted,
                textAlign: TextAlign.center,
                style: AppTheme.resultStyle,
              ),
              const SizedBox(height: AppTheme.space16),
              Text(
                solvePayload.scramble,
                textAlign: TextAlign.center,
                style: AppTheme.labelStyle.copyWith(
                  fontFamily: AppTheme.monoFontFamily,
                ),
              ),
              if (solvePayload.saveError != null) ...[
                const SizedBox(height: AppTheme.space16),
                Text(
                  "Couldn't save this solve. Try again.",
                  textAlign: TextAlign.center,
                  style: AppTheme.labelStyle.copyWith(color: AppTheme.holding),
                ),
              ],
              const Spacer(),
              ChunkyButton(
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    buildAppRoute(const TimerScreen()),
                  );
                },
                child: const Text('Next solve'),
              ),
              const SizedBox(height: AppTheme.space8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
