import 'dart:async';

import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/features/timer/domain/scramble_service.dart';
import 'package:chronospin/features/timer/scramble_providers.dart';
import 'package:chronospin/features/timer/widgets/scramble_banner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _ToggleFailScrambleService implements ScrambleService {
  bool shouldFail = true;

  @override
  Future<String> next3x3() async {
    if (shouldFail) {
      throw const ScrambleException('Failed');
    }
    return "R U2 F' L D B2 R' U F2 D'";
  }
}

void main() {
  testWidgets('ScrambleBanner shows loading, error with Try again, and recovers on retry', (
    tester,
  ) async {
    final service = _ToggleFailScrambleService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          rawScrambleServiceProvider.overrideWithValue(service),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: Center(child: ScrambleBanner()),
          ),
        ),
      ),
    );

    // Initially loading or settles into error
    await tester.pumpAndSettle();
    expect(find.text("Couldn't create a scramble."), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);

    // Recover when retry tapped
    service.shouldFail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't create a scramble."), findsNothing);
    expect(
      find.text("R  U2  F'  L  D\nB2  R'  U  F2  D'"),
      findsOneWidget,
    );
  });

  testWidgets('ScrambleBanner shows Getting scramble… while loading', (
    tester,
  ) async {
    final completer = Completer<String>();
    final pendingService = _PendingScrambleService(completer);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          rawScrambleServiceProvider.overrideWithValue(pendingService),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: Center(child: ScrambleBanner()),
          ),
        ),
      ),
    );

    expect(find.text('Getting scramble…'), findsOneWidget);

    completer.complete("R U R' U' F2");
    await tester.pumpAndSettle();
    expect(find.text("R  U  R'  U'  F2"), findsOneWidget);
  });
}

class _PendingScrambleService implements ScrambleService {
  final Completer<String> _completer;
  _PendingScrambleService(this._completer);

  @override
  Future<String> next3x3() => _completer.future;
}
