import 'dart:async';

import 'package:cornercut/core/models/wca_event.dart';
import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/utils/stats_calculator.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/core/widgets/cornercut_icons.dart';
import 'package:cornercut/core/widgets/cornercut_toast.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/data/models/solve.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/features/timer/scramble_providers.dart';
import 'package:cornercut/features/timer/widgets/scramble_banner.dart';
import 'package:cornercut/features/timer/widgets/scramble_net_view.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Opens [SolveDetailSheet] as a frosted smoked-glass floating popup dialog.
Future<void> showSolveDetailSheet(BuildContext context, String solveId) {
  return showDialog<void>(
    context: context,
    barrierColor: const Color(0xB807090A),
    builder: (_) => Dialog(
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
        child: SolveDetailSheet(solveId: solveId),
      ),
    ),
  );
}

/// Floating solve detail popup showing time + date header, 2-line scramble with
/// copy button, 2D scramble net, editable note, penalty toggles, and delete.
class SolveDetailSheet extends ConsumerStatefulWidget {
  final String solveId;

  const SolveDetailSheet({
    super.key,
    required this.solveId,
  });

  @override
  ConsumerState<SolveDetailSheet> createState() => _SolveDetailSheetState();
}

class _SolveDetailSheetState extends ConsumerState<SolveDetailSheet> {
  bool _isBusy = false;

  Future<void> _updatePenalty(Solve solve, SolvePenalty penalty) async {
    if (_isBusy || solve.penalty == penalty) {
      return;
    }
    setState(() => _isBusy = true);
    try {
      await ref
          .read(solveRepositoryProvider)
          .updatePenalty(solve.id, penalty);
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _copyScramble(String scramble) async {
    await Clipboard.setData(ClipboardData(text: scramble));
    if (!mounted) {
      return;
    }
    CornerCutToast.show(
      context,
      message: 'Scramble copied',
      tone: CornerCutToastTone.info,
      icon: CornerCutIconType.copy,
      duration: const Duration(milliseconds: 2200),
    );
  }

  Future<void> _editComment(Solve solve) async {
    final result = await showDialog<String?>(
      context: context,
      builder: (_) => _EditSolveCommentDialog(initialComment: solve.comment),
    );
    if (!mounted || result == null) {
      return;
    }
    setState(() => _isBusy = true);
    try {
      await ref
          .read(solveRepositoryProvider)
          .updateComment(solve.id, result);
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _deleteSolve(Solve solve) async {
    if (_isBusy) {
      return;
    }
    setState(() => _isBusy = true);
    final repo = ref.read(solveRepositoryProvider);
    try {
      await repo.softDeleteSolve(solve.id);
      if (!mounted) {
        return;
      }
      CornerCutToast.show(
        context,
        message: 'Solve deleted',
        tone: CornerCutToastTone.danger,
        actionLabel: 'Undo',
        onAction: () {
          unawaited(repo.restoreSolve(solve.id));
        },
      );
      Navigator.of(context).pop();
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final solves =
        ref.watch(activeSolvesStreamProvider).value ?? const <Solve>[];
    final solve = solves.cast<Solve?>().firstWhere(
          (s) => s?.id == widget.solveId,
          orElse: () => null,
        );

    if (solve == null) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.screenPadding),
          child: Text('Solve not found.', style: AppTheme.bodyStyle),
        ),
      );
    }

    final summary = StatsCalculator.computeSummary(
      solves.reversed.map((s) => s.toStatSolve()).toList(),
    );
    final bestCs = summary.bestSingle.centiseconds;
    final solveCs = effectiveCentiseconds(solve.rawMs, solve.penalty);
    final isPb = bestCs != null && solveCs == bestCs;

    final formattedTime = formatSingle(solve.rawMs, solve.penalty);
    final localDate = solve.createdAt.toLocal();
    final datePart = DateFormat('d MMM yyyy').format(localDate);
    final timePart = DateFormat('HH:mm').format(localDate);
    final isPlus2 = solve.penalty == SolvePenalty.plus2;
    final isDnf = solve.penalty == SolvePenalty.dnf;
    final hasComment =
        solve.comment != null && solve.comment!.trim().isNotEmpty;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Header: Bold time (left) + aligned date/time metadata (right)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: isPlus2 && formattedTime.endsWith('+')
                            ? Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: formattedTime.substring(
                                        0,
                                        formattedTime.length - 1,
                                      ),
                                      style: AppTheme.heroStatStyle.copyWith(
                                        fontSize: 38,
                                      ),
                                    ),
                                    TextSpan(
                                      text: '+',
                                      style: AppTheme.heroStatStyle.copyWith(
                                        fontSize: 38,
                                        color: AppTheme.inspection,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : Text(
                                formattedTime,
                                style: AppTheme.heroStatStyle.copyWith(
                                  fontSize: 38,
                                  color: isDnf
                                      ? AppTheme.duel
                                      : (isPb
                                          ? AppTheme.primary
                                          : AppTheme.textPrimary),
                                ),
                              ),
                      ),
                      if (isPb) ...[
                        const SizedBox(height: 6),
                        GlassPanel(
                          borderRadius: 8,
                          tone: GlassTone.mint,
                          emphasized: true,
                          diagonalSheen: false,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          child: Text(
                            'PERSONAL BEST',
                            style: AppTheme.monoDeltaStyle.copyWith(
                              fontSize: 9.5,
                              color: AppTheme.primary,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppTheme.space12),
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            datePart,
                            maxLines: 1,
                            textAlign: TextAlign.right,
                            style: AppTheme.labelStyle.copyWith(
                              fontSize: 12,
                              height: 1.2,
                              color: AppTheme.textMuted,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const CornerCutIcon(
                            CornerCutIconType.calendar,
                            size: 13,
                            color: AppTheme.textMuted,
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            timePart,
                            textAlign: TextAlign.right,
                            style: AppTheme.monoDeltaStyle.copyWith(
                              fontSize: 11.5,
                              height: 1.2,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.textTertiary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const CornerCutIcon(
                            CornerCutIconType.clock,
                            size: 13,
                            color: AppTheme.textTertiary,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space16),
            Container(height: 1, color: AppTheme.border),
            const SizedBox(height: AppTheme.space16),

            // 2. Scramble text + copy action + event-aware 2D net
            Builder(
              builder: (context) {
                final solveEvent = WcaEvent.fromId(solve.event);
                final formattedScramble =
                    formatScrambleForEvent(solveEvent, solve.scramble);
                final isLarge =
                    solveEvent.layoutTier != ScrambleLayoutTier.compact;
                return GlassPanel(
                  borderRadius: 16,
                  diagonalSheen: false,
                  padding: const EdgeInsets.all(AppTheme.space12 + 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: isLarge
                                ? Text(
                                    formattedScramble,
                                    style: AppTheme.monoDeltaStyle.copyWith(
                                      fontSize:
                                          solveEvent == WcaEvent.minx ? 11 : 12,
                                      height: 1.4,
                                      color: AppTheme.textPrimary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  )
                                : FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      formatScrambleInTwoLines(solve.scramble),
                                      maxLines: 2,
                                      style: AppTheme.monoDeltaStyle.copyWith(
                                        fontSize: 13,
                                        height: 1.5,
                                        color: AppTheme.textPrimary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                          ),
                          const SizedBox(width: AppTheme.space8),
                          Semantics(
                            button: true,
                            label: 'Copy scramble',
                            child: Material(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                              child: InkWell(
                                onTap: () => _copyScramble(solve.scramble),
                                borderRadius: BorderRadius.circular(10),
                                child: const GlassPanel(
                                  borderRadius: 10,
                                  diagonalSheen: false,
                                  width: 36,
                                  height: 36,
                                  child: Center(
                                    child: CornerCutIcon(
                                      CornerCutIconType.copy,
                                      size: 16,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.space16),
                      Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: _SolveDetailNet(
                            event: solveEvent,
                            scramble: solve.scramble,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: AppTheme.space12),

            // 3. Editable comment row
            Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: _isBusy ? null : () => _editComment(solve),
                borderRadius: BorderRadius.circular(14),
                child: GlassPanel(
                  borderRadius: 14,
                  tone: hasComment ? GlassTone.amber : GlassTone.neutral,
                  emphasized: hasComment,
                  diagonalSheen: false,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.space12,
                    vertical: AppTheme.space8 + 3,
                  ),
                  child: Row(
                    children: [
                      CornerCutIcon(
                        hasComment
                            ? CornerCutIconType.commentFilled
                            : CornerCutIconType.comment,
                        size: 16,
                        color: hasComment
                            ? AppTheme.streak
                            : AppTheme.textTertiary,
                      ),
                      const SizedBox(width: AppTheme.space8),
                      Expanded(
                        child: Text(
                          hasComment ? solve.comment! : 'Add a note…',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.labelStyle.copyWith(
                            color: hasComment
                                ? AppTheme.textPrimary
                                : AppTheme.textTertiary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTheme.space8),
                      const CornerCutIcon(
                        CornerCutIconType.edit,
                        size: 15,
                        color: AppTheme.textTertiary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppTheme.space16),

            // 4. Penalty toggles
            Row(
              children: [
                Expanded(
                  child: GlassActionButton(
                    height: AppTheme.minTouchTarget,
                    tone: solve.penalty == SolvePenalty.none
                        ? GlassTone.mint
                        : GlassTone.neutral,
                    emphasized: solve.penalty == SolvePenalty.none,
                    inkColor: solve.penalty == SolvePenalty.none
                        ? AppTheme.primary
                        : AppTheme.textMuted,
                    semanticsLabel: 'Penalty OK',
                    onPressed: () => _updatePenalty(solve, SolvePenalty.none),
                    child: const Text('OK'),
                  ),
                ),
                const SizedBox(width: AppTheme.space8),
                Expanded(
                  child: GlassActionButton(
                    height: AppTheme.minTouchTarget,
                    tone: solve.penalty == SolvePenalty.plus2
                        ? GlassTone.amber
                        : GlassTone.neutral,
                    emphasized: solve.penalty == SolvePenalty.plus2,
                    inkColor: solve.penalty == SolvePenalty.plus2
                        ? AppTheme.inspection
                        : AppTheme.textMuted,
                    semanticsLabel: 'Penalty plus 2 seconds',
                    onPressed: () => _updatePenalty(solve, SolvePenalty.plus2),
                    child: const Text('+2'),
                  ),
                ),
                const SizedBox(width: AppTheme.space8),
                Expanded(
                  child: GlassActionButton(
                    height: AppTheme.minTouchTarget,
                    tone: solve.penalty == SolvePenalty.dnf
                        ? GlassTone.coral
                        : GlassTone.neutral,
                    emphasized: solve.penalty == SolvePenalty.dnf,
                    inkColor: solve.penalty == SolvePenalty.dnf
                        ? AppTheme.duel
                        : AppTheme.textMuted,
                    semanticsLabel: 'Penalty DNF',
                    onPressed: () => _updatePenalty(solve, SolvePenalty.dnf),
                    child: const Text('DNF'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space12),
            Container(height: 1, color: AppTheme.border),
            const SizedBox(height: AppTheme.space4),

            // 5. Footer: Delete solve + Close
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton.icon(
                  onPressed: _isBusy ? null : () => _deleteSolve(solve),
                  icon: const CornerCutIcon(
                    CornerCutIconType.delete,
                    size: 18,
                    color: AppTheme.duel,
                  ),
                  label: Text(
                    'Delete solve',
                    style: AppTheme.labelStyle.copyWith(
                      color: AppTheme.duel,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'Close',
                    style: AppTheme.labelStyle.copyWith(
                      color: AppTheme.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EditSolveCommentDialog extends StatefulWidget {
  final String? initialComment;

  const _EditSolveCommentDialog({this.initialComment});

  @override
  State<_EditSolveCommentDialog> createState() =>
      _EditSolveCommentDialogState();
}

class _EditSolveCommentDialogState extends State<_EditSolveCommentDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialComment ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
        constraints: const BoxConstraints(maxWidth: 400),
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Solve note', style: AppTheme.titleStyle),
            const SizedBox(height: AppTheme.space16),
            TextField(
              controller: _controller,
              autofocus: true,
              maxLines: 3,
              style: AppTheme.bodyStyle,
              textCapitalization: TextCapitalization.sentences,
              decoration: glassInputDecoration(
                hintText: 'Add a comment (e.g. PLL skip, lockup)…',
              ),
            ),
            const SizedBox(height: AppTheme.space24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: AppTheme.space8),
                SizedBox(
                  width: 96,
                  child: GlassActionButton(
                    height: AppTheme.minTouchTarget,
                    onPressed: () =>
                        Navigator.of(context).pop(_controller.text),
                    child: const Text('Save'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Renders the saved solve's 2D scramble diagram — pure-Dart for 3×3-family,
/// official TNoodle SVG XML fetched off-thread for all other WCA events.
class _SolveDetailNet extends ConsumerStatefulWidget {
  final WcaEvent event;
  final String scramble;

  const _SolveDetailNet({
    required this.event,
    required this.scramble,
  });

  @override
  ConsumerState<_SolveDetailNet> createState() => _SolveDetailNetState();
}

class _SolveDetailNetState extends ConsumerState<_SolveDetailNet> {
  String? _svg;

  @override
  void initState() {
    super.initState();
    _loadSvg();
  }

  @override
  void didUpdateWidget(covariant _SolveDetailNet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.event != widget.event ||
        oldWidget.scramble != widget.scramble) {
      _svg = null;
      _loadSvg();
    }
  }

  Future<void> _loadSvg() async {
    if (widget.event.uses3x3Net) {
      return;
    }
    try {
      final rendered = await ref
          .read(scrambleServiceProvider)
          .validateAndDraw(widget.event, widget.scramble);
      if (mounted && rendered != null) {
        setState(() => _svg = rendered);
      }
    } catch (_) {
      // Fallback badge remains visible cleanly.
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;
    final ratio = ScrambleNetView.aspectRatioFor(widget.event);
    final maxW = (screenW - 88).clamp(200.0, 320.0);
    final height = widget.event.uses3x3Net
        ? 108.0
        : (maxW / ratio).clamp(96.0, 148.0);
    return ScrambleNetView(
      event: widget.event,
      scramble: widget.scramble,
      svg: _svg,
      height: height,
    );
  }
}
