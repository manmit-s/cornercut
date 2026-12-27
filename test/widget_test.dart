import 'package:chronospin/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('ChronoSpinApp renders placeholder Home screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: ChronoSpinApp()));

    expect(find.text('ChronoSpin'), findsOneWidget);
    expect(find.text('Start solving'), findsOneWidget);
  });
}
