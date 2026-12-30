import 'dart:async';

import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/features/updates/data/app_meta_service.dart';
import 'package:cornercut/features/updates/domain/app_meta.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Minimum interval between automatic background manifest fetches.
const Duration kMetaFetchThrottle = Duration(hours: 6);

/// Overridable fetcher provider (tests can swap in a fake without network).
final appMetaServiceProvider = Provider<AppMetaService>((ref) {
  return const AppMetaService();
});

/// Overridable clock for deterministic expiry and throttle tests.
final updatesNowProvider = Provider<DateTime Function()>((ref) {
  return () => DateTime.now().toUtc();
});

/// Derived snapshot rendered by the Home bell icon and Updates sheet.
class UpdatesViewData {
  final AppMeta? meta;
  final bool hasUpdate;
  final bool isBelowMinimum;
  final bool updateDismissed;
  final List<AppAnnouncement> activeAnnouncements;
  final Set<String> dismissedIds;
  final int unreadCount;
  final bool hasCriticalUnread;
  final int lastFetchedAtMs;

  const UpdatesViewData({
    required this.meta,
    required this.hasUpdate,
    required this.isBelowMinimum,
    required this.updateDismissed,
    required this.activeAnnouncements,
    required this.dismissedIds,
    required this.unreadCount,
    required this.hasCriticalUnread,
    required this.lastFetchedAtMs,
  });

  List<AppAnnouncement> get visibleAnnouncements => activeAnnouncements
      .where((a) => !a.dismissible || !dismissedIds.contains(a.id))
      .toList();
}

final updatesViewDataProvider = Provider<UpdatesViewData>((ref) {
  final settings = ref.watch(settingsStreamProvider).value;
  final nowUtc = ref.watch(updatesNowProvider)();
  final meta = AppMeta.tryParse(settings?.cachedMetaJson);
  final dismissedIds =
      decodeDismissedIds(settings?.dismissedAnnouncementIds ?? '[]');

  final hasUpdate = meta?.hasUpdateFor(kAppVersionCode) ?? false;
  final isBelowMinimum = meta?.isBelowMinimum(kAppVersionCode) ?? false;
  final updateDismissed =
      meta != null && dismissedIds.contains(meta.updateDismissKey);

  final active = meta?.activeAnnouncements(
        currentVersionCode: kAppVersionCode,
        nowUtc: nowUtc,
      ) ??
      const <AppAnnouncement>[];

  int unread = 0;
  bool criticalUnread = isBelowMinimum;
  if (hasUpdate && (!updateDismissed || isBelowMinimum)) {
    unread++;
  }
  for (final a in active) {
    final isUnread = !dismissedIds.contains(a.id);
    if (isUnread) {
      unread++;
      if (a.severity == AnnouncementSeverity.critical) {
        criticalUnread = true;
      }
    }
  }

  return UpdatesViewData(
    meta: meta,
    hasUpdate: hasUpdate,
    isBelowMinimum: isBelowMinimum,
    updateDismissed: updateDismissed,
    activeAnnouncements: active,
    dismissedIds: dismissedIds,
    unreadCount: unread,
    hasCriticalUnread: criticalUnread,
    lastFetchedAtMs: settings?.lastMetaFetchMs ?? 0,
  );
});

/// Handles throttled fetching and dismissal actions for `meta.json`.
class UpdatesController extends Notifier<bool> {
  @override
  bool build() => false; // true while a fetch is in flight

  /// Fetches `meta.json` silently if the throttle interval elapsed or [force].
  Future<bool> refresh({bool force = false}) async {
    if (state) {
      return false;
    }
    final settingsRepo = ref.read(settingsRepositoryProvider);
    final nowMs = ref.read(updatesNowProvider)().millisecondsSinceEpoch;
    final current = await settingsRepo.getSettings();
    if (!force &&
        current.lastMetaFetchMs > 0 &&
        nowMs - current.lastMetaFetchMs < kMetaFetchThrottle.inMilliseconds) {
      return false;
    }

    state = true;
    try {
      final rawJson = await ref.read(appMetaServiceProvider).fetchRawJson();
      await settingsRepo.saveCachedMeta(rawJson: rawJson, fetchedAtMs: nowMs);
      return rawJson != null;
    } finally {
      state = false;
    }
  }

  Future<void> dismissAnnouncement(String id) async {
    final repo = ref.read(settingsRepositoryProvider);
    final settings = await repo.getSettings();
    final ids = decodeDismissedIds(settings.dismissedAnnouncementIds)..add(id);
    await repo.setDismissedAnnouncementIds(encodeDismissedIds(ids));
  }

  Future<void> dismissUpdate() async {
    final meta = ref.read(updatesViewDataProvider).meta;
    if (meta == null) {
      return;
    }
    await dismissAnnouncement(meta.updateDismissKey);
  }

  Future<void> markAllRead() async {
    final data = ref.read(updatesViewDataProvider);
    final repo = ref.read(settingsRepositoryProvider);
    final settings = await repo.getSettings();
    final ids = decodeDismissedIds(settings.dismissedAnnouncementIds);
    for (final a in data.activeAnnouncements) {
      if (a.dismissible) {
        ids.add(a.id);
      }
    }
    if (data.hasUpdate && !data.isBelowMinimum && data.meta != null) {
      ids.add(data.meta!.updateDismissKey);
    }
    await repo.setDismissedAnnouncementIds(encodeDismissedIds(ids));
  }
}

final updatesControllerProvider =
    NotifierProvider<UpdatesController, bool>(UpdatesController.new);

/// Helper to kick off a silent background fetch without blocking UI frames.
void scheduleUpdatesRefresh(WidgetRef ref) {
  unawaited(ref.read(updatesControllerProvider.notifier).refresh());
}
