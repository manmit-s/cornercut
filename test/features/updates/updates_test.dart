import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/widgets/cornercut_toast.dart';
import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/data/repositories/settings_repository.dart';
import 'package:cornercut/features/home/home_screen.dart';
import 'package:cornercut/features/updates/data/app_meta_service.dart';
import 'package:cornercut/features/updates/domain/app_meta.dart';
import 'package:cornercut/features/updates/updates_providers.dart';
import 'package:cornercut/features/updates/widgets/announcements_sheet.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeMetaService extends AppMetaService {
  final String? payload;
  int calls = 0;

  _FakeMetaService(this.payload);

  @override
  Future<String?> fetchRawJson() async {
    calls++;
    return payload;
  }
}

Future<void> _pumpHomeWithUpdates(
  WidgetTester tester, {
  required AppDatabase db,
  required _FakeMetaService service,
  Size size = const Size(412, 915),
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        appMetaServiceProvider.overrideWithValue(service),
        updatesNowProvider.overrideWithValue(
          () => DateTime.utc(2026, 12, 30, 12, 0),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        home: const HomeScreen(),
      ),
    ),
  );
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _unmount(WidgetTester tester) async {
  CornerCutToast.dismissImmediately();
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(Duration.zero);
}

const _sampleMeta = '''
{
  "schemaVersion": 1,
  "latestVersionCode": ${kAppVersionCode + 1},
  "latestVersionName": "1.1.0",
  "minSupportedVersionCode": 1,
  "updateUrl": "https://github.com/manmit-s/cornercut/releases/latest",
  "updateNotes": "Faster history and polish.",
  "announcements": [
    {
      "id": "note-1",
      "title": "Learn CFOP is live",
      "body": "PLL, OLL, and F2L are built in.",
      "severity": "info",
      "dismissible": true
    }
  ]
}
''';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('bell icon shows unread dot and opens Updates sheet with dismiss', (
    tester,
  ) async {
    try {
      final service = _FakeMetaService(_sampleMeta);
      await _pumpHomeWithUpdates(tester, db: db, service: service);

      expect(service.calls, 1);
      expect(find.byKey(const ValueKey('home_updates_bell')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home_updates_unread_dot')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('home_updates_bell')));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byType(AnnouncementsSheet), findsOneWidget);
      expect(find.text('v1.1.0 available'), findsOneWidget);
      expect(find.text('Learn CFOP is live'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('updates_mark_all_read')));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byKey(const ValueKey('updates_empty_state')), findsOneWidget);
      expect(find.text("You're all caught up"), findsOneWidget);

      await tester.tap(find.byTooltip('Close'));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(
        find.byKey(const ValueKey('home_updates_unread_dot')),
        findsNothing,
      );
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('offline fetch failure preserves cached announcements', (
    tester,
  ) async {
    try {
      final settingsRepo = SettingsRepository(db);
      await settingsRepo.saveCachedMeta(rawJson: _sampleMeta, fetchedAtMs: 1);
      final service = _FakeMetaService(null); // simulates offline
      await _pumpHomeWithUpdates(tester, db: db, service: service);

      expect(
        find.byKey(const ValueKey('home_updates_unread_dot')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('home_updates_bell')));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('Learn CFOP is live'), findsOneWidget);
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('Open update calls native openUrl channel with HTTPS link', (
    tester,
  ) async {
    const channel = MethodChannel('com.manmit.cornercut/storage');
    String? openedUrl;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async {
        if (call.method == 'openUrl') {
          openedUrl = (call.arguments as Map)['url'] as String?;
          return true;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    try {
      final service = _FakeMetaService(_sampleMeta);
      await _pumpHomeWithUpdates(tester, db: db, service: service);
      await tester.tap(find.byKey(const ValueKey('home_updates_bell')));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.tap(find.byKey(const ValueKey('updates_copy_url')));
      await tester.pump();
      expect(
        openedUrl,
        'https://github.com/manmit-s/cornercut/releases/latest',
      );
    } finally {
      await _unmount(tester);
    }
  });

  testWidgets('Updates sheet renders without overflow on 360dp at 2.0x text', (
    tester,
  ) async {
    try {
      final service = _FakeMetaService(_sampleMeta);
      await _pumpHomeWithUpdates(
        tester,
        db: db,
        service: service,
        size: const Size(360, 760),
        textScale: 2.0,
      );
      await tester.tap(find.byKey(const ValueKey('home_updates_bell')));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(tester.takeException(), isNull);
    } finally {
      await _unmount(tester);
    }
  });
}
