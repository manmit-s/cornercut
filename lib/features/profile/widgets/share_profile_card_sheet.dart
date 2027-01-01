import 'dart:io';
import 'dart:ui' as ui;

import 'package:cornercut/core/models/wca_event.dart';
import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/utils/stats_calculator.dart';
import 'package:cornercut/core/widgets/cornercut_icons.dart';
import 'package:cornercut/core/widgets/cornercut_toast.dart';
import 'package:cornercut/core/widgets/event_picker_sheet.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/data/models/profile.dart';
import 'package:cornercut/data/models/solve.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/features/home/home_providers.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Exported PNG logical size (`360 × 450`) × [kProfileCardPixelRatio] (`3.0`)
/// yields an exact `1080 × 1350` (4:5 portrait) PNG image.
const Size kProfileCardLogicalSize = Size(360, 450);
const double kProfileCardPixelRatio = 3.0;

/// Abstraction over writing and invoking the OS share sheet for PNG cards.
abstract class ProfileCardShareService {
  Future<void> sharePng({
    required Uint8List bytes,
    required String fileName,
  });
}

/// Device implementation using `path_provider` + `share_plus`.
class DeviceProfileCardShareService implements ProfileCardShareService {
  const DeviceProfileCardShareService();

  @override
  Future<void> sharePng({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final target = File(p.join(tempDir.path, fileName));
    await target.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(target.path, mimeType: 'image/png', name: fileName)],
        title: fileName,
      ),
    );
  }
}

final profileCardShareServiceProvider = Provider<ProfileCardShareService>(
  (ref) => const DeviceProfileCardShareService(),
);

/// Builds a clean filename for an exported profile card PNG.
String buildProfileCardFileName(WcaEvent event) =>
    'cornercut_${event.id}_card.png';

/// Opens the frosted modal for previewing and sharing a `1080×1350` profile card.
Future<void> showShareProfileCardSheet(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierColor: const Color(0xBA06080A),
    builder: (_) => const ShareProfileCardSheet(),
  );
}

/// Preview dialog letting the user pick an event, toggle `@handle` visibility,
/// and export a crisp `1080×1350` PNG profile card.
class ShareProfileCardSheet extends ConsumerStatefulWidget {
  const ShareProfileCardSheet({super.key});

  @override
  ConsumerState<ShareProfileCardSheet> createState() =>
      _ShareProfileCardSheetState();
}

class _ShareProfileCardSheetState extends ConsumerState<ShareProfileCardSheet> {
  final GlobalKey _boundaryKey = GlobalKey();
  late WcaEvent _selectedEvent;
  bool _showHandle = true;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    _selectedEvent = ref.read(activeEventProvider);
  }

  void _pickEvent() {
    showEventPickerSheet(
      context,
      title: 'CARD EVENT',
      selectedEvent: _selectedEvent,
      onSelected: (event) {
        if (mounted) {
          setState(() => _selectedEvent = event);
        }
      },
    );
  }

  Future<void> _shareCard() async {
    if (_sharing) {
      return;
    }
    setState(() => _sharing = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final boundary = _boundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Card preview is not ready yet.');
      }
      final image = await boundary.toImage(pixelRatio: kProfileCardPixelRatio);
      try {
        final byteData =
            await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData == null) {
          throw StateError('Could not encode PNG image.');
        }
        final bytes = byteData.buffer.asUint8List();
        await ref.read(profileCardShareServiceProvider).sharePng(
              bytes: bytes,
              fileName: buildProfileCardFileName(_selectedEvent),
            );
      } finally {
        image.dispose();
      }
    } catch (error) {
      if (mounted) {
        CornerCutToast.show(
          context,
          message: 'Could not share card: $error',
          tone: CornerCutToastTone.danger,
          icon: CornerCutIconType.warning,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sharing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileStreamProvider).value ??
        const Profile(id: 'default', displayName: 'Cuber', username: 'cuber');
    final allSolvesNewestFirst =
        ref.watch(allActiveSolvesStreamProvider).value ?? const <Solve>[];
    final now = ref.watch(homeNowProvider)();

    final allChronological = allSolvesNewestFirst.reversed.toList();
    final streakDays = StatsCalculator.computeStreakDays(
      allChronological.map((s) => s.toStreakSolve()).toList(),
      now: now,
    );
    final eventChronological =
        allChronological.where((s) => s.event == _selectedEvent.id).toList();
    final summary = StatsCalculator.computeSummary(
      eventChronological.map((s) => s.toStatSolve()).toList(),
    );

    final avatarPath = profile.avatarPath;
    final hasAvatar = avatarPath != null && File(avatarPath).existsSync();
    final bannerPath = profile.bannerPath;
    final hasBanner = bannerPath != null && File(bannerPath).existsSync();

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
        constraints: BoxConstraints(
          maxWidth: 420,
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        child: SingleChildScrollView(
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
                        Text('Share profile card', style: AppTheme.titleStyle),
                        const SizedBox(height: 2),
                        Text(
                          '1080 × 1350 PNG · no account required',
                          style: AppTheme.monoDeltaStyle.copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GlassIconButton(
                    icon: CornerCutIconType.close,
                    tooltip: 'Close',
                    visualSize: 34,
                    iconSize: 15,
                    color: AppTheme.textMuted,
                    onPressed: () {
                      if (!_sharing) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.space12),

              // Scaled live preview of the exact 1080×1350 RepaintBoundary
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: AspectRatio(
                    aspectRatio: kProfileCardLogicalSize.width /
                        kProfileCardLogicalSize.height,
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: RepaintBoundary(
                        key: _boundaryKey,
                        child: ProfileCardCanvas(
                          profile: profile,
                          event: _selectedEvent,
                          summary: summary,
                          streakDays: streakDays,
                          totalSolves: allSolvesNewestFirst.length,
                          showHandle: _showHandle,
                          avatarFile: hasAvatar ? File(avatarPath) : null,
                          bannerFile: hasBanner ? File(bannerPath) : null,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.space16),

              // Event selector + handle visibility toggle
              Wrap(
                spacing: AppTheme.space8,
                runSpacing: AppTheme.space8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      key: const ValueKey('share_card_event_picker'),
                      onTap: _sharing ? null : _pickEvent,
                      borderRadius: BorderRadius.circular(999),
                      child: GlassPanel(
                        borderRadius: 999,
                        tone: GlassTone.mint,
                        diagonalSheen: false,
                        constraints: const BoxConstraints(minHeight: 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PuzzleGlyph(
                              event: _selectedEvent,
                              size: 14,
                              color: AppTheme.primary,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                _selectedEvent.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.monoDeltaStyle.copyWith(
                                  fontSize: 12,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const CornerCutIcon(
                              CornerCutIconType.chevronDown,
                              size: 13,
                              color: AppTheme.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      key: const ValueKey('share_card_handle_toggle'),
                      onTap: _sharing
                          ? null
                          : () => setState(() => _showHandle = !_showHandle),
                      borderRadius: BorderRadius.circular(999),
                      child: GlassPanel(
                        borderRadius: 999,
                        tone:
                            _showHandle ? GlassTone.mint : GlassTone.neutral,
                        emphasized: _showHandle,
                        diagonalSheen: false,
                        constraints: const BoxConstraints(minHeight: 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CornerCutIcon(
                              _showHandle
                                  ? CornerCutIconType.check
                                  : CornerCutIconType.close,
                              size: 13,
                              color: _showHandle
                                  ? AppTheme.primary
                                  : AppTheme.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                _showHandle ? 'Handle shown' : 'Handle hidden',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.labelStyle.copyWith(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: _showHandle
                                      ? AppTheme.primary
                                      : AppTheme.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.space16),
              GlassActionButton(
                key: const ValueKey('share_card_submit'),
                height: AppTheme.minTouchTarget,
                onPressed: _sharing ? null : _shareCard,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CornerCutIcon(
                      CornerCutIconType.share,
                      size: 16,
                      color: AppTheme.onPrimary,
                    ),
                    const SizedBox(width: 8),
                    Text(_sharing ? 'Rendering…' : 'Share PNG'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fixed `360 × 450` (4:5) smoked-obsidian card rendered cleanly with zero
/// `BackdropFilter` so `RepaintBoundary.toImage` produces crisp `1080 × 1350` output.
class ProfileCardCanvas extends StatelessWidget {
  final Profile profile;
  final WcaEvent event;
  final StatsSummary summary;
  final int streakDays;
  final int totalSolves;
  final bool showHandle;
  final File? avatarFile;
  final File? bannerFile;

  const ProfileCardCanvas({
    super.key,
    required this.profile,
    required this.event,
    required this.summary,
    required this.streakDays,
    required this.totalSolves,
    required this.showHandle,
    this.avatarFile,
    this.bannerFile,
  });

  @override
  Widget build(BuildContext context) {
    final bestSingleText = summary.bestSingle.format();
    final bestAo5Text = summary.bestAo5.format();
    final bestAo12Text = summary.bestAo12.format();
    final solvesFormatted = NumberFormat.decimalPattern().format(totalSolves);
    final hasBestSingle =
        !summary.bestSingle.isMissing && !summary.bestSingle.isDnf;

    return MediaQuery(
      // Lock exported PNG graphic to 1.0x text scale so device font settings
      // never clip or overflow the fixed 1080×1350 artwork.
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: SizedBox(
      width: kProfileCardLogicalSize.width,
      height: kProfileCardLogicalSize.height,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: Color(0xFF0A0C0E),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Optional profile banner header faded smoothly into obsidian canvas
            if (bannerFile != null)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: 158,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(
                      bannerFile!,
                      fit: BoxFit.cover,
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x990A0C0E),
                            Color(0x550A0C0E),
                            Color(0xD90A0C0E),
                            Color(0xFF0A0C0E),
                          ],
                          stops: [0.0, 0.32, 0.78, 1.0],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            // Soft ambient emerald mist blooms (no BackdropFilter for reliable capture)
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(-0.85, -0.82),
                  radius: 1.05,
                  colors: [
                    Color(0x2B00E5A0),
                    Color(0x0D132620),
                    Color(0x000A0C0E),
                  ],
                  stops: [0.0, 0.45, 1.0],
                ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.75, 0.25),
                  radius: 0.9,
                  colors: [
                    Color(0x1C00E5A0),
                    Color(0x000A0C0E),
                  ],
                  stops: [0.0, 0.75],
                ),
              ),
            ),
            // Subtle inner perimeter frame
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0x268DECD2),
                      width: 1,
                    ),
                  ),
                ),
              ),
            ),
            // Card content
            Padding(
              padding: const EdgeInsets.fromLTRB(26, 26, 26, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top header: brand mark + event pill
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: AppTheme.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        'CORNERCUT',
                        style: AppTheme.sectionLabelStyle.copyWith(
                          fontSize: 10.5,
                          letterSpacing: 2.2,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      GlassPanel(
                        borderRadius: 999,
                        tone: GlassTone.mint,
                        diagonalSheen: false,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PuzzleGlyph(
                              event: event,
                              size: 12,
                              color: AppTheme.primary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              event.shortLabel,
                              style: AppTheme.monoDeltaStyle.copyWith(
                                fontSize: 11,
                                color: AppTheme.textPrimary,
                                height: 1.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Identity row: avatar/initial + display name + optional @handle
                  Row(
                    children: [
                      AvatarHaloRing(
                        padding: 2.5,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: Color(0xFF0A0D0E),
                            shape: BoxShape.circle,
                          ),
                          child: CircleAvatar(
                            radius: 25,
                            backgroundColor: AppTheme.surfaceRaised,
                            backgroundImage: avatarFile != null
                                ? FileImage(avatarFile!)
                                : null,
                            child: avatarFile != null
                                ? null
                                : Text(
                                    profile.initial,
                                    style: AppTheme.titleStyle.copyWith(
                                      fontSize: 22,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profile.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.titleStyle.copyWith(
                                fontSize: 21,
                                height: 1.15,
                              ),
                            ),
                            if (showHandle) ...[
                              const SizedBox(height: 3),
                              Text(
                                profile.handle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.monoDeltaStyle.copyWith(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Hero Best Single card
                  GlassPanel(
                    borderRadius: 18,
                    tone: hasBestSingle ? GlassTone.mint : GlassTone.neutral,
                    emphasized: hasBestSingle,
                    topBottomGlow: hasBestSingle,
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'BEST SINGLE · ${event.label.toUpperCase()}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.sectionLabelStyle.copyWith(
                            fontSize: 10,
                            letterSpacing: 1.4,
                            color: hasBestSingle
                                ? AppTheme.primary
                                : AppTheme.textMuted,
                          ),
                        ),
                        const SizedBox(height: 8),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            bestSingleText,
                            style: AppTheme.heroStatStyle.copyWith(
                              fontSize: 48,
                              height: 1.0,
                              color: summary.bestSingle.isDnf
                                  ? AppTheme.duel
                                  : (hasBestSingle
                                      ? AppTheme.textPrimary
                                      : AppTheme.textMuted),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Best Ao5 / Best Ao12 row
                  Row(
                    children: [
                      Expanded(
                        child: _MiniStatCard(
                          label: 'BEST AO5',
                          value: bestAo5Text,
                          isDnf: summary.bestAo5.isDnf,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MiniStatCard(
                          label: 'BEST AO12',
                          value: bestAo12Text,
                          isDnf: summary.bestAo12.isDnf,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Subtle divider
                  Container(
                    height: 1,
                    color: const Color(0x2E7D8D93),
                  ),
                  const SizedBox(height: 16),

                  // Unified streak & total solves
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CustomPaint(
                                  size: const Size.square(16),
                                  painter: _StaticFlamePainter(
                                    active: streakDays > 0,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    '$streakDays ${streakDays == 1 ? 'DAY' : 'DAYS'}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.monoBodyStyle.copyWith(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: streakDays > 0
                                          ? AppTheme.streak
                                          : AppTheme.textMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'CURRENT STREAK',
                              style: AppTheme.sectionLabelStyle.copyWith(
                                fontSize: 9.5,
                                color: AppTheme.textTertiary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '$solvesFormatted ${totalSolves == 1 ? 'SOLVE' : 'SOLVES'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.monoBodyStyle.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'TOTAL (ALL)',
                              style: AppTheme.sectionLabelStyle.copyWith(
                                fontSize: 9.5,
                                color: AppTheme.textTertiary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),

                  // Quiet footer mark
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          'Pure timing. Zero noise.',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.labelStyle.copyWith(
                            fontSize: 10.5,
                            color: AppTheme.textTertiary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'manmit-s.github.io/cornercut',
                        style: AppTheme.monoDeltaStyle.copyWith(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  final String label;
  final String value;
  final bool isDnf;

  const _MiniStatCard({
    required this.label,
    required this.value,
    required this.isDnf,
  });

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      borderRadius: 15,
      diagonalSheen: false,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTheme.sectionLabelStyle.copyWith(
              fontSize: 9.5,
              letterSpacing: 1.2,
              color: AppTheme.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTheme.statValueStyle.copyWith(
                fontSize: 22,
                color: isDnf ? AppTheme.duel : AppTheme.textPrimary,
                height: 1.05,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StaticFlamePainter extends CustomPainter {
  final bool active;

  const _StaticFlamePainter({required this.active});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.save();
    canvas.scale(s, s);
    final outer = Path()
      ..moveTo(12.2, 2.2)
      ..cubicTo(15.2, 6.2, 18.6, 8.8, 18.6, 13.7)
      ..cubicTo(18.6, 18.1, 15.6, 21.4, 12.0, 21.4)
      ..cubicTo(8.3, 21.4, 5.4, 18.1, 5.4, 13.9)
      ..cubicTo(5.4, 10.7, 7.1, 8.4, 8.8, 6.8)
      ..cubicTo(8.6, 9.1, 9.8, 10.4, 10.5, 10.6)
      ..cubicTo(10.0, 7.8, 10.6, 4.9, 12.2, 2.2)
      ..close();
    final inner = Path()
      ..moveTo(12.0, 12.2)
      ..cubicTo(13.4, 14.0, 14.5, 15.4, 14.5, 17.3)
      ..cubicTo(14.5, 19.0, 13.4, 20.1, 12.0, 20.1)
      ..cubicTo(10.6, 20.1, 9.5, 19.0, 9.5, 17.3)
      ..cubicTo(9.5, 15.4, 10.6, 14.0, 12.0, 12.2)
      ..close();
    canvas.drawPath(
      outer,
      Paint()..color = active ? AppTheme.streak : AppTheme.textTertiary,
    );
    canvas.drawPath(
      inner,
      Paint()
        ..color = active
            ? const Color(0xFFFFD180)
            : AppTheme.textMuted.withValues(alpha: 0.4),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StaticFlamePainter oldDelegate) =>
      oldDelegate.active != active;
}
