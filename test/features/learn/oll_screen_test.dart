import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/widgets/cornercut_toast.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/models/alg_progress.dart';
import 'package:cornercut/data/repositories/alg_repository.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/features/learn/alg_set_screen.dart';
import 'package:cornercut/features/learn/domain/oll_cases.dart';
import 'package:cornercut/features/learn/learn_screen.dart';
import 'package:cornercut/features/learn/widgets/alg_case_sheet.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pumpOll(
  WidgetTester tester, {
  required AppDatabase db,
  required Widget child,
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
        home: child,
      ),
    ),
  );
  await _pumpFrames(tester, 4);
}

Future<void> _pumpFrames(WidgetTester tester, [int count = 4]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _unmount(WidgetTester tester) async {
  CornerCutToast.dismissImmediately();
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(Duration.zero);
}

void main() {
  late AppDatabase db;
  late AlgRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = AlgRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('Learn hub opens OLL browser and reflects live OLL progress', (
    tester,
  ) async {
    try {
      await repo.setStatus('OLL_27', AlgProgressStatus.mastered);
      await repo.setStatus('OLL_21', AlgProgressStatus.learning);
      await _pumpOll(tester, db: db, child: const LearnScreen());

      expect(find.text('1 / 57 mastered'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('learn_oll_card')));
      await _pumpFrames(tester, 5);
      expect(find.byType(OllSetScreen), findsOneWidget);
      expect(find.text('57 of 57 cases'), findsOneWidget);
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('OLL browser filters by shape, searches by number, and clears', (
    tester,
  ) async {
    try {
      await _pumpOll(tester, db: db, child: const OllSetScreen());

      await tester.tap(find.byKey(const ValueKey('oll_filter_cross')));
      await _pumpFrames(tester, 2);
      expect(find.text('7 of 57 cases'), findsOneWidget);
      expect(find.byKey(const ValueKey('oll_case_OLL_21')), findsOneWidget);
      expect(find.byKey(const ValueKey('oll_case_OLL_1')), findsNothing);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await _pumpFrames(tester, 2);
      expect(find.byKey(const ValueKey('oll_case_OLL_27')), findsOneWidget);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 600));
      await _pumpFrames(tester, 2);

      await tester.tap(find.byKey(const ValueKey('oll_filter_all')));
      await _pumpFrames(tester, 2);
      expect(find.text('57 of 57 cases'), findsOneWidget);

      final searchField = find.byKey(const ValueKey('oll_search_field'));
      await tester.enterText(searchField, '27');
      await _pumpFrames(tester, 2);
      expect(find.text('1 of 57 cases'), findsOneWidget);
      expect(find.byKey(const ValueKey('oll_case_OLL_27')), findsOneWidget);

      await tester.enterText(searchField, 'zzz');
      await _pumpFrames(tester, 2);
      expect(find.byKey(const ValueKey('oll_no_results')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('clear_oll_filters')));
      await _pumpFrames(tester, 2);
      expect(find.text('57 of 57 cases'), findsOneWidget);
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('OLL case sheet validates custom algorithms against OLL state', (
    tester,
  ) async {
    try {
      final sune = ollCaseById('OLL_27');
      await _pumpOll(tester, db: db, child: const OllSetScreen());

      final searchField = find.byKey(const ValueKey('oll_search_field'));
      await tester.enterText(searchField, '27');
      await _pumpFrames(tester, 2);
      await tester.tap(find.byKey(const ValueKey('oll_case_OLL_27')));
      await _pumpFrames(tester, 4);
      expect(find.byType(AlgCaseSheet), findsOneWidget);
      expect(find.text('OLL CASE'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('customize_builtin_alg')));
      await _pumpFrames(tester, 4);
      expect(find.byKey(const ValueKey('alg_validation_ok')), findsOneWidget);
      expect(find.text('Orients this case.'), findsOneWidget);

      final editorField = find.byKey(const ValueKey('alg_editor_field'));
      await tester.enterText(editorField, 'R U');
      await _pumpFrames(tester, 2);
      expect(
        find.byKey(const ValueKey('alg_validation_warning')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<GlassActionButton>(find.byKey(const ValueKey('save_alg_button')))
            .onPressed,
        isNotNull,
      );

      await tester.enterText(editorField, sune.standardAlgorithm);
      await _pumpFrames(tester, 2);
      expect(find.byKey(const ValueKey('alg_validation_ok')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('save_alg_button')));
      await _pumpFrames(tester, 6);

      final customs = await repo.getCustomAlgs('OLL_27');
      expect(customs.length, 1);
      expect((await repo.getProgress('OLL_27')).selectedAlgId, customs.single.id);
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('OLL browser renders without overflow on compact 360dp at 2.0x text', (
    tester,
  ) async {
    try {
      await _pumpOll(
        tester,
        db: db,
        child: const OllSetScreen(),
        size: const Size(360, 760),
        textScale: 2.0,
      );
      expect(tester.takeException(), isNull);
    } finally {
      await _unmount(tester);
    }
  });
}
