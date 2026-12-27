import 'package:chronospin/app.dart';
import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/core/widgets/chunky_button.dart';
import 'package:chronospin/features/timer/widgets/scramble_banner.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

/// Phase 1 Home screen (placeholder shell updated for CornerCut; full Drift data in Task 8).
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text('CornerCut', style: AppTheme.titleStyle),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.space8,
                      vertical: AppTheme.space8 / 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Lottie.asset(
                          AppTheme.streakFlameLottie,
                          width: AppTheme.space24,
                          height: AppTheme.space24,
                          animate: !reduceMotion,
                        ),
                        const SizedBox(width: AppTheme.space8 / 2),
                        Text(
                          '0',
                          style: AppTheme.monoBodyStyle.copyWith(
                            color: AppTheme.streak,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppTheme.space8),
                  Semantics(
                    button: true,
                    label: 'Profile',
                    child: SizedBox(
                      width: AppTheme.minTouchTarget,
                      height: AppTheme.minTouchTarget,
                      child: Center(
                        child: CircleAvatar(
                          radius: AppTheme.space16,
                          backgroundColor: AppTheme.surfaceRaised,
                          child: Text(
                            'C',
                            style: AppTheme.bodyStyle,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.space24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.space16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Current Ao5', style: AppTheme.labelStyle),
                      const SizedBox(height: AppTheme.space8),
                      Text('--', style: AppTheme.heroStatStyle),
                      const SizedBox(height: AppTheme.space8),
                      Text(
                        '5 more solves for your first Ao5',
                        style: AppTheme.labelStyle,
                      ),
                      const SizedBox(height: AppTheme.space16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Best single', style: AppTheme.labelStyle),
                          Text('--', style: AppTheme.monoBodyStyle),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Lottie.asset(
                    AppTheme.emptyStateLottie,
                    width: 88,
                    height: 88,
                    animate: !reduceMotion,
                  ),
                  const SizedBox(height: AppTheme.space8),
                  Text(
                    'No solves yet. Your times will show up here.',
                    textAlign: TextAlign.center,
                    style: AppTheme.labelStyle,
                  ),
                ],
              ),
              const Spacer(),
              ChunkyButton(
                onPressed: () {
                  Navigator.of(context).push(
                    buildAppRoute(const _PlaceholderTimerPreview()),
                  );
                },
                child: const Text('Start solving'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Temporary placeholder Timer route for Task 5 scramble verification until Task 6.
class _PlaceholderTimerPreview extends StatelessWidget {
  const _PlaceholderTimerPreview();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Timer')),
      body: const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(AppTheme.screenPadding),
          child: Column(
            children: [
              ScrambleBanner(),
              Spacer(),
              Text('0.00', style: AppTheme.timerStyle),
              Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
