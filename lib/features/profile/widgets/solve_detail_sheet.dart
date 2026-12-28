import 'dart:async';

import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/core/utils/stats_calculator.dart';
import 'package:chronospin/core/utils/time_formatter.dart';
import 'package:chronospin/core/widgets/chunky_button.dart';
import 'package:chronospin/core/widgets/cornercut_icons.dart';
import 'package:chronospin/core/widgets/cornercut_toast.dart';
import 'package:chronospin/data/models/solve.dart';
import 'package:chronospin/data/repositories/database_providers.dart';
import 'package:chronospin/features/timer/widgets/scramble_banner.dart';
import 'package:chronospin/features/timer/widgets/scramble_net.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Opens [SolveDetailSheet] as a sharp floating dark popup dialog.
Future<void> showSolveDetailSheet(BuildContext context, String solveId) {
  return showDialog<void>(
    context: context,
    barrierColor: const Color(0xB30B0C0F),
    builder: (_) => Dialog(
      backgroundColor: AppTheme.surface,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppTheme.screenPadding,
        vertical: AppTheme.space24,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.sheetRadius),
        side: const BorderSide(color: AppTheme.borderStrong, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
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
            // 1. Header: Bold time (left) + calendar date/clock (right)
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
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
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.mintWash,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: AppTheme.primary.withValues(alpha: 0.45),
                              width: 1,
                            ),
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
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CornerCutIcon(
                        CornerCutIconType.calendar,
                        size: 16,
                        color: AppTheme.textTertiary,
                      ),
                      const SizedBox(width: AppTheme.space8),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              datePart,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.labelStyle.copyWith(
                                fontSize: 12,
                                color: AppTheme.textMuted,
                              ),
                            ),
                            Text(
                              timePart,
                              style: AppTheme.monoDeltaStyle.copyWith(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.textTertiary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space16),
            Container(height: 1, color: AppTheme.border),
            const SizedBox(height: AppTheme.space16),

            // 2. Scramble text + copy action + 2D cube net
            Container(
              padding: const EdgeInsets.all(AppTheme.space12),
              decoration: BoxDecoration(
                color: AppTheme.bg,
                borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
                border: Border.all(color: AppTheme.border, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: FittedBox(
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
                          color: AppTheme.surfaceRaised,
                          borderRadius:
                              BorderRadius.circular(AppTheme.chipRadius),
                          child: InkWell(
                            onTap: () => _copyScramble(solve.scramble),
                            borderRadius:
                                BorderRadius.circular(AppTheme.chipRadius),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(
                                  AppTheme.chipRadius,
                                ),
                                border: Border.all(
                                  color: AppTheme.borderStrong,
                                  width: 1,
                                ),
                              ),
                              child: const Center(
                                child: CornerCutIcon(
                                  CornerCutIconType.copy,
                                  size: 16,
                                  color: AppTheme.textMuted,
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
                      child: ScrambleNet(
                        scramble: solve.scramble,
                        height: 108,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTheme.space12),

            // 3. Editable comment row
            Material(
              color: hasComment ? AppTheme.surfaceRaised : AppTheme.bg,
              borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
              child: InkWell(
                onTap: _isBusy ? null : () => _editComment(solve),
                borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.space12,
                    vertical: AppTheme.space8 + 2,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
                    border: Border.all(
                      color: hasComment
                          ? AppTheme.streak.withValues(alpha: 0.4)
                          : AppTheme.border,
                      width: 1,
                    ),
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
                  child: ChunkyButton(
                    height: AppTheme.minTouchTarget,
                    variant: solve.penalty == SolvePenalty.none
                        ? ChunkyButtonVariant.selected
                        : ChunkyButtonVariant.secondary,
                    semanticsLabel: 'Penalty OK',
                    onPressed: () => _updatePenalty(solve, SolvePenalty.none),
                    child: const Text('OK'),
                  ),
                ),
                const SizedBox(width: AppTheme.space8),
                Expanded(
                  child: ChunkyButton(
                    height: AppTheme.minTouchTarget,
                    variant: solve.penalty == SolvePenalty.plus2
                        ? ChunkyButtonVariant.warning
                        : ChunkyButtonVariant.secondary,
                    semanticsLabel: 'Penalty plus 2 seconds',
                    onPressed: () => _updatePenalty(solve, SolvePenalty.plus2),
                    child: const Text('+2'),
                  ),
                ),
                const SizedBox(width: AppTheme.space8),
                Expanded(
                  child: ChunkyButton(
                    height: AppTheme.minTouchTarget,
                    variant: solve.penalty == SolvePenalty.dnf
                        ? ChunkyButtonVariant.danger
                        : ChunkyButtonVariant.secondary,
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
    return AlertDialog(
      backgroundColor: AppTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
        side: const BorderSide(color: AppTheme.borderStrong, width: 1),
      ),
      title: Text('Solve note', style: AppTheme.titleStyle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLines: 3,
        style: AppTheme.bodyStyle,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          hintText: 'Add a comment (e.g. PLL skip, lockup)…',
          hintStyle: AppTheme.labelStyle,
          filled: true,
          fillColor: AppTheme.bg,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
            borderSide: const BorderSide(color: AppTheme.border, width: 1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
            borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ChunkyButton(
          height: AppTheme.minTouchTarget,
          expand: false,
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
