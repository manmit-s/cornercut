import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/features/timer/widgets/pb_celebration_overlay.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final tier in PbTier.values) {
    testWidgets('PbCelebrationOverlay animates and settles cleanly for $tier', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: PbCelebrationOverlay(
              tier: tier,
              triggerKey: 1,
            ),
          ),
        ),
      );

      // Active mid-animation CustomPaint
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(CustomPaint), findsWidgets);

      // Finishes cleanly without hanging
      await tester.pumpAndSettle();
    });
  }

  testWidgets('PbCelebrationOverlay honors reduced motion', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: const Scaffold(
          body: PbCelebrationOverlay(
            tier: PbTier.single,
            triggerKey: 1,
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 200));
    expect(
      find.descendant(
        of: find.byType(PbCelebrationOverlay),
        matching: find.byType(CustomPaint),
      ),
      findsNothing,
    );
  });
}
