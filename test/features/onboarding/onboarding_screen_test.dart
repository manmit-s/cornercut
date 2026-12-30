import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/data/repositories/profile_repository.dart';
import 'package:cornercut/data/repositories/settings_repository.dart';
import 'package:cornercut/features/onboarding/onboarding_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pumpGate(
  WidgetTester tester, {
  required AppDatabase db,
  Size size = const Size(412, 915),
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        home: const OnboardingGate(
          child: Scaffold(body: Center(child: Text('HOME_SHELL'))),
        ),
      ),
    ),
  );
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('validates local handle format and persists onboarding choices', (
    tester,
  ) async {
    await _pumpGate(tester, db: db);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('onboarding_quote')), findsOneWidget);
    expect(find.text('Make it yours.'), findsOneWidget);
    expect(find.text('HOME_SHELL'), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('onboarding_name_field')),
      'MegaSkew',
    );
    await tester.enterText(
      find.byKey(const ValueKey('onboarding_handle_field')),
      'ab',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('onboarding_start_button')),
    );
    await tester.tap(find.byKey(const ValueKey('onboarding_start_button')));
    await tester.pump();
    expect(find.text('Handle must be 3–20 characters.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('onboarding_handle_field')),
      '@megaskew.333',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('onboarding_start_button')),
    );
    await tester.tap(find.byKey(const ValueKey('onboarding_start_button')));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('HOME_SHELL'), findsOneWidget);
    final profile = await ProfileRepository(db).getProfile();
    expect(profile.displayName, 'MegaSkew');
    expect(profile.username, 'megaskew.333');
    final settings = await SettingsRepository(db).getSettings();
    expect(settings.onboardingCompleted, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('Skip for now marks onboarding complete with defaults', (
    tester,
  ) async {
    await _pumpGate(tester, db: db);
    await tester.ensureVisible(
      find.byKey(const ValueKey('onboarding_skip_button')),
    );
    await tester.tap(find.byKey(const ValueKey('onboarding_skip_button')));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('HOME_SHELL'), findsOneWidget);
    expect((await SettingsRepository(db).getSettings()).onboardingCompleted, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('renders without overflow on compact 360dp at 2.0x text', (
    tester,
  ) async {
    await _pumpGate(
      tester,
      db: db,
      size: const Size(360, 760),
      textScale: 2.0,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });
}
