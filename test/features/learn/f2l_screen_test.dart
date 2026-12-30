import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/widgets/cornercut_toast.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/models/alg_progress.dart';
import 'package:cornercut/data/repositories/alg_repository.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/features/learn/alg_set_screen.dart';
import 'package:cornercut/features/learn/domain/f2l_cases.dart';
import 'package:cornercut/features/learn/learn_screen.dart';
import 'package:cornercut/features/learn/widgets/alg_case_sheet.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pumpF2l(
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

  testWidgets('Learn hub opens F2L browser and reflects live F2L progress', (
    tester,
  ) async {
    try {
      await repo.setStatus('F2L_1', AlgProgressStatus.mastered);
      await repo.setStatus('F2L_4', AlgProgressStatus.learning);
      await _pumpF2l(tester, db: db, child: const LearnScreen());

      expect(find.text('1 / 41 mastered'), findsOneWidget);
      final f2lCard = find.byKey(const ValueKey('learn_f2l_card'));
      await tester.ensureVisible(f2lCard);
      await tester.pump();
      await tester.tap(f2lCard);
      await _pumpFrames(tester, 5);
      expect(find.byType(F2lSetScreen), findsOneWidget);
      expect(find.text('41 of 41 cases'), findsOneWidget);
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('F2L browser filters by group, searches by number, and clears', (
    tester,
  ) async {
    try {
      await _pumpF2l(tester, db: db, child: const F2lSetScreen());

      await tester.tap(find.byKey(const ValueKey('f2l_filter_basic')));
      await _pumpFrames(tester, 2);
      expect(find.text('4 of 41 cases'), findsOneWidget);
      expect(find.byKey(const ValueKey('f2l_case_F2L_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('f2l_case_F2L_10')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('f2l_filter_all')));
      await _pumpFrames(tester, 2);
      expect(find.text('41 of 41 cases'), findsOneWidget);

      final searchField = find.byKey(const ValueKey('f2l_search_field'));
      await tester.enterText(searchField, '27');
      await _pumpFrames(tester, 2);
      expect(find.text('1 of 41 cases'), findsOneWidget);
      expect(find.byKey(const ValueKey('f2l_case_F2L_27')), findsOneWidget);

      await tester.enterText(searchField, 'zzz');
      await _pumpFrames(tester, 2);
      expect(find.byKey(const ValueKey('f2l_no_results')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('clear_f2l_filters')));
      await _pumpFrames(tester, 2);
      expect(find.text('41 of 41 cases'), findsOneWidget);
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('F2L case sheet validates custom algorithms against FR state', (
    tester,
  ) async {
    try {
      final f2l1 = f2lCaseById('F2L_1');
      await _pumpF2l(tester, db: db, child: const F2lSetScreen());

      final searchField = find.byKey(const ValueKey('f2l_search_field'));
      await tester.enterText(searchField, 'f2l 1');
      await _pumpFrames(tester, 2);
      await tester.tap(find.byKey(const ValueKey('f2l_case_F2L_1')));
      await _pumpFrames(tester, 4);
      expect(find.byType(AlgCaseSheet), findsOneWidget);
      expect(find.text('F2L CASE'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('customize_builtin_alg')));
      await _pumpFrames(tester, 4);
      expect(find.byKey(const ValueKey('alg_validation_ok')), findsOneWidget);
      expect(find.text('Solves this case.'), findsOneWidget);

      final editorField = find.byKey(const ValueKey('alg_editor_field'));
      await tester.enterText(editorField, 'U');
      await _pumpFrames(tester, 2);
      expect(
        find.byKey(const ValueKey('alg_validation_warning')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<GlassActionButton>(
              find.byKey(const ValueKey('save_alg_button')),
            )
            .onPressed,
        isNotNull,
      );

      await tester.enterText(editorField, f2l1.standardAlgorithm);
      await _pumpFrames(tester, 2);
      expect(find.byKey(const ValueKey('alg_validation_ok')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('save_alg_button')));
      await _pumpFrames(tester, 6);

      final customs = await repo.getCustomAlgs('F2L_1');
      expect(customs.length, 1);
      expect((await repo.getProgress('F2L_1')).selectedAlgId, customs.single.id);
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('F2L browser renders without overflow on compact 360dp at 2.0x text', (
    tester,
  ) async {
    try {
      await _pumpF2l(
        tester,
        db: db,
        child: const F2lSetScreen(),
        size: const Size(360, 760),
        textScale: 2.0,
      );
      expect(tester.takeException(), isNull);
    } finally {
      await _unmount(tester);
    }
  });
}
