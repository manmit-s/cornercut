import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/features/home/home_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Builds a 150 ms fade page route that respects the system's reduced-motion setting.
Route<T> buildAppRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: AppTheme.routeFadeDuration,
    reverseTransitionDuration: AppTheme.routeFadeDuration,
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.disableAnimationsOf(context)) {
        return child;
      }
      return FadeTransition(opacity: animation, child: child);
    },
  );
}

/// Root widget for ChronoSpin.
class ChronoSpinApp extends StatelessWidget {
  const ChronoSpinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ChronoSpin',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const HomeScreen(),
    );
  }
}
