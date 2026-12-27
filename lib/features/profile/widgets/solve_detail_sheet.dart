import 'dart:async';

import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/core/utils/time_formatter.dart';
import 'package:chronospin/core/widgets/chunky_button.dart';
import 'package:chronospin/data/models/solve.dart';
import 'package:chronospin/data/repositories/database_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the [SolveDetailSheet] modal bottom sheet for the given [solveId].
Future<void> showSolveDetailSheet(BuildContext context, String solveId) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppTheme.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppTheme.cornerRadius),
      ),
    ),
    builder: (_) => SolveDetailSheet(solveId: solveId),
  );
}

/// Bottom sheet displaying a solve's time, date, scramble, penalty selector, and delete (`UI-FLOW.md` §4).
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

  Future<void> _deleteSolve(Solve solve) async {
    if (_isBusy) {
      return;
    }
    setState(() => _isBusy = true);
    final repo = ref.read(solveRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await repo.softDeleteSolve(solve.id);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop();
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 5),
          content: const Text('Solve deleted'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              unawaited(repo.restoreSolve(solve.id));
            },
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final solves = ref.watch(activeSolvesStreamProvider).value ?? const <Solve>[];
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

    final formattedTime = formatSingle(solve.rawMs, solve.penalty);
    final formattedDate =
        DateFormat('d MMM yyyy · HH:mm').format(solve.createdAt.toLocal());

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: AppTheme.space32,
                height: AppTheme.buttonLedge,
                decoration: BoxDecoration(
                  color: AppTheme.surfaceRaised,
                  borderRadius: BorderRadius.circular(AppTheme.buttonLedge),
                ),
              ),
            ),
            const SizedBox(height: AppTheme.space24),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formattedTime,
                textAlign: TextAlign.center,
                style: AppTheme.resultStyle.copyWith(
                  color: solve.penalty == SolvePenalty.dnf
                      ? AppTheme.holding
                      : AppTheme.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: AppTheme.space8),
            Text(
              formattedDate,
              textAlign: TextAlign.center,
              style: AppTheme.labelStyle,
            ),
            const SizedBox(height: AppTheme.space16),
            Container(
              padding: const EdgeInsets.all(AppTheme.space16),
              decoration: BoxDecoration(
                color: AppTheme.bg,
                borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
              ),
              child: Text(
                solve.scramble,
                textAlign: TextAlign.center,
                style: AppTheme.monoBodyStyle,
              ),
            ),
            const SizedBox(height: AppTheme.space24),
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
                        ? ChunkyButtonVariant.selected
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
                        ? ChunkyButtonVariant.selected
                        : ChunkyButtonVariant.secondary,
                    semanticsLabel: 'Penalty DNF',
                    onPressed: () => _updatePenalty(solve, SolvePenalty.dnf),
                    child: const Text('DNF'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space16),
            TextButton(
              onPressed: _isBusy ? null : () => _deleteSolve(solve),
              child: Text(
                'Delete solve',
                style: AppTheme.bodyStyle.copyWith(color: AppTheme.holding),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
