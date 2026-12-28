import 'dart:async';

import 'package:chronospin/app.dart';
import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/core/utils/stats_calculator.dart';
import 'package:chronospin/core/utils/time_formatter.dart';
import 'package:chronospin/core/widgets/chunky_button.dart';
import 'package:chronospin/core/widgets/cornercut_toast.dart';
import 'package:chronospin/data/models/solve.dart';
import 'package:chronospin/data/repositories/database_providers.dart';
import 'package:chronospin/features/timer/timer_providers.dart';
import 'package:chronospin/features/timer/timer_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

/// Post-solve Result screen leading with emotional payoff before actions.
class ResultScreen extends ConsumerStatefulWidget {
  final StoppedSolvePayload solvePayload;

  const ResultScreen({
    super.key,
    required this.solvePayload,
  });

  @override
  ConsumerState<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends ConsumerState<ResultScreen> {
  Solve? _savedSolve;
  late SolvePenalty _selectedPenalty;
  bool _saveFailed = false;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _savedSolve = widget.solvePayload.savedSolve;
    _selectedPenalty = _savedSolve?.penalty ?? widget.solvePayload.penalty;
    _saveFailed =
        widget.solvePayload.saveError != null || _savedSolve == null;
  }

  Future<void> _selectPenalty(SolvePenalty penalty) async {
    if (_isBusy || _selectedPenalty == penalty) {
      return;
    }
    setState(() {
      _selectedPenalty = penalty;
    });

    final solve = _savedSolve;
    if (solve == null) {
      await _retrySave();
      return;
    }

    setState(() => _isBusy = true);
    try {
      final updated = await ref
          .read(solveRepositoryProvider)
          .updatePenalty(solve.id, penalty);
      if (mounted && updated != null) {
        setState(() {
          _savedSolve = updated;
          _saveFailed = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _saveFailed = true);
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _retrySave() async {
    if (_isBusy) {
      return;
    }
    setState(() => _isBusy = true);
    try {
      final saved = await ref.read(solveRepositoryProvider).saveSolve(
            rawMs: widget.solvePayload.rawMs,
            penalty: _selectedPenalty,
            scramble: widget.solvePayload.scramble,
          );
      if (mounted) {
        setState(() {
          _savedSolve = saved;
          _saveFailed = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _saveFailed = true);
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _deleteSolve() async {
    if (_isBusy) {
      return;
    }
    final solve = _savedSolve;
    if (solve == null) {
      if (mounted) {
        Navigator.of(context).pop();
      }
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
    final activeSolvesAsync = ref.watch(activeSolvesStreamProvider);
    final activeNewestFirst = activeSolvesAsync.value ?? const <Solve>[];
    final chronological = activeNewestFirst.reversed.toList();

    final currentId = _savedSolve?.id;
    final currentIndex = currentId == null
        ? -1
        : chronological.indexWhere((s) => s.id == currentId);

    late final List<Solve> beforeCurrent;
    late final List<Solve> upToCurrent;

    if (currentIndex >= 0) {
      beforeCurrent = chronological.sublist(0, currentIndex);
      upToCurrent = chronological.sublist(0, currentIndex + 1);
    } else {
      beforeCurrent = chronological;
      final now = DateTime.now().toUtc();
      upToCurrent = [
        ...chronological,
        Solve(
          id: currentId ?? 'pending',
          rawMs: widget.solvePayload.rawMs,
          penalty: _selectedPenalty,
          scramble: widget.solvePayload.scramble,
          createdAt: now,
          updatedAt: now,
        ),
      ];
    }

    final upToStatSolves = upToCurrent.map((s) => s.toStatSolve()).toList();
    final summary = StatsCalculator.computeSummary(upToStatSolves);
    final ao5Delta = StatsCalculator.computeAo5Delta(upToStatSolves);

    final beforeSummary = StatsCalculator.computeSummary(
      beforeCurrent.map((s) => s.toStatSolve()).toList(),
    );
    final currentCs = effectiveCentiseconds(
      widget.solvePayload.rawMs,
      _selectedPenalty,
    );
    final isNewBest = currentCs != null &&
        (beforeSummary.bestSingle.centiseconds == null ||
            currentCs < beforeSummary.bestSingle.centiseconds!);

    final formattedTime = formatSingle(
      widget.solvePayload.rawMs,
      _selectedPenalty,
    );
    final isPlus2 = _selectedPenalty == SolvePenalty.plus2;
    final isDnf = _selectedPenalty == SolvePenalty.dnf;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppTheme.screenPadding),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - AppTheme.screenPadding * 2,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Spacer(),
                      if (isNewBest) ...[
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppTheme.space12,
                              vertical: AppTheme.space4 + 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.mintWash,
                              borderRadius:
                                  BorderRadius.circular(AppTheme.chipRadius),
                              border: Border.all(
                                color: AppTheme.primary.withValues(alpha: 0.45),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Lottie.asset(
                                  AppTheme.newBestLottie,
                                  width: 20,
                                  height: 20,
                                  repeat: false,
                                  animate: !reduceMotion,
                                ),
                                const SizedBox(width: AppTheme.space8),
                                Text(
                                  'New best',
                                  style: AppTheme.labelStyle.copyWith(
                                    color: AppTheme.primary,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppTheme.space16),
                      ],
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: isPlus2 && formattedTime.endsWith('+')
                            ? Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: formattedTime.substring(
                                        0,
                                        formattedTime.length - 1,
                                      ),
                                      style: AppTheme.resultStyle,
                                    ),
                                    TextSpan(
                                      text: '+',
                                      style: AppTheme.resultStyle.copyWith(
                                        color: AppTheme.inspection,
                                      ),
                                    ),
                                  ],
                                ),
                                textAlign: TextAlign.center,
                              )
                            : Text(
                                formattedTime,
                                textAlign: TextAlign.center,
                                style: AppTheme.resultStyle.copyWith(
                                  color: isDnf
                                      ? AppTheme.duel
                                      : AppTheme.textPrimary,
                                ),
                              ),
                      ),
                      if (ao5Delta != null) ...[
                        const SizedBox(height: AppTheme.space12),
                        Text(
                          '${formatSignedCentiseconds(ao5Delta)} vs prev Ao5',
                          textAlign: TextAlign.center,
                          style: AppTheme.monoDeltaStyle.copyWith(
                            fontSize: 14,
                            color: ao5Delta < 0
                                ? AppTheme.primary
                                : (ao5Delta > 0
                                    ? AppTheme.duel
                                    : AppTheme.textMuted),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppTheme.space16),
                      Text(
                        widget.solvePayload.scramble,
                        textAlign: TextAlign.center,
                        style: AppTheme.monoDeltaStyle.copyWith(
                          color: AppTheme.textTertiary,
                          fontWeight: FontWeight.w500,
                          height: 1.45,
                        ),
                      ),
                      if (_saveFailed) ...[
                        const SizedBox(height: AppTheme.space16),
                        Container(
                          padding: const EdgeInsets.all(AppTheme.space16),
                          decoration: BoxDecoration(
                            color: AppTheme.coralWash,
                            borderRadius:
                                BorderRadius.circular(AppTheme.cornerRadius),
                            border: Border.all(
                              color: AppTheme.duel.withValues(alpha: 0.55),
                              width: 1,
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                "Couldn't save this solve. Try again.",
                                textAlign: TextAlign.center,
                                style: AppTheme.bodyStyle.copyWith(
                                  color: AppTheme.duel,
                                ),
                              ),
                              const SizedBox(height: AppTheme.space12),
                              ChunkyButton(
                                variant: ChunkyButtonVariant.secondary,
                                height: AppTheme.minTouchTarget,
                                expand: false,
                                onPressed: _isBusy ? null : _retrySave,
                                child: const Text('Try again'),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: AppTheme.space24),
                      Row(
                        children: [
                          Expanded(
                            child: ChunkyButton(
                              height: AppTheme.minTouchTarget,
                              variant: _selectedPenalty == SolvePenalty.none
                                  ? ChunkyButtonVariant.selected
                                  : ChunkyButtonVariant.secondary,
                              semanticsLabel: 'Penalty OK',
                              onPressed: () => _selectPenalty(SolvePenalty.none),
                              child: const Text('OK'),
                            ),
                          ),
                          const SizedBox(width: AppTheme.space8),
                          Expanded(
                            child: ChunkyButton(
                              height: AppTheme.minTouchTarget,
                              variant: _selectedPenalty == SolvePenalty.plus2
                                  ? ChunkyButtonVariant.warning
                                  : ChunkyButtonVariant.secondary,
                              semanticsLabel: 'Penalty plus 2 seconds',
                              onPressed: () =>
                                  _selectPenalty(SolvePenalty.plus2),
                              child: const Text('+2'),
                            ),
                          ),
                          const SizedBox(width: AppTheme.space8),
                          Expanded(
                            child: ChunkyButton(
                              height: AppTheme.minTouchTarget,
                              variant: _selectedPenalty == SolvePenalty.dnf
                                  ? ChunkyButtonVariant.danger
                                  : ChunkyButtonVariant.secondary,
                              semanticsLabel: 'Penalty DNF',
                              onPressed: () => _selectPenalty(SolvePenalty.dnf),
                              child: const Text('DNF'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.space16),
                      Container(
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius:
                              BorderRadius.circular(AppTheme.cornerRadius),
                          border: Border.all(color: AppTheme.border, width: 1),
                        ),
                        child: IntrinsicHeight(
                          child: Row(
                            children: [
                              Expanded(
                                child: _StatCell(
                                  label: 'AO5',
                                  value: summary.currentAo5.stat.format(),
                                  isDnf: summary.currentAo5.stat.isDnf,
                                ),
                              ),
                              Container(width: 1, color: AppTheme.border),
                              Expanded(
                                child: _StatCell(
                                  label: 'AO12',
                                  value: summary.currentAo12.stat.format(),
                                  isDnf: summary.currentAo12.stat.isDnf,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(height: AppTheme.space24),
                      ChunkyButton(
                        onPressed: () {
                          Navigator.of(context).pushReplacement(
                            buildAppRoute(const TimerScreen()),
                          );
                        },
                        child: const Text('Next solve'),
                      ),
                      const SizedBox(height: AppTheme.space8),
                      Wrap(
                        alignment: WrapAlignment.spaceEvenly,
                        spacing: AppTheme.space16,
                        children: [
                          TextButton(
                            onPressed: _isBusy ? null : _deleteSolve,
                            child: Text(
                              'Delete solve',
                              style: AppTheme.labelStyle.copyWith(
                                color: AppTheme.duel,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: Text(
                              'Done',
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
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final String label;
  final String value;
  final bool isDnf;

  const _StatCell({
    required this.label,
    required this.value,
    required this.isDnf,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.space16,
        vertical: AppTheme.space12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTheme.sectionLabelStyle),
          const SizedBox(height: AppTheme.space4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTheme.statValueStyle.copyWith(
                color: isDnf ? AppTheme.duel : AppTheme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
