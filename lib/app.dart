import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/features/home/home_screen.dart';
import 'package:cornercut/features/launch/launch_splash_overlay.dart';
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

/// Root widget for CornerCut.
class CornerCutApp extends StatelessWidget {
  final bool showLaunchSplash;

  const CornerCutApp({
    super.key,
    this.showLaunchSplash = true,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CornerCut',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: LaunchSplashGate(
        enabled: showLaunchSplash,
        child: const HomeScreen(),
      ),
    );
  }
}
