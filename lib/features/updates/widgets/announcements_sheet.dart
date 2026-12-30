import 'dart:async';

import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/widgets/cornercut_icons.dart';
import 'package:cornercut/core/widgets/cornercut_toast.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/features/updates/domain/app_meta.dart';
import 'package:cornercut/features/updates/updates_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the frosted Updates & Announcements dialog from the Home bell icon.
Future<void> showAnnouncementsSheet(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierColor: const Color(0xB807090A),
    builder: (dialogContext) {
      final maxHeight = MediaQuery.sizeOf(dialogContext).height * 0.82;
      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AppTheme.screenPadding,
          vertical: AppTheme.space24,
        ),
        child: GlassPanel(
          borderRadius: AppTheme.sheetRadius,
          blur: true,
          mintBottomRim: true,
          constraints: BoxConstraints(maxWidth: 420, maxHeight: maxHeight),
          child: const AnnouncementsSheet(),
        ),
      );
    },
  );
}

/// Frosted sheet displaying available app updates and announcements from `meta.json`.
class AnnouncementsSheet extends ConsumerWidget {
  static const MethodChannel _platformChannel =
      MethodChannel('com.manmit.cornercut/storage');

  const AnnouncementsSheet({super.key});

  Future<void> _openOrCopyUrl(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    final isHttps =
        uri != null && uri.scheme.toLowerCase() == 'https' && uri.hasAuthority;
    if (!isHttps) {
      return;
    }

    bool opened = false;
    try {
      opened = await _platformChannel.invokeMethod<bool>(
            'openUrl',
            {'url': url},
          ) ??
          false;
    } on MissingPluginException {
      opened = false;
    } on PlatformException {
      opened = false;
    }

    if (opened || !context.mounted) {
      return;
    }
    await Clipboard.setData(ClipboardData(text: url));
    if (!context.mounted) {
      return;
    }
    CornerCutToast.show(
      context,
      message: 'Link copied',
      tone: CornerCutToastTone.info,
      icon: CornerCutIconType.copy,
      duration: const Duration(milliseconds: 1800),
    );
  }

  String _lastCheckedLabel(int fetchedAtMs) {
    if (fetchedAtMs <= 0) {
      return 'Not checked yet';
    }
    final local =
        DateTime.fromMillisecondsSinceEpoch(fetchedAtMs, isUtc: true).toLocal();
    return 'Checked ${DateFormat('d MMM, HH:mm').format(local)}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(updatesViewDataProvider);
    final isRefreshing = ref.watch(updatesControllerProvider);
    final controller = ref.read(updatesControllerProvider.notifier);
    final meta = data.meta;
    final showUpdateCard =
        meta != null &&
        data.hasUpdate &&
        (!data.updateDismissed || data.isBelowMinimum);
    final announcements = data.visibleAnnouncements;
    final hasAnyItem = showUpdateCard || announcements.isNotEmpty;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Updates', style: AppTheme.titleStyle),
                      const SizedBox(height: 2),
                      Text(
                        'v$kAppVersionName · ${_lastCheckedLabel(data.lastFetchedAtMs)}',
                        style: AppTheme.monoDeltaStyle.copyWith(
                          fontSize: 10.5,
                          color: AppTheme.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppTheme.space8),
                GlassIconButton(
                  key: const ValueKey('updates_refresh_button'),
                  icon: CornerCutIconType.refresh,
                  tooltip: 'Refresh',
                  visualSize: 36,
                  iconSize: 16,
                  color: isRefreshing ? AppTheme.primary : AppTheme.textMuted,
                  onPressed: () {
                    unawaited(controller.refresh(force: true));
                  },
                ),
                const SizedBox(width: 4),
                GlassIconButton(
                  icon: CornerCutIconType.close,
                  tooltip: 'Close',
                  visualSize: 36,
                  iconSize: 16,
                  color: AppTheme.textMuted,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space16),
            if (showUpdateCard) ...[
              _UpdateCard(
                meta: meta,
                isRequired: data.isBelowMinimum,
                onCopyUrl: meta.updateUrl == null
                    ? null
                    : () => _openOrCopyUrl(context, meta.updateUrl!),
                onDismiss: data.isBelowMinimum
                    ? null
                    : () => unawaited(controller.dismissUpdate()),
              ),
              if (announcements.isNotEmpty)
                const SizedBox(height: AppTheme.space12),
            ],
            for (int i = 0; i < announcements.length; i++) ...[
              if (i > 0) const SizedBox(height: AppTheme.space12),
              _AnnouncementCard(
                announcement: announcements[i],
                onCopyUrl: announcements[i].ctaUrl == null
                    ? null
                    : () => _openOrCopyUrl(context, announcements[i].ctaUrl!),
                onDismiss: announcements[i].dismissible
                    ? () => unawaited(
                          controller.dismissAnnouncement(announcements[i].id),
                        )
                    : null,
              ),
            ],
            if (!hasAnyItem)
              GlassPanel(
                key: const ValueKey('updates_empty_state'),
                borderRadius: 16,
                tone: GlassTone.neutral,
                diagonalSheen: false,
                padding: const EdgeInsets.all(AppTheme.space24),
                child: Column(
                  children: [
                    const CornerCutIcon(
                      CornerCutIconType.check,
                      size: 24,
                      color: AppTheme.primary,
                    ),
                    const SizedBox(height: AppTheme.space8),
                    Text(
                      "You're all caught up",
                      textAlign: TextAlign.center,
                      style: AppTheme.bodyStyle.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'New versions and CornerCut notes will appear here when '
                      'available.',
                      textAlign: TextAlign.center,
                      style: AppTheme.labelStyle.copyWith(
                        fontSize: 12,
                        color: AppTheme.textTertiary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            if (hasAnyItem && data.unreadCount > 1 && !data.isBelowMinimum) ...[
              const SizedBox(height: AppTheme.space16),
              GlassActionButton(
                key: const ValueKey('updates_mark_all_read'),
                height: AppTheme.minTouchTarget,
                tone: GlassTone.neutral,
                emphasized: false,
                onPressed: () => unawaited(controller.markAllRead()),
                child: const Text('Mark all read'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _UpdateCard extends StatelessWidget {
  final AppMeta meta;
  final bool isRequired;
  final VoidCallback? onCopyUrl;
  final VoidCallback? onDismiss;

  const _UpdateCard({
    required this.meta,
    required this.isRequired,
    this.onCopyUrl,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final tone = isRequired ? GlassTone.coral : GlassTone.mint;
    final accent = isRequired ? AppTheme.duel : AppTheme.primary;
    return GlassPanel(
      key: const ValueKey('updates_available_card'),
      borderRadius: 16,
      tone: tone,
      emphasized: true,
      diagonalSheen: true,
      padding: const EdgeInsets.all(AppTheme.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CornerCutIcon(
                isRequired ? CornerCutIconType.warning : CornerCutIconType.bolt,
                size: 16,
                color: accent,
              ),
              const SizedBox(width: AppTheme.space8),
              Expanded(
                child: Text(
                  isRequired
                      ? 'Update recommended · v${meta.latestVersionName}'
                      : 'v${meta.latestVersionName} available',
                  style: AppTheme.bodyStyle.copyWith(
                    fontSize: 14.5,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          if (meta.updateNotes != null) ...[
            const SizedBox(height: AppTheme.space8),
            Text(
              meta.updateNotes!,
              style: AppTheme.labelStyle.copyWith(
                fontSize: 12.5,
                color: AppTheme.textPrimary,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: AppTheme.space12),
          Row(
            children: [
              if (onCopyUrl != null)
                Expanded(
                  child: GlassActionButton(
                    key: const ValueKey('updates_copy_url'),
                    height: 44,
                    tone: tone,
                    onPressed: onCopyUrl,
                    child: const Text('Open update'),
                  ),
                ),
              if (onCopyUrl != null && onDismiss != null)
                const SizedBox(width: AppTheme.space8),
              if (onDismiss != null)
                TextButton(
                  key: const ValueKey('updates_dismiss_update'),
                  onPressed: onDismiss,
                  child: const Text('Dismiss'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  final AppAnnouncement announcement;
  final VoidCallback? onCopyUrl;
  final VoidCallback? onDismiss;

  const _AnnouncementCard({
    required this.announcement,
    this.onCopyUrl,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final (tone, accent, icon) = switch (announcement.severity) {
      AnnouncementSeverity.critical => (
          GlassTone.coral,
          AppTheme.duel,
          CornerCutIconType.warning,
        ),
      AnnouncementSeverity.warning => (
          GlassTone.amber,
          AppTheme.inspection,
          CornerCutIconType.warning,
        ),
      AnnouncementSeverity.info => (
          GlassTone.neutral,
          AppTheme.primary,
          CornerCutIconType.info,
        ),
    };

    return GlassPanel(
      key: ValueKey('announcement_${announcement.id}'),
      borderRadius: 16,
      tone: tone,
      diagonalSheen: false,
      padding: const EdgeInsets.all(AppTheme.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: CornerCutIcon(icon, size: 15, color: accent),
              ),
              const SizedBox(width: AppTheme.space8),
              Expanded(
                child: Text(
                  announcement.title,
                  style: AppTheme.bodyStyle.copyWith(fontSize: 14.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            announcement.body,
            style: AppTheme.labelStyle.copyWith(
              fontSize: 12.5,
              color: AppTheme.textMuted,
              height: 1.4,
            ),
          ),
          if (onCopyUrl != null || onDismiss != null) ...[
            const SizedBox(height: AppTheme.space12),
            Row(
              children: [
                if (onCopyUrl != null)
                  Expanded(
                    child: GlassActionButton(
                      height: 42,
                      tone: GlassTone.neutral,
                      emphasized: false,
                      onPressed: onCopyUrl,
                      child: Text(announcement.ctaLabel ?? 'Open link'),
                    ),
                  ),
                if (onCopyUrl != null && onDismiss != null)
                  const SizedBox(width: AppTheme.space8),
                if (onDismiss != null)
                  TextButton(
                    key: ValueKey('dismiss_${announcement.id}'),
                    onPressed: onDismiss,
                    child: const Text('Dismiss'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
