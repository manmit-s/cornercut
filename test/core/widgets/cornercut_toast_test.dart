import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/core/widgets/cornercut_toast.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  tearDown(CornerCutToast.dismissImmediately);

  testWidgets('CornerCutToast auto-dismisses after duration even with an action', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () {
                  CornerCutToast.show(
                    context,
                    message: 'Solve deleted',
                    tone: CornerCutToastTone.danger,
                    actionLabel: 'Undo',
                    onAction: () {},
                  );
                },
                child: const Text('Show'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Solve deleted'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);

    // Still visible before 2.8s expires
    await tester.pump(const Duration(milliseconds: 1500));
    expect(find.text('Solve deleted'), findsOneWidget);

    // Past 2.8s + 200ms exit animation -> completely gone
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Solve deleted'), findsNothing);
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('tapping action fires callback and dismisses toast promptly', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () {
                  CornerCutToast.show(
                    context,
                    message: 'Solve deleted',
                    tone: CornerCutToastTone.danger,
                    actionLabel: 'Undo',
                    onAction: () => tapped = true,
                  );
                },
                child: const Text('Show'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Undo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(tapped, isTrue);
    expect(find.text('Solve deleted'), findsNothing);
  });
}
