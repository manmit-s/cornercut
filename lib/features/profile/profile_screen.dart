import 'package:chronospin/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Profile screen (Task 8 navigation target; full implementation in Task 9).
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        child: Center(
          child: Text('Profile', style: AppTheme.titleStyle),
        ),
      ),
    );
  }
}
