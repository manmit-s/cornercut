import 'package:chronospin/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Phase 1 Home screen (placeholder shell wired in Task 3; full stats/history in Task 8).
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('ChronoSpin', style: AppTheme.titleStyle),
                  IconButton(
                    onPressed: null,
                    tooltip: 'Profile',
                    icon: const Icon(Icons.person_outline),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                'No solves yet. Your times will show up here.',
                textAlign: TextAlign.center,
                style: AppTheme.labelStyle,
              ),
              const Spacer(),
              FilledButton(
                onPressed: () {},
                child: const Text('Start solving'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
