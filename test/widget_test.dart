import 'package:chronospin/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';

void main() {
  testWidgets('CornerCutApp renders placeholder Home screen with Lottie assets', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: CornerCutApp()));
    await tester.pump();

    expect(find.text('CornerCut'), findsOneWidget);
    expect(find.text('Start solving'), findsOneWidget);
    expect(find.byType(Lottie), findsNWidgets(2));
  });
}
