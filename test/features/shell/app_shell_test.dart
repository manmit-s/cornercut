import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/utils/feedback_service.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/core/widgets/cornercut_toast.dart';
import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/data/repositories/settings_repository.dart';
import 'package:cornercut/data/repositories/solve_repository.dart';
import 'package:cornercut/features/bests/bests_screen.dart';
import 'package:cornercut/features/history/history_screen.dart';
import 'package:cornercut/features/home/home_providers.dart';
import 'package:cornercut/features/home/home_screen.dart';
import 'package:cornercut/features/home/widgets/streak_splash_overlay.dart';
import 'package:cornercut/features/learn/alg_set_screen.dart';
import 'package:cornercut/features/learn/learn_screen.dart';
import 'package:cornercut/features/profile/profile_screen.dart';
import 'package:cornercut/features/shell/app_shell.dart';
import 'package:cornercut/features/timer/domain/scramble_service.dart';
import 'package:cornercut/features/timer/scramble_providers.dart';
import 'package:cornercut/features/timer/timer_providers.dart';
import 'package:cornercut/features/timer/timer_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeClock implements TimerClock {
  Duration _elapsed = Duration.zero;

  @override
  Duration get elapsed => _elapsed;

  @override
  void start() {}

  void advance(Duration delta) {
    _elapsed += delta;
  }
}

class _NoopFeedback implements FeedbackService {
  @override
  Future<void> announce(BuildContext context, String message) async {}
  @override
  Future<void> vibrateInspectionAlert() async {}
  @override
  Future<void> vibrateReady() async {}
  @override
  Future<void> vibrateStart() async {}
  @override
  Future<void> vibrateStop() async {}
}

class _NoopWakelock implements WakelockService {
  @override
  Future<void> disable() async {}
  @override
  Future<void> enable() async {}
}

Future<void> _pumpShell(
  WidgetTester tester, {
  required AppDatabase db,
  DateTime? now,
  _FakeClock? clock,
  Size size = const Size(412, 915),
  double textScale = 1.0,
  bool disableAnimations = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final fixedNow = now ?? DateTime(2026, 12, 30, 14, 0);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        homeNowProvider.overrideWithValue(() => fixedNow),
        rawScrambleServiceProvider.overrideWithValue(FakeScrambleService()),
        feedbackServiceProvider.overrideWithValue(_NoopFeedback()),
        wakelockServiceProvider.overrideWithValue(_NoopWakelock()),
        if (clock != null) timerClockProvider.overrideWithValue(clock),
      ],
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            size: size,
            textScaler: TextScaler.linear(textScale),
            disableAnimations: disableAnimations,
          ),
          child: child!,
        ),
        home: const AppShell(),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 80));
}

Future<void> _unmount(WidgetTester tester) async {
  CornerCutToast.dismissImmediately();
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(Duration.zero);
}

void main() {
  late AppDatabase db;
  late SolveRepository repo;
  final fixedNow = DateTime(2026, 12, 30, 14, 0);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = SolveRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('dock renders Home, History, Bests, and Learn with labels and 48dp targets', (
    tester,
  ) async {
    try {
      await _pumpShell(tester, db: db, now: fixedNow);

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('History'), findsOneWidget);
      expect(find.text('Bests'), findsOneWidget);
      expect(find.text('Learn'), findsOneWidget);
      expect(find.text('Solve'), findsNothing);
      expect(find.text('Stats'), findsNothing);
      expect(find.text('Friends'), findsNothing);

      // Verify >= 48dp tap targets for every dock item.
      for (final label in ['Home', 'History', 'Bests', 'Learn']) {
        final size = tester.getSize(find.bySemanticsLabel(label));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }

      // Home keeps Start solving hero, Duels teaser, and Profile avatar; no old cards.
      expect(find.text('Start solving'), findsOneWidget);
      expect(find.text('Duels'), findsOneWidget);
      expect(find.bySemanticsLabel('Profile'), findsOneWidget);
      expect(find.text('All solves'), findsNothing);
      expect(find.text('Records'), findsNothing);

      // Avatar opens Profile above the dock.
      await tester.tap(find.bySemanticsLabel('Profile'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.byType(AppNavDock), findsNothing);
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('History and Bests tabs are embedded with no Back button, pause hidden animations, and keep state', (
    tester,
  ) async {
    try {
      await repo.saveSolve(
        rawMs: 12340,
        penalty: SolvePenalty.none,
        scramble: 'R U2 F',
        comment: 'PLL skip',
        createdAt: fixedNow.subtract(const Duration(minutes: 5)),
      );
      await SettingsRepository(db).markStreakCelebrated(
        localDateKey(fixedNow),
        1,
      );

      await _pumpShell(tester, db: db, now: fixedNow);

      await tester.tap(find.bySemanticsLabel('History'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));

      expect(find.byType(HistoryScreen), findsOneWidget);
      expect(find.bySemanticsLabel('Back'), findsNothing);

      // Hidden Home tab animations paused.
      final homeTicker = tester.widget<TickerMode>(
        find
            .ancestor(
              of: find.byType(HomeScreen, skipOffstage: false),
              matching: find.byType(TickerMode, skipOffstage: false),
            )
            .first,
      );
      expect(homeTicker.enabled, isFalse);

      // Enter search text on History.
      await tester.enterText(find.byType(TextField), 'PLL');
      await tester.pump();

      // Switch to Bests tab -> no Back button, Bests active, History paused.
      await tester.tap(find.bySemanticsLabel('Bests'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));
      expect(find.byType(BestsScreen), findsOneWidget);
      expect(find.bySemanticsLabel('Back'), findsNothing);
      expect(find.text('BEST SINGLE'), findsOneWidget);

      final historyTicker = tester.widget<TickerMode>(
        find
            .ancestor(
              of: find.byType(HistoryScreen, skipOffstage: false),
              matching: find.byType(TickerMode, skipOffstage: false),
            )
            .first,
      );
      expect(historyTicker.enabled, isFalse);

      // Switch back to History -> search query preserved.
      await tester.tap(find.bySemanticsLabel('History'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller?.text, 'PLL');
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('Learn tab is embedded, opens PLL browser, and pauses hidden animations', (
    tester,
  ) async {
    try {
      await _pumpShell(tester, db: db, now: fixedNow);

      await tester.tap(find.bySemanticsLabel('Learn'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));

      expect(find.byType(LearnScreen), findsOneWidget);
      expect(find.bySemanticsLabel('Back'), findsNothing);
      expect(find.text('CFOP ALGORITHMS'), findsOneWidget);
      expect(find.text('PLL'), findsOneWidget);
      expect(find.byKey(const ValueKey('learn_oll_card')), findsOneWidget);
      expect(find.byKey(const ValueKey('learn_f2l_card')), findsOneWidget);
      expect(find.byKey(const ValueKey('learn_zbll_card')), findsOneWidget);

      final homeTicker = tester.widget<TickerMode>(
        find
            .ancestor(
              of: find.byType(HomeScreen, skipOffstage: false),
              matching: find.byType(TickerMode, skipOffstage: false),
            )
            .first,
      );
      expect(homeTicker.enabled, isFalse);

      // Open the PLL browser as a pushed route above the dock.
      await tester.ensureVisible(
        find.byKey(const ValueKey('learn_pll_card')),
      );
      await tester.tap(find.byKey(const ValueKey('learn_pll_card')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byType(AlgSetScreen), findsOneWidget);
      expect(find.byType(AppNavDock), findsNothing);
      expect(find.text('21 of 21 cases'), findsOneWidget);

      // Back returns to the Learn hub with the dock restored.
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(LearnScreen), findsOneWidget);
      expect(find.byType(AppNavDock), findsOneWidget);

      // Back from the Learn tab returns to Home.
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));
      expect(find.byType(HomeScreen), findsOneWidget);
      final popScope = tester.widget<PopScope<Object?>>(
        find.byKey(const ValueKey('app_shell_pop_scope')),
      );
      expect(popScope.canPop, isTrue);
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('new solves from Timer appear in History and Bests without restart', (
    tester,
  ) async {
    final clock = _FakeClock();
    try {
      await SettingsRepository(db).setInspectionEnabled(false);
      await SettingsRepository(db).markStreakCelebrated(
        localDateKey(fixedNow),
        1,
      );

      await _pumpShell(tester, db: db, now: fixedNow, clock: clock);

      // Open Timer via Home's Start solving hero card -> dock hidden.
      await tester.ensureVisible(find.text('Start solving'));
      await tester.tap(find.text('Start solving'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(TimerScreen), findsOneWidget);
      expect(find.byType(AppNavDock), findsNothing);

      // Complete a 9.45s solve.
      final hold = await tester.startGesture(const Offset(200, 500));
      await tester.pump();
      clock.advance(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 20));
      await hold.up();
      await tester.pump();
      clock.advance(const Duration(milliseconds: 9450));
      await tester.pump(const Duration(milliseconds: 20));
      final stop = await tester.startGesture(const Offset(200, 500));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      await stop.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

      // Pop back to shell -> History and Bests immediately show 9.45.
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(AppNavDock), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('History'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));
      expect(find.text('9.45'), findsWidgets);

      await tester.tap(find.bySemanticsLabel('Bests'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));
      expect(find.text('9.45'), findsWidgets);
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('changing event updates History and Bests tabs', (tester) async {
    try {
      await repo.saveSolve(
        event: '333',
        rawMs: 13330,
        penalty: SolvePenalty.none,
        scramble: 'R U',
        createdAt: fixedNow.subtract(const Duration(minutes: 4)),
      );
      await repo.saveSolve(
        event: '222',
        rawMs: 4220,
        penalty: SolvePenalty.none,
        scramble: 'R U F',
        createdAt: fixedNow.subtract(const Duration(minutes: 2)),
      );
      await SettingsRepository(db).markStreakCelebrated(
        localDateKey(fixedNow),
        1,
      );

      await _pumpShell(tester, db: db, now: fixedNow);
      await tester.tap(find.bySemanticsLabel('History'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));

      expect(find.text('13.33'), findsWidgets);
      expect(find.text('4.22'), findsNothing);

      await SettingsRepository(db).setActiveEvent('222');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('4.22'), findsWidgets);
      expect(find.text('13.33'), findsNothing);

      await tester.tap(find.bySemanticsLabel('Bests'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));
      expect(find.text('4.22'), findsWidgets);
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('empty state Start solving actions on Home, History, and Bests open TimerScreen', (
    tester,
  ) async {
    try {
      await _pumpShell(tester, db: db, now: fixedNow);

      // 1. Home
      await tester.ensureVisible(find.text('Start solving'));
      await tester.tap(find.text('Start solving'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(TimerScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      // 2. Embedded History empty state
      await tester.tap(find.bySemanticsLabel('History'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));
      await tester.tap(find.text('Start solving'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(TimerScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      // 3. Embedded Bests empty state
      await tester.tap(find.bySemanticsLabel('Bests'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));
      await tester.tap(find.text('Start solving'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(TimerScreen), findsOneWidget);
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('Back exits History selection first, then returns to Home, and switching tabs exits selection', (
    tester,
  ) async {
    try {
      await repo.saveSolve(
        rawMs: 11100,
        penalty: SolvePenalty.none,
        scramble: 'R U',
        createdAt: fixedNow.subtract(const Duration(minutes: 3)),
      );
      await SettingsRepository(db).markStreakCelebrated(
        localDateKey(fixedNow),
        1,
      );

      await _pumpShell(tester, db: db, now: fixedNow);
      await tester.tap(find.bySemanticsLabel('History'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));

      // Enter selection mode by long-pressing the solve grid tile (not summary strip).
      await tester.longPress(find.text('11.10').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('1 selected'), findsOneWidget);

      // First Back exits selection mode, stays on History.
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('1 selected'), findsNothing);
      expect(find.byType(HistoryScreen), findsOneWidget);

      // Re-enter selection, switch to Bests -> selection automatically exits.
      await tester.longPress(find.text('11.10').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('1 selected'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Bests'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));
      await tester.tap(find.bySemanticsLabel('History'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));
      expect(find.text('1 selected'), findsNothing);

      // Re-enter selection, switch to Home -> selection exits, PopScope allows exit.
      await tester.longPress(find.text('11.10').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('1 selected'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Home'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));

      final popScope = tester.widget<PopScope<Object?>>(
        find.byKey(const ValueKey('app_shell_pop_scope')),
      );
      expect(popScope.canPop, isTrue);

      // On Bests, Back returns to Home.
      await tester.tap(find.bySemanticsLabel('Bests'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));
      final popScopeOnBests = tester.widget<PopScope<Object?>>(
        find.byKey(const ValueKey('app_shell_pop_scope')),
      );
      expect(popScopeOnBests.canPop, isFalse);
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));
      final homeTicker = tester.widget<TickerMode>(
        find
            .ancestor(
              of: find.byType(HomeScreen, skipOffstage: false),
              matching: find.byType(TickerMode, skipOffstage: false),
            )
            .first,
      );
      expect(homeTicker.enabled, isTrue);
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('streak splash waits until Home tab is actually visible', (
    tester,
  ) async {
    try {
      await _pumpShell(tester, db: db, now: fixedNow);
      await tester.tap(find.bySemanticsLabel('History'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));

      // Save a solve while Home tab is hidden behind History.
      await repo.saveSolve(
        rawMs: 12500,
        penalty: SolvePenalty.none,
        scramble: 'R U',
        createdAt: fixedNow.subtract(const Duration(minutes: 1)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(StreakSplashOverlay), findsNothing);
      final settingsWhileHidden = await db.select(db.settings).getSingle();
      expect(settingsWhileHidden.lastStreakCelebratedDate, isNull);

      // Switch to Home tab -> splash plays and persists.
      await tester.tap(find.bySemanticsLabel('Home'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(StreakSplashOverlay), findsOneWidget);
      final settingsAfterVisible = await db.select(db.settings).getSingle();
      expect(
        settingsAfterVisible.lastStreakCelebratedDate,
        localDateKey(fixedNow),
      );
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('toast floats above bottom dock when triggered from shell', (
    tester,
  ) async {
    try {
      await _pumpShell(tester, db: db, now: fixedNow);

      await tester.ensureVisible(find.text('Duels'));
      await tester.tap(find.text('Duels'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));

      final toastRect = tester.getRect(
        find.byKey(const ValueKey('cornercut_toast')),
      );
      final dockRect = tester.getRect(find.byType(AppNavDock));
      expect(toastRect.bottom, lessThanOrEqualTo(dockRect.top));
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('renders cleanly without overflow on 360dp compact + 2.0x text + reduced motion', (
    tester,
  ) async {
    try {
      await _pumpShell(
        tester,
        db: db,
        now: fixedNow,
        size: const Size(360, 640),
        textScale: 2.0,
        disableAnimations: true,
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.bySemanticsLabel('History'));
      await tester.pump();
      expect(tester.takeException(), isNull);

      await tester.tap(find.bySemanticsLabel('Bests'));
      await tester.pump();
      expect(tester.takeException(), isNull);

      await tester.tap(find.bySemanticsLabel('Learn'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(
        find.byKey(const ValueKey('learn_pll_card')),
      );
      await tester.tap(find.byKey(const ValueKey('learn_pll_card')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(AlgSetScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('swiping navigates Home <-> History <-> Bests <-> Learn and hides feathered dock blur on Profile/Timer', (
    tester,
  ) async {
    try {
      await _pumpShell(tester, db: db, now: fixedNow);
      expect(
        find.byKey(const ValueKey('dock_feathered_backdrop')),
        findsOneWidget,
      );

      // Swipe left: Home -> History
      await tester.fling(
        find.byKey(const ValueKey('app_shell_page_view')),
        const Offset(-360, 0),
        1200,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(HistoryScreen), findsOneWidget);
      expect(
        find.byKey(const ValueKey('dock_feathered_backdrop')),
        findsOneWidget,
      );

      // Swipe left: History -> Bests -> Learn
      await tester.fling(
        find.byKey(const ValueKey('app_shell_page_view')),
        const Offset(-360, 0),
        1200,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(BestsScreen), findsOneWidget);
      await tester.fling(
        find.byKey(const ValueKey('app_shell_page_view')),
        const Offset(-360, 0),
        1200,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(LearnScreen), findsOneWidget);

      // Swipe right: Learn -> Bests -> History -> Home
      for (var i = 0; i < 3; i++) {
        await tester.fling(
          find.byKey(const ValueKey('app_shell_page_view')),
          const Offset(360, 0),
          1200,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
      }
      expect(find.byType(HomeScreen), findsOneWidget);

      // Pushed Profile hides both dock and feathered backdrop.
      await tester.tap(find.bySemanticsLabel('Profile'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.byType(AppNavDock), findsNothing);
      expect(
        find.byKey(const ValueKey('dock_feathered_backdrop')),
        findsNothing,
      );
    } finally {
      await _unmount(tester);
    }
  });
}
