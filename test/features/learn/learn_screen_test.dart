import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/widgets/cornercut_toast.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/models/alg_progress.dart';
import 'package:cornercut/data/repositories/alg_repository.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/features/learn/alg_set_screen.dart';
import 'package:cornercut/features/learn/domain/pll_cases.dart';
import 'package:cornercut/features/learn/learn_screen.dart';
import 'package:cornercut/features/learn/widgets/alg_case_diagram.dart';
import 'package:cornercut/features/learn/widgets/alg_case_sheet.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pumpLearn(
  WidgetTester tester, {
  required AppDatabase db,
  required Widget child,
  Size size = const Size(412, 915),
  double textScale = 1.0,
  bool disableAnimations = false,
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
            disableAnimations: disableAnimations,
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

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await _pumpFrames(tester, 4);
}

Future<void> _openCase(WidgetTester tester, String id) async {
  final card = find.byKey(ValueKey('pll_case_$id'));
  await tester.ensureVisible(card);
  await tester.pump();
  await tester.tap(card);
  await _pumpFrames(tester, 4);
  expect(find.byType(AlgCaseSheet), findsOneWidget);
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

  testWidgets('Learn hub shows verified PLL progress and upcoming set cards', (
    tester,
  ) async {
    try {
      await repo.setStatus('T', AlgProgressStatus.mastered);
      await repo.setStatus('H', AlgProgressStatus.learning);
      await _pumpLearn(tester, db: db, child: const LearnScreen());

      expect(find.text('Learn'), findsOneWidget);
      expect(find.text('CFOP ALGORITHMS'), findsOneWidget);
      expect(find.text('1 / 21 mastered'), findsOneWidget);
      expect(find.text('1 learning'), findsOneWidget);
      expect(find.text('19 not started'), findsOneWidget);

      expect(find.byKey(const ValueKey('learn_pll_card')), findsOneWidget);
      expect(find.byKey(const ValueKey('learn_oll_card')), findsOneWidget);
      expect(find.byKey(const ValueKey('learn_f2l_card')), findsOneWidget);
      expect(find.byKey(const ValueKey('learn_zbll_card')), findsOneWidget);
      expect(find.text('OLL'), findsOneWidget);
      expect(find.text('F2L'), findsOneWidget);
      expect(find.text('ZBLL'), findsOneWidget);
      expect(find.text('COMING NEXT'), findsOneWidget);
      expect(find.text('SOON'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('learn_f2l_card')));
      await _pumpFrames(tester, 2);
      expect(find.byType(AlgSetScreen), findsNothing);
      expect(find.byType(OllSetScreen), findsNothing);
      await tester.tap(find.byKey(const ValueKey('learn_zbll_card')));
      await _pumpFrames(tester, 2);
      expect(find.byType(AlgSetScreen), findsNothing);
      expect(find.byType(OllSetScreen), findsNothing);

      await tester.tap(find.byKey(const ValueKey('learn_pll_card')));
      await _pumpFrames(tester, 5);
      expect(find.byType(AlgSetScreen), findsOneWidget);
      expect(find.text('21 of 21 cases'), findsOneWidget);
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('PLL browser filters by family, searches, clears, and opens a case sheet', (
    tester,
  ) async {
    try {
      await _pumpLearn(tester, db: db, child: const AlgSetScreen());

      expect(find.text('21 of 21 cases'), findsOneWidget);
      expect(find.byType(AlgCaseDiagram), findsNWidgets(21));
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const ValueKey('pll_filter_edges')));
      await _pumpFrames(tester, 2);
      expect(find.text('4 of 21 cases'), findsOneWidget);
      for (final id in ['H', 'Ua', 'Ub', 'Z']) {
        expect(find.byKey(ValueKey('pll_case_$id')), findsOneWidget);
      }
      expect(find.byKey(const ValueKey('pll_case_T')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('pll_filter_all')));
      await _pumpFrames(tester, 2);
      expect(find.text('21 of 21 cases'), findsOneWidget);

      final searchField = find.byKey(const ValueKey('pll_search_field'));
      await tester.enterText(searchField, 'ga');
      await _pumpFrames(tester, 2);
      expect(find.text('1 of 21 cases'), findsOneWidget);
      expect(find.byKey(const ValueKey('pll_case_Ga')), findsOneWidget);
      expect(find.byKey(const ValueKey('pll_case_Gb')), findsNothing);

      await tester.enterText(searchField, 'zzz');
      await _pumpFrames(tester, 2);
      expect(find.byKey(const ValueKey('pll_no_results')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('clear_pll_filters')));
      await _pumpFrames(tester, 2);
      expect(find.text('21 of 21 cases'), findsOneWidget);
      final field = tester.widget<TextField>(searchField);
      expect(field.controller?.text, isEmpty);

      await _openCase(tester, 'T');
      expect(find.byKey(const ValueKey('case_sheet_title')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AlgCaseSheet),
          matching: find.byType(AlgCaseDiagram),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('T PLL case diagram')),
        findsOneWidget,
      );
      expect(find.text(pllCaseById('T').standardAlgorithm), findsOneWidget);
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('case sheet persists learning status and trimmed notes', (
    tester,
  ) async {
    try {
      await _pumpLearn(tester, db: db, child: const AlgSetScreen());
      await _openCase(tester, 'T');

      await _tapVisible(
        tester,
        find.byKey(const ValueKey('status_learning')),
      );
      expect(
        (await repo.getProgress('T')).status,
        AlgProgressStatus.learning,
      );

      await _tapVisible(
        tester,
        find.byKey(const ValueKey('status_mastered')),
      );
      expect(
        (await repo.getProgress('T')).status,
        AlgProgressStatus.mastered,
      );

      final noteField = find.byKey(const ValueKey('alg_note_field'));
      await tester.ensureVisible(noteField);
      await tester.pump();
      await tester.enterText(noteField, '  Thumb starts on F  ');
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('save_note_button')),
      );
      expect((await repo.getProgress('T')).note, 'Thumb starts on F');

      // Close and reopen: persisted status and note hydrate again.
      await tester.tap(find.byTooltip('Close'));
      await _pumpFrames(tester, 6);
      expect(find.byType(AlgCaseSheet), findsNothing);

      await _openCase(tester, 'T');
      await tester.ensureVisible(noteField);
      await tester.pump();
      await _pumpFrames(tester, 3);
      final hydrated = tester.widget<TextField>(noteField);
      expect(hydrated.controller?.text, 'Thumb starts on F');

      // Blank notes clear the stored note.
      await tester.enterText(noteField, '   ');
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('save_note_button')),
      );
      expect((await repo.getProgress('T')).note, isNull);
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('customize, add, and edit custom algorithms with validation warnings', (
    tester,
  ) async {
    try {
      final tCase = pllCaseById('T');
      await _pumpLearn(tester, db: db, child: const AlgSetScreen());
      await _openCase(tester, 'T');

      // Customizing a built-in opens prefilled and saves a new selected custom.
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('customize_builtin_alg')),
      );
      final editorField = find.byKey(const ValueKey('alg_editor_field'));
      expect(editorField, findsOneWidget);
      expect(
        tester.widget<TextField>(editorField).controller?.text,
        tCase.standardAlgorithm,
      );
      expect(find.byKey(const ValueKey('alg_validation_ok')), findsOneWidget);

      await tester.enterText(editorField, 'R U');
      await _pumpFrames(tester, 2);
      expect(
        find.byKey(const ValueKey('alg_validation_warning')),
        findsOneWidget,
      );
      expect(find.textContaining('Not solved'), findsOneWidget);
      final warningSave = tester.widget<GlassActionButton>(
        find.byKey(const ValueKey('save_alg_button')),
      );
      expect(warningSave.onPressed, isNotNull);

      await tester.enterText(editorField, 'R3');
      await _pumpFrames(tester, 2);
      expect(
        find.byKey(const ValueKey('alg_validation_error')),
        findsOneWidget,
      );
      expect(find.textContaining('Invalid move'), findsOneWidget);
      final invalidSave = tester.widget<GlassActionButton>(
        find.byKey(const ValueKey('save_alg_button')),
      );
      expect(invalidSave.onPressed, isNull);

      await tester.enterText(editorField, '  ${tCase.standardAlgorithm}  ');
      await _pumpFrames(tester, 2);
      expect(find.byKey(const ValueKey('alg_validation_ok')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('save_alg_button')));
      await _pumpFrames(tester, 6);

      var customs = await repo.getCustomAlgs('T');
      expect(customs.length, 1);
      expect(customs.single.algorithm, tCase.standardAlgorithm);
      expect(
        (await repo.getProgress('T')).selectedAlgId,
        customs.single.id,
      );
      expect(
        find.byKey(ValueKey('custom_alg_${customs.single.id}')),
        findsOneWidget,
      );

      // Add a wrong-but-valid custom algorithm: saved, selected, and warned.
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('add_custom_alg')),
      );
      await _pumpFrames(tester, 2);
      expect(find.text('Add custom algorithm'), findsOneWidget);
      await tester.enterText(editorField, 'R U');
      await _pumpFrames(tester, 2);
      expect(
        find.byKey(const ValueKey('alg_validation_warning')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('save_alg_button')));
      await _pumpFrames(tester, 6);

      customs = await repo.getCustomAlgs('T');
      expect(customs.length, 2);
      final added = customs.last;
      expect(added.algorithm, 'R U');
      expect((await repo.getProgress('T')).selectedAlgId, added.id);
      expect(
        find.byKey(const ValueKey('selected_alg_warning')),
        findsOneWidget,
      );

      // Edit custom algorithm -> valid again; selection is preserved.
      await _tapVisible(
        tester,
        find.byKey(ValueKey('edit_custom_alg_${added.id}')),
      );
      await _pumpFrames(tester, 2);
      expect(
        tester.widget<TextField>(editorField).controller?.text,
        'R U',
      );
      await tester.enterText(editorField, tCase.standardAlgorithm);
      await _pumpFrames(tester, 2);
      expect(find.byKey(const ValueKey('alg_validation_ok')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('save_alg_button')));
      await _pumpFrames(tester, 6);

      final updated = (await repo.getCustomAlgs('T'))
          .firstWhere((custom) => custom.id == added.id);
      expect(updated.algorithm, tCase.standardAlgorithm);
      expect((await repo.getProgress('T')).selectedAlgId, added.id);
      expect(
        find.byKey(const ValueKey('selected_alg_warning')),
        findsNothing,
      );
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('selecting, deleting with Undo, and fallback selection work in the sheet', (
    tester,
  ) async {
    try {
      final tCase = pllCaseById('T');
      final custom = await repo.addCustomAlg(
        caseId: 'T',
        algorithm: tCase.standardAlgorithm,
      );
      await repo.selectAlg('T', custom.id);

      await _pumpLearn(tester, db: db, child: const AlgSetScreen());
      await _openCase(tester, 'T');
      expect(
        find.byKey(ValueKey('custom_alg_${custom.id}')),
        findsOneWidget,
      );

      // Select built-in, then select the custom again.
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('builtin_alg_card')),
      );
      expect((await repo.getProgress('T')).selectedAlgId, isNull);
      await _tapVisible(
        tester,
        find.byKey(ValueKey('custom_alg_${custom.id}')),
      );
      expect(
        (await repo.getProgress('T')).selectedAlgId,
        custom.id,
      );

      // Delete the selected custom: fallback to built-in, Undo restores both.
      await _tapVisible(
        tester,
        find.byKey(ValueKey('delete_custom_alg_${custom.id}')),
      );
      expect(await repo.getCustomAlgs('T'), isEmpty);
      expect((await repo.getProgress('T')).selectedAlgId, isNull);
      expect(
        find.byKey(ValueKey('custom_alg_${custom.id}')),
        findsNothing,
      );
      expect(find.text('Custom algorithm deleted'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await _pumpFrames(tester, 6);
      expect(
        (await repo.getCustomAlgs('T')).single.id,
        custom.id,
      );
      expect(
        (await repo.getProgress('T')).selectedAlgId,
        custom.id,
      );
      expect(
        find.byKey(ValueKey('custom_alg_${custom.id}')),
        findsOneWidget,
      );
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('Learn hub, PLL browser, and sheet render without overflow on compact 360dp at 2.0x text', (
    tester,
  ) async {
    try {
      await _pumpLearn(
        tester,
        db: db,
        child: const LearnScreen(),
        size: const Size(360, 640),
        textScale: 2.0,
        disableAnimations: true,
      );
      expect(tester.takeException(), isNull);

      await _pumpLearn(
        tester,
        db: db,
        child: const AlgSetScreen(),
        size: const Size(360, 640),
        textScale: 2.0,
        disableAnimations: true,
      );
      expect(tester.takeException(), isNull);

      await _openCase(tester, 'T');
      expect(tester.takeException(), isNull);

      await _tapVisible(
        tester,
        find.byKey(const ValueKey('add_custom_alg')),
      );
      expect(find.text('Add custom algorithm'), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      await _unmount(tester);
    }
  });
}
