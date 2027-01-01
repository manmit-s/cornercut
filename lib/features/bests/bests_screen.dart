import 'package:cornercut/app.dart';
import 'package:cornercut/core/models/wca_event.dart';
import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/utils/stats_calculator.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/core/widgets/cornercut_icons.dart';
import 'package:cornercut/core/widgets/cornercut_toast.dart';
import 'package:cornercut/core/widgets/event_picker_sheet.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/features/bests/bests_providers.dart';
import 'package:cornercut/features/home/widgets/self_solving_cube.dart';
import 'package:cornercut/features/profile/widgets/solve_detail_sheet.dart';
import 'package:cornercut/features/timer/timer_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Dedicated Records / Bests screen showcasing personal record ladder,
/// Sub-X barriers, pace distribution, PB single progression, and consistency.
class BestsScreen extends ConsumerWidget {
  /// When true, hides the Back button (e.g. when embedded in the Stats tab).
  final bool embedded;

  const BestsScreen({super.key, this.embedded = false});

  String _formatDuration(int totalMs) {
    final totalSec = totalMs ~/ 1000;
    final hours = totalSec ~/ 3600;
    final minutes = (totalSec % 3600) ~/ 60;
    final seconds = totalSec % 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    if (minutes > 0) {
      return '${minutes}m ${seconds}s';
    }
    return '${seconds}s';
  }

  void _showAverageWindowDialog(
    BuildContext context, {
    required String title,
    required BestRecord record,
  }) {
    if (record.window.isEmpty) {
      return;
    }
    showDialog<void>(
      context: context,
      barrierColor: const Color(0xB807090A),
      builder: (dialogContext) => Dialog(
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
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(AppTheme.screenPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppTheme.sectionLabelStyle.copyWith(
                            color: AppTheme.textMuted,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          record.stat.format(),
                          style: AppTheme.statValueStyle.copyWith(
                            fontSize: 28,
                            color: AppTheme.primary,
                            shadows: [
                              Shadow(
                                color: AppTheme.primary.withValues(alpha: 0.38),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  GlassIconButton(
                    icon: CornerCutIconType.close,
                    tooltip: 'Close',
                    visualSize: 36,
                    iconSize: 16,
                    color: AppTheme.textMuted,
                    onPressed: () => Navigator.of(dialogContext).pop(),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.space12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 300),
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: AppTheme.space8,
                    runSpacing: AppTheme.space8,
                    children: [
                      for (final item in record.window)
                        Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                              Navigator.of(dialogContext).pop();
                              showSolveDetailSheet(context, item.solveId);
                            },
                            child: GlassPanel(
                              borderRadius: 10,
                              tone: item.isDropped
                                  ? GlassTone.neutral
                                  : GlassTone.mint,
                              diagonalSheen: false,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              child: Text(
                                item.display,
                                style: AppTheme.monoDeltaStyle.copyWith(
                                  fontSize: 13,
                                  color: item.isDropped
                                      ? AppTheme.textTertiary
                                      : AppTheme.textPrimary,
                                  decoration: item.isDropped
                                      ? TextDecoration.lineThrough
                                      : null,
                                  decorationColor: AppTheme.textTertiary,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.space12),
              Text(
                'Tap any solve to inspect its scramble. Struck times were dropped.',
                style: AppTheme.labelStyle.copyWith(
                  fontSize: 11.5,
                  color: AppTheme.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(bestsViewDataProvider);
    final activeEvent = ref.watch(activeEventProvider);
    final isMo3Event = activeEvent.rankFormat == WcaRankFormat.mo3;
    final report = data.report;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final dateFmt = DateFormat('MMM d, yyyy');

    return AmbientBackdrop(
      topLeftMist: true,
      topRightMist: true,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          automaticallyImplyLeading: false,
          leadingWidth: embedded ? 0 : 58,
          titleSpacing: embedded ? AppTheme.screenPadding : 6,
          leading: embedded
              ? null
              : Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: GlassIconButton(
                    icon: CornerCutIconType.arrowBack,
                    tooltip: 'Back',
                    visualSize: 38,
                    iconSize: 18,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ),
          title: const Text('Bests'),
          actions: const [
            Padding(
              padding: EdgeInsets.only(right: AppTheme.space16),
              child: Center(
                child: EventPickerPill(compact: true),
              ),
            ),
          ],
        ),
        body: SafeArea(
          bottom: !embedded,
          child: data.totalSolves == 0
              ? Padding(
                  padding: EdgeInsets.only(
                    bottom: embedded
                        ? MediaQuery.viewPaddingOf(context).bottom +
                            BottomDockScope.insetOf(context)
                        : 0.0,
                  ),
                  child: _EmptyBestsView(
                    reduceMotion: reduceMotion,
                    onStartSolving: () {
                      Navigator.of(context)
                          .push(buildAppRoute(const TimerScreen()));
                    },
                  ),
                )
              : SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    AppTheme.screenPadding,
                    AppTheme.space8,
                    AppTheme.screenPadding,
                    AppTheme.space32 +
                        (embedded
                            ? MediaQuery.viewPaddingOf(context).bottom +
                                BottomDockScope.insetOf(context)
                            : 0.0),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. Personal Record Ladder
                      Padding(
                        padding: const EdgeInsets.only(left: AppTheme.space4),
                        child: Text(
                          'PERSONAL RECORDS',
                          style: AppTheme.sectionLabelStyle,
                        ),
                      ),
                      const SizedBox(height: AppTheme.space8),
                      _BestSingleHeroCard(
                        record: report.bestSingle,
                        dateLabel: report.bestSingle.achievedAt == null
                            ? null
                            : dateFmt
                                .format(report.bestSingle.achievedAt!.toLocal()),
                        onTap: report.bestSingle.solveId == null
                            ? null
                            : () => showSolveDetailSheet(
                                  context,
                                  report.bestSingle.solveId!,
                                ),
                      ),
                      const SizedBox(height: AppTheme.space12),
                      _BestAo5Card(
                        title: isMo3Event ? 'BEST MO3' : 'BEST AO5',
                        record: isMo3Event ? report.bestMo3 : report.bestAo5,
                        dateLabel: (isMo3Event
                                    ? report.bestMo3.achievedAt
                                    : report.bestAo5.achievedAt) ==
                                null
                            ? null
                            : dateFmt.format(
                                (isMo3Event
                                        ? report.bestMo3.achievedAt!
                                        : report.bestAo5.achievedAt!)
                                    .toLocal(),
                              ),
                        onTap: (isMo3Event
                                    ? report.bestMo3.window
                                    : report.bestAo5.window)
                                .isEmpty
                            ? null
                            : () => _showAverageWindowDialog(
                                  context,
                                  title: isMo3Event
                                      ? 'BEST MO3 WINDOW'
                                      : 'BEST AO5 WINDOW',
                                  record: isMo3Event
                                      ? report.bestMo3
                                      : report.bestAo5,
                                ),
                      ),
                      const SizedBox(height: AppTheme.space12),
                      Row(
                        children: [
                          Expanded(
                            child: _RecordMiniCard(
                              label: isMo3Event ? 'BEST AO5' : 'BEST MO3',
                              record:
                                  isMo3Event ? report.bestAo5 : report.bestMo3,
                              onTap: (isMo3Event
                                          ? report.bestAo5.window
                                          : report.bestMo3.window)
                                      .isEmpty
                                  ? null
                                  : () => _showAverageWindowDialog(
                                        context,
                                        title: isMo3Event
                                            ? 'BEST AO5 WINDOW'
                                            : 'BEST MO3 WINDOW',
                                        record: isMo3Event
                                            ? report.bestAo5
                                            : report.bestMo3,
                                      ),
                            ),
                          ),
                          const SizedBox(width: AppTheme.space8),
                          Expanded(
                            child: _RecordMiniCard(
                              label: 'BEST AO12',
                              record: report.bestAo12,
                              onTap: report.bestAo12.window.isEmpty
                                  ? null
                                  : () => _showAverageWindowDialog(
                                        context,
                                        title: 'BEST AO12 WINDOW',
                                        record: report.bestAo12,
                                      ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.space8),
                      Row(
                        children: [
                          Expanded(
                            child: _RecordMiniCard(
                              label: 'BEST AO50',
                              record: report.bestAo50,
                              onTap: report.bestAo50.window.isEmpty
                                  ? null
                                  : () => _showAverageWindowDialog(
                                        context,
                                        title: 'BEST AO50 WINDOW',
                                        record: report.bestAo50,
                                      ),
                            ),
                          ),
                          const SizedBox(width: AppTheme.space8),
                          Expanded(
                            child: _RecordMiniCard(
                              label: 'BEST AO100',
                              record: report.bestAo100,
                              onTap: report.bestAo100.window.isEmpty
                                  ? null
                                  : () => _showAverageWindowDialog(
                                        context,
                                        title: 'BEST AO100 WINDOW',
                                        record: report.bestAo100,
                                      ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.space24),

                      // 2. Sub-X Barriers (hidden for FMC)
                      if (report.subBarriers.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(left: AppTheme.space4),
                          child: Text(
                            'SUB-X BARRIERS',
                            style: AppTheme.sectionLabelStyle,
                          ),
                        ),
                        const SizedBox(height: AppTheme.space8),
                        Wrap(
                          spacing: AppTheme.space8,
                          runSpacing: AppTheme.space8,
                          children: [
                            for (final barrier in report.subBarriers)
                              _BarrierChip(barrier: barrier),
                          ],
                        ),
                        const SizedBox(height: AppTheme.space24),
                      ],

                      // 3. Time Distribution Histogram
                      if (report.distribution.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(left: AppTheme.space4),
                          child: Text(
                            'TIME DISTRIBUTION',
                            style: AppTheme.sectionLabelStyle,
                          ),
                        ),
                        const SizedBox(height: AppTheme.space8),
                        _DistributionCard(
                          buckets: report.distribution,
                          totalNumeric: report.consistency.okCount +
                              report.consistency.plus2Count,
                        ),
                        const SizedBox(height: AppTheme.space24),
                      ],

                      // 4. PB Single Progression Ledger
                      if (report.pbProgressionNewestFirst.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(left: AppTheme.space4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'PB PROGRESSION',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.sectionLabelStyle,
                                ),
                              ),
                              Text(
                                '${report.pbProgressionNewestFirst.length} ${report.pbProgressionNewestFirst.length == 1 ? 'record' : 'records'}',
                                style: AppTheme.monoDeltaStyle.copyWith(
                                  fontSize: 11,
                                  color: AppTheme.textTertiary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppTheme.space8),
                        GlassPanel(
                          borderRadius: 18,
                          child: Column(
                            children: [
                              for (int i = 0;
                                  i <
                                      report.pbProgressionNewestFirst
                                          .take(15)
                                          .length;
                                  i++) ...[
                                if (i > 0)
                                  Container(
                                    height: 1,
                                    color: const Color(0x2E7D8D93),
                                  ),
                                _PbHistoryRow(
                                  entry: report.pbProgressionNewestFirst[i],
                                  isCurrentBest: i == 0,
                                  onTap: () => showSolveDetailSheet(
                                    context,
                                    report.pbProgressionNewestFirst[i].solveId,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: AppTheme.space24),
                      ],

                      // 5. Consistency & Volume
                      Padding(
                        padding: const EdgeInsets.only(left: AppTheme.space4),
                        child: Text(
                          'CONSISTENCY & VOLUME',
                          style: AppTheme.sectionLabelStyle,
                        ),
                      ),
                      const SizedBox(height: AppTheme.space8),
                      Row(
                        children: [
                          Expanded(
                            child: _MiniStatGlass(
                              label: 'CONSISTENCY (σ)',
                              value: report.consistency.stdDevCs == null
                                  ? '--'
                                  : '±${formatCentiseconds(report.consistency.stdDevCs!)}',
                            ),
                          ),
                          const SizedBox(width: AppTheme.space8),
                          Expanded(
                            child: _MiniStatGlass(
                              label: 'LONGEST STREAK',
                              value:
                                  '${report.consistency.longestStreakDays} ${report.consistency.longestStreakDays == 1 ? 'day' : 'days'}',
                              accentColor:
                                  report.consistency.longestStreakDays > 0
                                      ? AppTheme.streak
                                      : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.space8),
                      Row(
                        children: [
                          Expanded(
                            child: _MiniStatGlass(
                              label: 'BEST DAY',
                              value:
                                  '${report.consistency.mostSolvesInDay} ${report.consistency.mostSolvesInDay == 1 ? 'solve' : 'solves'}',
                            ),
                          ),
                          const SizedBox(width: AppTheme.space8),
                          Expanded(
                            child: _MiniStatGlass(
                              label: 'TIME SOLVING',
                              value: _formatDuration(
                                report.consistency.totalSolvingMs,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.space12),
                      _CleanRateCard(stats: report.consistency),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _BestSingleHeroCard extends StatelessWidget {
  final BestRecord record;
  final String? dateLabel;
  final VoidCallback? onTap;

  const _BestSingleHeroCard({
    required this.record,
    required this.dateLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isNumeric = !record.stat.isMissing && !record.stat.isDnf;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: reduceMotion ? 1.0 : 0.0, end: 1.0),
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 1100),
      curve: AppTheme.motionEaseOut,
      builder: (context, progress, child) {
        final sheen =
            (isNumeric && !reduceMotion && progress > 0.16 && progress < 1.0)
                ? ((progress - 0.16) / 0.84).clamp(0.0, 1.0)
                : 0.0;
        final enterOpacity = (progress / 0.32).clamp(0.0, 1.0);
        final enterY = (1.0 - enterOpacity) * 18.0;
        return Opacity(
          opacity: enterOpacity,
          child: Transform.translate(
            offset: Offset(0, enterY),
            child: Stack(
              children: [
                child!,
                if (sheen > 0.0 && sheen < 1.0)
                  Positioned.fill(
                    child: MetallicSheenOverlay(
                      progress: sheen,
                      borderRadius: 20,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: GlassPanel(
            borderRadius: 20,
            tone: isNumeric ? GlassTone.mint : GlassTone.neutral,
            emphasized: isNumeric,
            topBottomGlow: isNumeric,
            blur: true,
            padding: const EdgeInsets.all(AppTheme.screenPadding),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'BEST SINGLE',
                        style: AppTheme.sectionLabelStyle.copyWith(
                          fontSize: 10.5,
                          color: isNumeric
                            ? AppTheme.textPrimary.withValues(alpha: 0.72)
                            : AppTheme.textTertiary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        record.stat.format(),
                        style: AppTheme.heroStatStyle.copyWith(
                          fontSize: 44,
                          color: record.stat.isDnf
                              ? AppTheme.duel
                              : (isNumeric
                                  ? AppTheme.primary
                                  : AppTheme.textPrimary),
                          shadows: isNumeric
                              ? [
                                  Shadow(
                                    color:
                                        AppTheme.primary.withValues(alpha: 0.45),
                                    blurRadius: 18,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    ),
                    if (dateLabel != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        onTap != null
                            ? '$dateLabel · Tap to view scramble'
                            : dateLabel!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.labelStyle.copyWith(
                          fontSize: 11.5,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppTheme.space12),
              GlassPanel(
                borderRadius: 14,
                tone: isNumeric ? GlassTone.mint : GlassTone.neutral,
                emphasized: isNumeric,
                diagonalSheen: false,
                width: 48,
                height: 48,
                child: Center(
                  child: CornerCutIcon(
                    CornerCutIconType.bests,
                    size: 24,
                    color: isNumeric ? AppTheme.primary : AppTheme.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

class _BestAo5Card extends StatelessWidget {
  final String title;
  final BestRecord record;
  final String? dateLabel;
  final VoidCallback? onTap;

  const _BestAo5Card({
    this.title = 'BEST AO5',
    required this.record,
    required this.dateLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: GlassPanel(
          borderRadius: 18,
          padding: const EdgeInsets.all(AppTheme.space16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: AppTheme.sectionLabelStyle.copyWith(
                      fontSize: 10.5,
                      color: AppTheme.textTertiary,
                    ),
                  ),
                  if (dateLabel != null)
                    Text(
                      dateLabel!,
                      style: AppTheme.monoDeltaStyle.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textTertiary,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                record.stat.format(),
                style: AppTheme.statValueStyle.copyWith(
                  fontSize: 28,
                  color: record.stat.isDnf
                      ? AppTheme.duel
                      : AppTheme.textPrimary,
                ),
              ),
              if (record.window.isNotEmpty) ...[
                const SizedBox(height: AppTheme.space8),
                Wrap(
                  spacing: AppTheme.space8,
                  runSpacing: 4,
                  children: [
                    for (final item in record.window)
                      Text(
                        item.display,
                        style: AppTheme.monoDeltaStyle.copyWith(
                          fontSize: 12,
                          color: item.isDropped
                              ? AppTheme.textTertiary
                              : AppTheme.textPrimary,
                          fontWeight: item.isDropped
                              ? FontWeight.w500
                              : FontWeight.w600,
                          decoration: item.isDropped
                              ? TextDecoration.lineThrough
                              : null,
                          decorationColor: AppTheme.textTertiary,
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RecordMiniCard extends StatelessWidget {
  final String label;
  final BestRecord record;
  final VoidCallback? onTap;

  const _RecordMiniCard({
    required this.label,
    required this.record,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dateText = record.achievedAt == null
        ? null
        : DateFormat('MMM d').format(record.achievedAt!.toLocal());

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: GlassPanel(
          borderRadius: 16,
          padding: const EdgeInsets.all(AppTheme.space12 + 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.sectionLabelStyle.copyWith(
                        fontSize: 10,
                        color: AppTheme.textTertiary,
                      ),
                    ),
                  ),
                  if (dateText != null)
                    Text(
                      dateText,
                      style: AppTheme.monoDeltaStyle.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textTertiary,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  record.stat.format(),
                  style: AppTheme.statValueStyle.copyWith(
                    color: record.stat.isDnf
                        ? AppTheme.duel
                        : (record.stat.isMissing
                            ? AppTheme.textTertiary
                            : AppTheme.textPrimary),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarrierChip extends StatelessWidget {
  final SubBarrier barrier;

  const _BarrierChip({required this.barrier});

  @override
  Widget build(BuildContext context) {
    final broken = barrier.singleBroken;
    return GlassPanel(
      borderRadius: 10,
      tone: broken ? GlassTone.mint : GlassTone.neutral,
      emphasized: barrier.ao5Broken,
      diagonalSheen: false,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (broken) ...[
            const CornerCutIcon(
              CornerCutIconType.check,
              size: 12,
              color: AppTheme.primary,
            ),
            const SizedBox(width: 5),
          ],
          Text(
            barrier.label,
            style: AppTheme.monoDeltaStyle.copyWith(
              fontSize: 11.5,
              color: broken ? AppTheme.primary : AppTheme.textTertiary,
            ),
          ),
          if (barrier.ao5Broken) ...[
            const SizedBox(width: 5),
            Text(
              'Ao5',
              style: AppTheme.monoDeltaStyle.copyWith(
                fontSize: 9.5,
                color: AppTheme.textPrimary.withValues(alpha: 0.78),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DistributionCard extends StatelessWidget {
  final List<TimeBucket> buckets;
  final int totalNumeric;

  const _DistributionCard({
    required this.buckets,
    required this.totalNumeric,
  });

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      borderRadius: 18,
      padding: const EdgeInsets.all(AppTheme.space16),
      child: Column(
        children: [
          for (int i = 0; i < buckets.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Row(
              children: [
                SizedBox(
                  width: 62,
                  child: Text(
                    buckets[i].label,
                    style: AppTheme.monoDeltaStyle.copyWith(
                      fontSize: 11.5,
                      color: buckets[i].isFastest
                          ? AppTheme.primary
                          : AppTheme.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: AppTheme.space8),
                Expanded(
                  child: Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: const Color(0x551E2629),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(
                          begin: MediaQuery.disableAnimationsOf(context)
                              ? buckets[i].fraction.clamp(0.05, 1.0)
                              : 0.0,
                          end: buckets[i].fraction.clamp(0.05, 1.0),
                        ),
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : Duration(milliseconds: 640 + i * 75),
                        curve: AppTheme.motionEaseOut,
                        builder: (context, animatedFactor, child) =>
                            FractionallySizedBox(
                          widthFactor: animatedFactor.clamp(0.0, 1.0),
                          child: child,
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            gradient: buckets[i].isFastest
                                ? const LinearGradient(
                                    colors: [
                                      AppTheme.primaryLedge,
                                      AppTheme.primary,
                                    ],
                                  )
                                : const LinearGradient(
                                    colors: [
                                      Color(0xFF3E4B50),
                                      Color(0xFF6B7D83),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppTheme.space8),
                SizedBox(
                  width: 34,
                  child: Text(
                    '${buckets[i].count}',
                    textAlign: TextAlign.right,
                    style: AppTheme.monoDeltaStyle.copyWith(
                      fontSize: 11.5,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                SizedBox(
                  width: 36,
                  child: Text(
                    totalNumeric == 0
                        ? '0%'
                        : '${((buckets[i].count / totalNumeric) * 100).round()}%',
                    textAlign: TextAlign.right,
                    style: AppTheme.monoDeltaStyle.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textTertiary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _PbHistoryRow extends StatelessWidget {
  final PbHistoryEntry entry;
  final bool isCurrentBest;
  final VoidCallback onTap;

  const _PbHistoryRow({
    required this.entry,
    required this.isCurrentBest,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final formatted = formatCentiseconds(entry.centiseconds);
    final display =
        entry.penalty == SolvePenalty.plus2 ? '$formatted+' : formatted;
    final dateStr = DateFormat('MMM d').format(entry.achievedAt.toLocal());

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.space16,
          vertical: 12,
        ),
        child: Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCurrentBest ? AppTheme.primary : AppTheme.borderStrong,
                boxShadow: isCurrentBest
                    ? [
                        BoxShadow(
                          color: AppTheme.primary.withValues(alpha: 0.55),
                          blurRadius: 8,
                        ),
                      ]
                    : null,
              ),
            ),
            const SizedBox(width: AppTheme.space12),
            Expanded(
              child: Text(
                display,
                style: AppTheme.monoBodyStyle.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: isCurrentBest ? AppTheme.primary : AppTheme.textPrimary,
                ),
              ),
            ),
            if (entry.deltaCs != null) ...[
              Text(
                formatSignedCentiseconds(entry.deltaCs!),
                style: AppTheme.monoDeltaStyle.copyWith(
                  fontSize: 12,
                  color: AppTheme.primary.withValues(alpha: 0.9),
                ),
              ),
              const SizedBox(width: AppTheme.space12),
            ],
            Text(
              dateStr,
              style: AppTheme.monoDeltaStyle.copyWith(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: AppTheme.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStatGlass extends StatelessWidget {
  final String label;
  final String value;
  final Color? accentColor;

  const _MiniStatGlass({
    required this.label,
    required this.value,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      borderRadius: 16,
      padding: const EdgeInsets.all(AppTheme.space12 + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              style: AppTheme.sectionLabelStyle.copyWith(
                fontSize: 10,
                color: AppTheme.textTertiary,
              ),
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTheme.statValueStyle.copyWith(
                fontSize: 19,
                color: accentColor ?? AppTheme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CleanRateCard extends StatelessWidget {
  final ConsistencyStats stats;

  const _CleanRateCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    final total = stats.totalCount;
    final okPct = total == 0 ? 0 : ((stats.okCount / total) * 100).round();
    final plus2Pct =
        total == 0 ? 0 : ((stats.plus2Count / total) * 100).round();
    final dnfPct = total == 0 ? 0 : ((stats.dnfCount / total) * 100).round();

    return GlassPanel(
      borderRadius: 16,
      padding: const EdgeInsets.all(AppTheme.space12 + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'CLEAN RATE',
                style: AppTheme.sectionLabelStyle.copyWith(
                  fontSize: 10,
                  color: AppTheme.textTertiary,
                ),
              ),
              const SizedBox(width: AppTheme.space8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    'OK $okPct% · +2 $plus2Pct% · DNF $dnfPct%',
                    maxLines: 1,
                    style: AppTheme.monoDeltaStyle.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.space8),
          Container(
            height: 6,
            decoration: BoxDecoration(
              color: const Color(0x551E2629),
              borderRadius: BorderRadius.circular(999),
            ),
            clipBehavior: Clip.antiAlias,
            child: total == 0
                ? null
                : TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      begin:
                          MediaQuery.disableAnimationsOf(context) ? 1.0 : 0.0,
                      end: 1.0,
                    ),
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 740),
                    curve: AppTheme.motionEaseOut,
                    builder: (context, factor, child) => Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: factor.clamp(0.0, 1.0),
                        child: child,
                      ),
                    ),
                    child: Row(
                      children: [
                        if (stats.okCount > 0)
                          Expanded(
                            flex: stats.okCount,
                            child: Container(color: AppTheme.primary),
                          ),
                        if (stats.plus2Count > 0)
                          Expanded(
                            flex: stats.plus2Count,
                            child: Container(color: AppTheme.inspection),
                          ),
                        if (stats.dnfCount > 0)
                          Expanded(
                            flex: stats.dnfCount,
                            child: Container(color: AppTheme.duel),
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _EmptyBestsView extends StatelessWidget {
  final bool reduceMotion;
  final VoidCallback onStartSolving;

  const _EmptyBestsView({
    required this.reduceMotion,
    required this.onStartSolving,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        child: GlassPanel(
          borderRadius: 20,
          blur: true,
          mintBottomRim: true,
          padding: const EdgeInsets.all(AppTheme.space24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const LoopingScrambleCube(size: 76),
              const SizedBox(height: AppTheme.space16),
              Text('No records yet', style: AppTheme.titleStyle),
              const SizedBox(height: AppTheme.space4),
              Text(
                'Time your first solve to unlock personal bests and progression.',
                textAlign: TextAlign.center,
                style: AppTheme.labelStyle,
              ),
              const SizedBox(height: AppTheme.space24),
              SizedBox(
                width: 196,
                child: GlassActionButton(
                  onPressed: onStartSolving,
                  child: const Text('Start solving'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
