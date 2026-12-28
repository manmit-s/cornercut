import 'dart:async';
import 'dart:io';

import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/features/timer/domain/scramble_service.dart';
import 'package:chronospin/features/timer/scramble_providers.dart';
import 'package:chronospin/features/timer/widgets/scramble_banner.dart';
import 'package:flutter/services.dart';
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
  setUpAll(() async {
    final bytes =
        File('assets/fonts/JetBrainsMono-Medium.ttf').readAsBytesSync();
    final loader = FontLoader('JetBrainsMono')
      ..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
  });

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
      find.text("R U2 F' L D\nB2 R' U F2 D'"),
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
    expect(find.text("R U R' U' F2"), findsOneWidget);
  });

  test('formatScrambleInTwoLines keeps 20-move scrambles on exactly 2 balanced lines', () {
    const scramble =
        "R U2 F' L D B2 R' U F2 D' L2 B U' R2 F D2 L' U2 B' R";
    final formatted = formatScrambleInTwoLines(scramble);
    expect(formatted.split('\n').length, 2);
  });

  testWidgets('tapping scramble net always enlarges it at center of screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          rawScrambleServiceProvider.overrideWithValue(
            _FixedScrambleService("R U R' U' F2"),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: Center(child: ScrambleBanner()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Short scramble does not show overflow prompt
    expect(find.text('Tap to see scramble'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Enlarge scramble net'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('SCRAMBLE NET'), findsOneWidget);
    expect(find.text('White top · Green front'), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('SCRAMBLE NET'), findsNothing);
  });

  testWidgets('overflowing long scramble shows Tap to see scramble and opens full view', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final longScramble = List.filled(
      8,
      "R U2 F' L D B2 R' U",
    ).join(' ');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          rawScrambleServiceProvider.overrideWithValue(
            _FixedScrambleService(longScramble),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(20),
              child: ScrambleBanner(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tap to see scramble'), findsOneWidget);

    await tester.tap(find.text('Tap to see scramble'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('SCRAMBLE'), findsOneWidget);
    expect(find.text(longScramble), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('SCRAMBLE'), findsNothing);
  });

  testWidgets('standard 21-move 3x3 TNoodle scramble fits on 360dp phone without overflow prompt', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const standard21 =
        "R2 U2 F2 D2 L2 B2 R' U2 F' L2 D' B2 R' U2 F2 L' D2 B' R2 U' F2";

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          rawScrambleServiceProvider.overrideWithValue(
            _FixedScrambleService(standard21),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(12),
              child: ScrambleBanner(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tap to see scramble'), findsNothing);
    expect(find.text(standard21), findsOneWidget);
  });
}

class _FixedScrambleService implements ScrambleService {
  final String _scramble;
  _FixedScrambleService(this._scramble);

  @override
  Future<String> next3x3() async => _scramble;
}

class _PendingScrambleService implements ScrambleService {
  final Completer<String> _completer;
  _PendingScrambleService(this._completer);

  @override
  Future<String> next3x3() => _completer.future;
}
