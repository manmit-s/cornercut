import 'dart:async';
import 'dart:math' as math;

import 'package:cornercut/app.dart';
import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/utils/stats_calculator.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/core/widgets/cornercut_icons.dart';
import 'package:cornercut/core/widgets/cornercut_toast.dart';
import 'package:cornercut/core/widgets/event_picker_sheet.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/data/models/solve.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/features/history/history_providers.dart';
import 'package:cornercut/features/home/widgets/self_solving_cube.dart';
import 'package:cornercut/features/profile/widgets/solve_detail_sheet.dart';
import 'package:cornercut/features/timer/timer_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Controller letting an embedding shell observe and explicitly exit
/// `HistoryScreen` multi-select mode without relying on nested `PopScope`s.
class HistorySelectionController extends ChangeNotifier {
  bool _isActive = false;
  VoidCallback? _onExit;

  bool get isActive => _isActive;

  void _attach(VoidCallback onExit) {
    _onExit = onExit;
  }

  void _detach(VoidCallback onExit) {
    if (_onExit == onExit) {
      _onExit = null;
    }
    if (_isActive) {
      _isActive = false;
    }
  }

  void _setActive(bool active) {
    if (_isActive == active) {
      return;
    }
    _isActive = active;
    notifyListeners();
  }

  /// Exits selection mode immediately if currently active.
  void exit() {
    if (!_isActive) {
      return;
    }
    _onExit?.call();
  }
}

/// Dedicated History screen inspired by compact 3-column solve grids,
/// elevated with a live trend sparkline, comment search, semantic filters,
/// day summaries, and grid/list views.
class HistoryScreen extends ConsumerStatefulWidget {
  /// When true, a right swipe on the body pops back to the underlying `TimerScreen`.
  final bool openedFromTimer;

  /// When true, hides the Back button, disables swipe-back/nested `PopScope`,
  /// and delegates Back-button exit to [selectionController].
  final bool embedded;

  /// Optional controller used by `AppShell` to observe/exit multi-select mode.
  final HistorySelectionController? selectionController;

  const HistoryScreen({
    super.key,
    this.openedFromTimer = false,
    this.embedded = false,
    this.selectionController,
  });

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _selectionMode = false;
  final Set<String> _selectedIds = {};
  Offset? _swipeBackStart;
  bool _swipeBackTriggered = false;

  void _handleSwipeBackStart(DragStartDetails details) {
    final gestureInsets = MediaQuery.systemGestureInsetsOf(context);
    final viewPadding = MediaQuery.viewPaddingOf(context);
    final leftEdge = math.max(gestureInsets.left, viewPadding.left);
    if (details.localPosition.dx < leftEdge) {
      _swipeBackStart = null;
      return;
    }
    _swipeBackStart = details.localPosition;
    _swipeBackTriggered = false;
  }

  void _handleSwipeBackUpdate(DragUpdateDetails details) {
    if (widget.embedded) {
      return;
    }
    final start = _swipeBackStart;
    if (start == null || _swipeBackTriggered) {
      return;
    }
    final dx = details.localPosition.dx - start.dx;
    final dy = details.localPosition.dy - start.dy;
    if (dx >= 72 && dx.abs() > dy.abs() * 1.5) {
      _swipeBackTriggered = true;
      _swipeBackStart = null;
      Navigator.of(context).maybePop();
    }
  }

  void _handleSwipeBackEnd(DragEndDetails details) {
    if (widget.embedded) {
      _swipeBackStart = null;
      return;
    }
    if (_swipeBackStart != null &&
        !_swipeBackTriggered &&
        (details.primaryVelocity ?? 0) >= 360) {
      _swipeBackTriggered = true;
      Navigator.of(context).maybePop();
    }
    _swipeBackStart = null;
  }

  @override
  void initState() {
    super.initState();
    widget.selectionController?._attach(_exitSelectionMode);
  }

  @override
  void didUpdateWidget(covariant HistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectionController != widget.selectionController) {
      oldWidget.selectionController?._detach(_exitSelectionMode);
      widget.selectionController?._attach(_exitSelectionMode);
      widget.selectionController?._setActive(_selectionMode);
    }
  }

  @override
  void dispose() {
    widget.selectionController?._detach(_exitSelectionMode);
    _searchController.dispose();
    super.dispose();
  }

  void _enterSelectionMode([String? initialId]) {
    setState(() {
      _selectionMode = true;
      if (initialId != null) {
        _selectedIds.add(initialId);
      }
    });
    widget.selectionController?._setActive(true);
  }

  void _exitSelectionMode() {
    if (!_selectionMode && _selectedIds.isEmpty) {
      widget.selectionController?._setActive(false);
      return;
    }
    setState(() {
      _selectionMode = false;
      _selectedIds.clear();
    });
    widget.selectionController?._setActive(false);
  }

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
        if (_selectedIds.isEmpty) {
          _selectionMode = false;
        }
      } else {
        _selectedIds.add(id);
      }
    });
    widget.selectionController?._setActive(_selectionMode);
  }

  void _toggleSelectAll(List<Solve> visibleSolves) {
    final visibleIds = visibleSolves.map((s) => s.id).toSet();
    final allSelected =
        visibleIds.isNotEmpty && visibleIds.every(_selectedIds.contains);
    setState(() {
      if (allSelected) {
        _selectedIds.removeAll(visibleIds);
      } else {
        _selectedIds.addAll(visibleIds);
      }
    });
  }

  Future<void> _deleteSelected(Set<String> visibleIds) async {
    final idsToDelete = _selectedIds.where(visibleIds.contains).toList();
    if (idsToDelete.isEmpty) {
      return;
    }
    final repo = ref.read(solveRepositoryProvider);
    _exitSelectionMode();
    await repo.softDeleteSolves(idsToDelete);
    if (!mounted) {
      return;
    }
    final count = idsToDelete.length;
    CornerCutToast.show(
      context,
      message: '$count ${count == 1 ? 'solve' : 'solves'} deleted',
      tone: CornerCutToastTone.danger,
      actionLabel: 'Undo',
      onAction: () {
        unawaited(repo.restoreSolves(idsToDelete));
      },
    );
  }

  void _clearFilters() {
    _searchController.clear();
    ref.read(historyFilterProvider.notifier).clearFilters();
  }

  Future<void> _openTimeFilterDialog(HistoryFilterState current) async {
    final result = await showDialog<_TimeFilterResult?>(
      context: context,
      barrierColor: const Color(0xB30B0C0F),
      builder: (_) => _TimeFilterDialog(
        initialOperator: current.timeOperator,
        initialThresholdMs: current.timeThresholdMs,
      ),
    );
    if (!mounted || result == null) {
      return;
    }
    final controller = ref.read(historyFilterProvider.notifier);
    if (result.cleared) {
      controller.clearTimeFilter();
    } else {
      controller.setTimeFilter(
        operator: result.operator,
        thresholdMs: result.thresholdMs,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(historyViewDataProvider);
    final filterState = data.filterState;
    final filterController = ref.read(historyFilterProvider.notifier);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final numericTrendCount = data.trendSolvesChronological
        .where((s) => effectiveCentiseconds(s.rawMs, s.penalty) != null)
        .length;

    ref.listen<HistoryViewData>(historyViewDataProvider, (_, next) {
      if (!_selectionMode) {
        return;
      }
      final nextVisible = next.filteredSolves.map((s) => s.id).toSet();
      if (_selectedIds.any((id) => !nextVisible.contains(id))) {
        setState(() => _selectedIds.retainAll(nextVisible));
      }
    });
    final activeSelectedCount = _selectionMode
        ? data.filteredSolves
            .where((s) => _selectedIds.contains(s.id))
            .length
        : 0;
    final allVisibleSelected = _selectionMode &&
        data.filteredSolves.isNotEmpty &&
        activeSelectedCount == data.filteredSolves.length;

    final content = AmbientBackdrop(
        topLeftMist: true,
        topRightMist: true,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: _selectionMode
              ? AppBar(
                  backgroundColor: Colors.transparent,
                  automaticallyImplyLeading: false,
                  leadingWidth: 58,
                  titleSpacing: 6,
                  leading: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: GlassIconButton(
                      icon: CornerCutIconType.close,
                      tooltip: 'Cancel selection',
                      visualSize: 38,
                      iconSize: 17,
                      onPressed: _exitSelectionMode,
                    ),
                  ),
                  title: Text('$activeSelectedCount selected'),
                  actions: [
                    Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: GlassIconButton(
                        icon: allVisibleSelected
                            ? CornerCutIconType.deselect
                            : CornerCutIconType.selectAll,
                        tooltip:
                            allVisibleSelected ? 'Deselect all' : 'Select all',
                        visualSize: 36,
                        iconSize: 17,
                        tone: allVisibleSelected
                            ? GlassTone.mint
                            : GlassTone.neutral,
                        color: allVisibleSelected
                            ? AppTheme.primary
                            : AppTheme.textMuted,
                        onPressed: () => _toggleSelectAll(data.filteredSolves),
                      ),
                    ),
                  ],
                )
              : AppBar(
                  backgroundColor: Colors.transparent,
                  automaticallyImplyLeading: false,
                  leadingWidth: widget.embedded ? 0 : 58,
                  titleSpacing: widget.embedded ? AppTheme.screenPadding : 6,
                  leading: widget.embedded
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
                  title: const Text('History'),
                  actions: [
                    const Center(
                      child: EventPickerPill(compact: true),
                    ),
                    const SizedBox(width: 6),
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GlassIconButton(
                        icon: CornerCutIconType.timer,
                        tooltip: 'Start timer',
                        visualSize: 36,
                        iconSize: 18,
                        tone: GlassTone.mint,
                        emphasized: true,
                        onPressed: () {
                          Navigator.of(context)
                              .push(buildAppRoute(const TimerScreen()));
                        },
                      ),
                    ),
                  ],
                ),
        bottomNavigationBar: AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 160),
          switchInCurve: AppTheme.motionEaseOut,
          switchOutCurve: AppTheme.motionRelaxed,
          transitionBuilder: (child, anim) => SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.15),
              end: Offset.zero,
            ).animate(anim),
            child: FadeTransition(opacity: anim, child: child),
          ),
          child: _selectionMode
              ? Padding(
                  key: const ValueKey('history_selection_bar'),
                  padding: EdgeInsets.fromLTRB(
                    widget.embedded ? AppTheme.screenPadding : 0.0,
                    0.0,
                    widget.embedded ? AppTheme.screenPadding : 0.0,
                    widget.embedded
                        ? MediaQuery.viewPaddingOf(context).bottom +
                            BottomDockScope.insetOf(context) +
                            AppTheme.space4
                        : 0.0,
                  ),
                  child: SafeArea(
                    top: false,
                    bottom: !widget.embedded,
                    child: GlassPanel(
                      borderRadius: widget.embedded ? 18 : 0,
                      blur: true,
                      diagonalSheen: false,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.screenPadding,
                        vertical: AppTheme.space12,
                      ),
                      child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '$activeSelectedCount ${activeSelectedCount == 1 ? 'solve' : 'solves'} selected',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.bodyStyle.copyWith(fontSize: 14),
                          ),
                        ),
                        const SizedBox(width: AppTheme.space12),
                        SizedBox(
                          width: 118,
                          child: GlassActionButton(
                            height: AppTheme.minTouchTarget,
                            tone: GlassTone.coral,
                            onPressed: activeSelectedCount == 0
                                ? null
                                : () => _deleteSelected(
                                      data.filteredSolves
                                          .map((s) => s.id)
                                          .toSet(),
                                    ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CornerCutIcon(
                                  CornerCutIconType.delete,
                                  size: 17,
                                  color: activeSelectedCount == 0
                                      ? AppTheme.textMuted
                                      : AppTheme.duel,
                                ),
                                const SizedBox(width: 6),
                                const Text('Delete'),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    ),
                  ),
                )
              : const SizedBox.shrink(
                  key: ValueKey('history_selection_bar_empty'),
                ),
        ),
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart:
              widget.openedFromTimer && !widget.embedded && !_selectionMode
                  ? _handleSwipeBackStart
                  : null,
          onHorizontalDragUpdate:
              widget.openedFromTimer && !widget.embedded && !_selectionMode
                  ? _handleSwipeBackUpdate
                  : null,
          onHorizontalDragEnd:
              widget.openedFromTimer && !widget.embedded && !_selectionMode
                  ? _handleSwipeBackEnd
                  : null,
          onHorizontalDragCancel:
              widget.openedFromTimer && !widget.embedded && !_selectionMode
                  ? () {
                      _swipeBackStart = null;
                      _swipeBackTriggered = false;
                    }
                  : null,
          child: SafeArea(
            bottom: !widget.embedded,
            child: data.totalSolves == 0
                ? Padding(
                    padding: EdgeInsets.only(
                      bottom: widget.embedded
                          ? MediaQuery.viewPaddingOf(context).bottom +
                              BottomDockScope.insetOf(context)
                          : 0.0,
                    ),
                    child: _EmptyHistoryView(
                      reduceMotion: reduceMotion,
                      onStartSolving: () {
                        Navigator.of(context)
                            .push(buildAppRoute(const TimerScreen()));
                      },
                    ),
                  )
                : CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppTheme.screenPadding,
                      AppTheme.space8,
                      AppTheme.screenPadding,
                      0,
                    ),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        // 1. Live telemetry summary strip
                        _TelemetryStrip(
                          ao5: data.filteredSummary.currentAo5.stat,
                          ao12: data.filteredSummary.currentAo12.stat,
                          best: data.filteredSummary.bestSingle,
                          mean: data.filteredSummary.mean,
                          count: data.filteredSolves.length,
                        ),
                        // 2. Live trend sparkline
                        if (numericTrendCount >= 2) ...[
                          const SizedBox(height: AppTheme.space12),
                          _TrendSparklineCard(
                            solves: data.trendSolvesChronological,
                            bestCs: data.bestSingleCs,
                          ),
                        ],
                        const SizedBox(height: AppTheme.space12),
                        // 3. Search comments / scrambles
                        TextField(
                          controller: _searchController,
                          onChanged: filterController.setQuery,
                          style: AppTheme.bodyStyle.copyWith(fontSize: 14),
                          decoration: InputDecoration(
                            hintText: 'Search comments or scrambles',
                            hintStyle: AppTheme.labelStyle.copyWith(
                              color: AppTheme.textTertiary,
                            ),
                            prefixIcon: const Center(
                              widthFactor: 1,
                              child: Padding(
                                padding: EdgeInsets.only(left: 12, right: 8),
                                child: CornerCutIcon(
                                  CornerCutIconType.search,
                                  color: AppTheme.textTertiary,
                                  size: 18,
                                ),
                              ),
                            ),
                            prefixIconConstraints: const BoxConstraints(
                              minWidth: 38,
                              minHeight: 38,
                            ),
                            suffixIcon: filterState.query.isNotEmpty
                                ? IconButton(
                                    tooltip: 'Clear search',
                                    icon: const CornerCutIcon(
                                      CornerCutIconType.close,
                                      size: 16,
                                      color: AppTheme.textMuted,
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      filterController.setQuery('');
                                    },
                                  )
                                : null,
                            filled: true,
                            fillColor: const Color(0xFF171C1F),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppTheme.space12,
                              vertical: AppTheme.space12,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: Color(0x667D8D93),
                                width: 1,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppTheme.primary,
                                width: 1.4,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppTheme.space12),
                        // 4. Semantic filter chips
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _FilterChipPill(
                                label: 'All',
                                selected:
                                    filterState.filter == HistoryFilter.all,
                                accent: AppTheme.primary,
                                wash: AppTheme.mintWash,
                                onTap: () =>
                                    filterController.setFilter(HistoryFilter.all),
                              ),
                              const SizedBox(width: AppTheme.space8),
                              _FilterChipPill(
                                label: 'PB',
                                selected:
                                    filterState.filter == HistoryFilter.pb,
                                accent: AppTheme.primary,
                                wash: AppTheme.mintWash,
                                onTap: () =>
                                    filterController.setFilter(HistoryFilter.pb),
                              ),
                              const SizedBox(width: AppTheme.space8),
                              _FilterChipPill(
                                label: '+2',
                                selected:
                                    filterState.filter == HistoryFilter.plus2,
                                accent: AppTheme.inspection,
                                wash: AppTheme.inspectWash,
                                onTap: () => filterController
                                    .setFilter(HistoryFilter.plus2),
                              ),
                              const SizedBox(width: AppTheme.space8),
                              _FilterChipPill(
                                label: 'DNF',
                                selected:
                                    filterState.filter == HistoryFilter.dnf,
                                accent: AppTheme.duel,
                                wash: AppTheme.coralWash,
                                onTap: () =>
                                    filterController.setFilter(HistoryFilter.dnf),
                              ),
                              const SizedBox(width: AppTheme.space8),
                              _FilterChipPill(
                                label: 'Notes',
                                selected: filterState.filter ==
                                    HistoryFilter.commented,
                                accent: AppTheme.streak,
                                wash: AppTheme.amberWash,
                                onTap: () => filterController
                                    .setFilter(HistoryFilter.commented),
                              ),
                              const SizedBox(width: AppTheme.space8),
                              _TimeFilterPill(
                                label: filterState.timeFilterLabel,
                                onTap: () => _openTimeFilterDialog(filterState),
                                onClear: filterState.hasTimeFilter
                                    ? filterController.clearTimeFilter
                                    : null,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppTheme.space16),
                      ]),
                    ),
                  ),

                  // 5. No search/filter matches
                  if (data.filteredSolves.isEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.all(AppTheme.screenPadding),
                      sliver: SliverToBoxAdapter(
                        child: GlassPanel(
                          borderRadius: AppTheme.cornerRadius,
                          blur: true,
                          padding: const EdgeInsets.all(AppTheme.space24),
                          child: Column(
                            children: [
                              Text(
                                'No matching solves.',
                                style: AppTheme.bodyStyle,
                              ),
                              const SizedBox(height: AppTheme.space8),
                              Text(
                                'Try a different filter or clear your search.',
                                textAlign: TextAlign.center,
                                style: AppTheme.labelStyle,
                              ),
                              const SizedBox(height: AppTheme.space16),
                              GlassActionButton(
                                tone: GlassTone.neutral,
                                height: AppTheme.minTouchTarget,
                                expand: false,
                                onPressed: _clearFilters,
                                child: const Text('Clear filters'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  // 6. Fastest-first flat view (no day sections) or
                  // 7. Newest-first grouped by local day — flattened into a
                  //    single lazy SliverList so large histories only mount
                  //    visible rows on frame 1.
                  else
                    _buildLazyHistorySliver(
                      context,
                      data: data,
                      reduceMotion: reduceMotion,
                    ),

                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: AppTheme.space24 +
                          (widget.embedded
                              ? MediaQuery.viewPaddingOf(context).bottom +
                                  BottomDockScope.insetOf(context)
                              : 0.0),
                    ),
                  ),
                ],
              ),
          ),
        ),
        ),
      );
    if (widget.embedded) {
      return content;
    }
    return PopScope(
      canPop: !_selectionMode,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selectionMode) {
          _exitSelectionMode();
        }
      },
      child: content,
    );
  }

  Widget _buildLazyHistorySliver(
    BuildContext context, {
    required HistoryViewData data,
    required bool reduceMotion,
  }) {
    final filterState = data.filterState;
    final viewMode = filterState.viewMode;
    final bestSingleCs = data.bestSingleCs;
    final items = <_HistoryListItem>[];

    void appendSolves(List<Solve> solves) {
      if (viewMode == HistoryViewMode.grid) {
        for (int i = 0; i < solves.length; i += 3) {
          items.add(
            _GridRowItem(
              solves: solves,
              startIndex: i,
              addBottomGap: i + 3 < solves.length,
            ),
          );
        }
      } else if (solves.isNotEmpty) {
        items.add(_ListSectionItem(solves));
      }
    }

    if (filterState.sort == HistorySort.fastest) {
      appendSolves(data.filteredSolves);
    } else {
      for (final section in data.daySections) {
        items.add(_DayHeaderItem(section));
        appendSolves(section.solves);
        items.add(const _SectionGapItem());
      }
    }

    final sliver = SliverList.builder(
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return switch (item) {
          _DayHeaderItem(:final section) => Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTheme.screenPadding,
                AppTheme.space8,
                AppTheme.screenPadding,
                AppTheme.space8,
              ),
              child: _DaySectionHeader(section: section),
            ),
          _SectionGapItem() => const SizedBox(height: AppTheme.space12),
          _GridRowItem(:final solves, :final startIndex, :final addBottomGap) =>
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppTheme.screenPadding,
                0,
                AppTheme.screenPadding,
                addBottomGap ? AppTheme.space8 : 0,
              ),
              child: Row(
                children: [
                  for (int col = 0; col < 3; col++) ...[
                    if (col > 0) const SizedBox(width: AppTheme.space8),
                    Expanded(
                      child: startIndex + col < solves.length
                          ? AspectRatio(
                              aspectRatio: 1.55,
                              child: _buildGridTile(
                                context,
                                solve: solves[startIndex + col],
                                bestSingleCs: bestSingleCs,
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          _ListSectionItem(:final solves) => Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.screenPadding,
              ),
              child: GlassPanel(
                borderRadius: 16,
                child: Column(
                  children: [
                    for (int i = 0; i < solves.length; i++) ...[
                      if (i > 0) Container(height: 1, color: AppTheme.border),
                      _SolveListRow(
                        solve: solves[i],
                        isPb: bestSingleCs != null &&
                            effectiveCentiseconds(
                                  solves[i].rawMs,
                                  solves[i].penalty,
                                ) ==
                                bestSingleCs,
                        selectionMode: _selectionMode,
                        isSelected: _selectedIds.contains(solves[i].id),
                        onTap: () {
                          if (_selectionMode) {
                            _toggleSelection(solves[i].id);
                          } else {
                            showSolveDetailSheet(context, solves[i].id);
                          }
                        },
                        onLongPress: () {
                          if (!_selectionMode) {
                            _enterSelectionMode(solves[i].id);
                          } else {
                            _toggleSelection(solves[i].id);
                          }
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
        };
      },
    );

    if (reduceMotion) {
      return sliver;
    }
    return TweenAnimationBuilder<double>(
      key: ValueKey('history_mode_${viewMode.name}_${filterState.sort.name}'),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 300),
      curve: AppTheme.motionEaseOut,
      builder: (context, opacity, child) {
        final clamped = opacity.clamp(0.0, 1.0);
        if (clamped >= 1.0) {
          return child!;
        }
        return SliverOpacity(opacity: clamped, sliver: child);
      },
      child: sliver,
    );
  }

  Widget _buildGridTile(
    BuildContext context, {
    required Solve solve,
    required int? bestSingleCs,
  }) {
    final isPb = bestSingleCs != null &&
        effectiveCentiseconds(solve.rawMs, solve.penalty) == bestSingleCs;
    return _SolveGridTile(
      solve: solve,
      isPb: isPb,
      selectionMode: _selectionMode,
      isSelected: _selectedIds.contains(solve.id),
      onTap: () {
        if (_selectionMode) {
          _toggleSelection(solve.id);
        } else {
          showSolveDetailSheet(context, solve.id);
        }
      },
      onLongPress: () {
        if (!_selectionMode) {
          _enterSelectionMode(solve.id);
        } else {
          _toggleSelection(solve.id);
        }
      },
    );
  }
}

sealed class _HistoryListItem {
  const _HistoryListItem();
}

class _DayHeaderItem extends _HistoryListItem {
  final HistoryDaySection section;
  const _DayHeaderItem(this.section);
}

class _GridRowItem extends _HistoryListItem {
  final List<Solve> solves;
  final int startIndex;
  final bool addBottomGap;
  const _GridRowItem({
    required this.solves,
    required this.startIndex,
    required this.addBottomGap,
  });
}

class _ListSectionItem extends _HistoryListItem {
  final List<Solve> solves;
  const _ListSectionItem(this.solves);
}

class _SectionGapItem extends _HistoryListItem {
  const _SectionGapItem();
}

class _TelemetryStrip extends StatelessWidget {
  final FormattedStat ao5;
  final FormattedStat ao12;
  final FormattedStat best;
  final FormattedStat mean;
  final int count;

  const _TelemetryStrip({
    required this.ao5,
    required this.ao12,
    required this.best,
    required this.mean,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      borderRadius: 18,
      mintBottomRim: !best.isMissing && !best.isDnf,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _StripMetric(
                  label: 'AO5',
                  value: ao5.format(),
                  isDnf: ao5.isDnf,
                ),
              ),
              Container(
                width: 1,
                height: 44,
                color: const Color(0x2E7D8D93),
              ),
              Expanded(
                child: _StripMetric(
                  label: 'AO12',
                  value: ao12.format(),
                  isDnf: ao12.isDnf,
                ),
              ),
            ],
          ),
          Container(height: 1, color: const Color(0x2E7D8D93)),
          Row(
            children: [
              Expanded(
                child: _StripMetric(
                  label: 'BEST',
                  value: best.format(),
                  isDnf: best.isDnf,
                  accent: !best.isMissing && !best.isDnf,
                ),
              ),
              Container(
                width: 1,
                height: 44,
                color: const Color(0x2E7D8D93),
              ),
              Expanded(
                child: _StripMetric(
                  label: 'MEAN',
                  value: mean.format(),
                  isDnf: mean.isDnf,
                ),
              ),
              Container(
                width: 1,
                height: 44,
                color: const Color(0x2E7D8D93),
              ),
              Expanded(
                child: _StripMetric(
                  label: 'SOLVES',
                  value: '$count',
                  isDnf: false,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StripMetric extends StatelessWidget {
  final String label;
  final String value;
  final bool isDnf;
  final bool accent;

  const _StripMetric({
    required this.label,
    required this.value,
    required this.isDnf,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: AppTheme.sectionLabelStyle.copyWith(
                fontSize: 9,
                letterSpacing: 0.7,
                color: AppTheme.textTertiary,
              ),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: AppTheme.monoBodyStyle.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: isDnf
                    ? AppTheme.duel
                    : (accent ? AppTheme.primary : AppTheme.textPrimary),
                shadows: accent
                    ? [
                        Shadow(
                          color: AppTheme.primary.withValues(alpha: 0.38),
                          blurRadius: 12,
                        ),
                      ]
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrendSparklineCard extends StatelessWidget {
  final List<Solve> solves;
  final int? bestCs;

  const _TrendSparklineCard({
    required this.solves,
    required this.bestCs,
  });

  @override
  Widget build(BuildContext context) {
    final numericCs = solves
        .map((s) => effectiveCentiseconds(s.rawMs, s.penalty))
        .whereType<int>()
        .toList();

    int? trendDelta;
    if (numericCs.length >= 4) {
      final mid = numericCs.length ~/ 2;
      final firstHalf = numericCs.sublist(0, mid);
      final secondHalf = numericCs.sublist(mid);
      final firstAvg = firstHalf.reduce((a, b) => a + b) / firstHalf.length;
      final secondAvg = secondHalf.reduce((a, b) => a + b) / secondHalf.length;
      trendDelta = (secondAvg - firstAvg).round();
    }

    return GlassPanel(
      borderRadius: 18,
      padding: const EdgeInsets.all(AppTheme.space12 + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'TREND · LAST ${solves.length}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.sectionLabelStyle.copyWith(
                    fontSize: 10,
                    color: AppTheme.textTertiary,
                  ),
                ),
              ),
              if (trendDelta != null) ...[
                const SizedBox(width: AppTheme.space8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      formatSignedCentiseconds(trendDelta),
                      style: AppTheme.monoDeltaStyle.copyWith(
                        fontSize: 12,
                        color: trendDelta < 0
                            ? AppTheme.primary
                            : (trendDelta > 0
                                ? AppTheme.duel
                                : AppTheme.textMuted),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppTheme.space8),
          SizedBox(
            height: 62,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(
                begin: MediaQuery.disableAnimationsOf(context) ? 1.0 : 0.0,
                end: 1.0,
              ),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 820),
              curve: AppTheme.motionEaseOut,
              builder: (context, reveal, _) => CustomPaint(
                painter: _SparklinePainter(
                  solves: solves,
                  bestCs: bestCs,
                  reveal: reveal,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<Solve> solves;
  final int? bestCs;
  final double reveal;

  const _SparklinePainter({
    required this.solves,
    required this.bestCs,
    this.reveal = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final values = solves
        .map((s) => effectiveCentiseconds(s.rawMs, s.penalty))
        .toList();
    final numeric = values.whereType<int>().toList();
    if (numeric.length < 2) {
      return;
    }

    canvas.save();
    if (reveal < 1.0) {
      canvas.clipRect(
        Rect.fromLTWH(0, -10, size.width * reveal.clamp(0.0, 1.0), size.height + 20),
      );
    }

    int minVal = numeric.reduce((a, b) => a < b ? a : b);
    int maxVal = numeric.reduce((a, b) => a > b ? a : b);
    if (maxVal == minVal) {
      minVal -= 50;
      maxVal += 50;
    }
    final range = (maxVal - minVal).toDouble();
    final mean = numeric.reduce((a, b) => a + b) / numeric.length;

    const double padY = 8;
    final usableHeight = size.height - padY * 2;
    final stepX =
        values.length > 1 ? size.width / (values.length - 1) : size.width;

    // Subtle dashed horizontal mean line
    final meanY = padY + (1 - (mean - minVal) / range) * usableHeight;
    final dashPaint = Paint()
      ..color = AppTheme.borderStrong
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 8) {
      canvas.drawLine(
        Offset(x, meanY),
        Offset((x + 4).clamp(0, size.width), meanY),
        dashPaint,
      );
    }

    final points = <Offset>[];
    final pbPoints = <Offset>[];
    final dnfXs = <double>[];

    for (int i = 0; i < values.length; i++) {
      final x = i * stepX;
      final v = values[i];
      if (v == null) {
        dnfXs.add(x);
        continue;
      }
      final y = padY + (1 - (v - minVal) / range) * usableHeight;
      final p = Offset(x, y);
      points.add(p);
      if (bestCs != null && v == bestCs) {
        pbPoints.add(p);
      }
    }

    if (points.length >= 2) {
      final linePath = Path()..moveTo(points.first.dx, points.first.dy);
      for (int i = 1; i < points.length; i++) {
        linePath.lineTo(points[i].dx, points[i].dy);
      }

      // Soft mint gradient fill below curve
      final fillPath = Path.from(linePath)
        ..lineTo(points.last.dx, size.height)
        ..lineTo(points.first.dx, size.height)
        ..close();

      canvas.drawPath(
        fillPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppTheme.primary.withValues(alpha: 0.28),
              AppTheme.primary.withValues(alpha: 0.02),
            ],
          ).createShader(Offset.zero & size),
      );

      // Soft ambient emerald halo behind the sparkline
      canvas.drawPath(
        linePath,
        Paint()
          ..color = AppTheme.primary.withValues(alpha: 0.30)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.0
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );

      canvas.drawPath(
        linePath,
        Paint()
          ..color = AppTheme.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
    }

    // Glowing PB markers (outer halo + mint ring + warm white pinpoint)
    for (final p in pbPoints) {
      canvas.drawCircle(
        p,
        8.5,
        Paint()
          ..color = AppTheme.primary.withValues(alpha: 0.34)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawCircle(p, 3.8, Paint()..color = AppTheme.primary);
      canvas.drawCircle(p, 1.8, Paint()..color = AppTheme.textPrimary);
    }

    // DNF ticks along the top edge
    for (final dx in dnfXs) {
      canvas.drawCircle(Offset(dx, 4), 2.5, Paint()..color = AppTheme.duel);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.solves != solves ||
        oldDelegate.bestCs != bestCs ||
        oldDelegate.reveal != reveal;
  }
}

class _TimeFilterResult {
  final bool cleared;
  final HistoryTimeOperator operator;
  final int? thresholdMs;

  const _TimeFilterResult.cleared()
      : cleared = true,
        operator = HistoryTimeOperator.lessThan,
        thresholdMs = null;

  const _TimeFilterResult.apply({
    required this.operator,
    required this.thresholdMs,
  }) : cleared = false;
}

class _TimeFilterPill extends StatelessWidget {
  final String? label;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const _TimeFilterPill({
    required this.label,
    required this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final active = label != null;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: GlassPanel(
          borderRadius: 10,
          tone: active ? GlassTone.mint : GlassTone.neutral,
          emphasized: active,
          constraints: const BoxConstraints(minHeight: 36),
          padding: EdgeInsets.only(
            left: AppTheme.space12,
            right: onClear != null ? 6 : AppTheme.space12,
            top: 6,
            bottom: 6,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CornerCutIcon(
                CornerCutIconType.timer,
                size: 15,
                color: active ? AppTheme.primary : AppTheme.textMuted,
              ),
              const SizedBox(width: 5),
              Text(
                label ?? 'Time',
                style: AppTheme.monoDeltaStyle.copyWith(
                  fontSize: 12,
                  color: active ? AppTheme.primary : AppTheme.textMuted,
                ),
              ),
              if (onClear != null) ...[
                const SizedBox(width: 4),
                Semantics(
                  button: true,
                  label: 'Clear time filter',
                  child: GestureDetector(
                    onTap: onClear,
                    child: const Padding(
                      padding: EdgeInsets.all(2),
                      child: CornerCutIcon(
                        CornerCutIconType.close,
                        size: 12,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TimeFilterDialog extends StatefulWidget {
  final HistoryTimeOperator initialOperator;
  final int? initialThresholdMs;

  const _TimeFilterDialog({
    required this.initialOperator,
    required this.initialThresholdMs,
  });

  @override
  State<_TimeFilterDialog> createState() => _TimeFilterDialogState();
}

class _TimeFilterDialogState extends State<_TimeFilterDialog> {
  late HistoryTimeOperator _operator;
  late final TextEditingController _controller;
  String? _error;

  static const List<int> _presetSeconds = [10, 12, 15, 20, 30];

  @override
  void initState() {
    super.initState();
    _operator = widget.initialOperator;
    final initial = widget.initialThresholdMs;
    _controller = TextEditingController(
      text: initial == null ? '' : formatCentiseconds(initial ~/ 10),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _apply() {
    final ms = parseTimeFilterMs(_controller.text);
    if (ms == null) {
      setState(() => _error = 'Enter a valid time (e.g. 12.5 or 1:05.50)');
      return;
    }
    Navigator.of(context).pop(
      _TimeFilterResult.apply(operator: _operator, thresholdMs: ms),
    );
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.screenPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Filter by time', style: AppTheme.titleStyle),
              const SizedBox(height: AppTheme.space4),
              Text(
                'Show solves faster or slower than a cutoff (DNFs excluded).',
                style: AppTheme.labelStyle,
              ),
              const SizedBox(height: AppTheme.space16),
              Row(
                children: [
                  Expanded(
                    child: GlassActionButton(
                      height: 44,
                      tone: _operator == HistoryTimeOperator.lessThan
                          ? GlassTone.mint
                          : GlassTone.neutral,
                      emphasized: _operator == HistoryTimeOperator.lessThan,
                      onPressed: () {
                        setState(() => _operator = HistoryTimeOperator.lessThan);
                      },
                      child: const Text('< Faster than'),
                    ),
                  ),
                  const SizedBox(width: AppTheme.space8),
                  Expanded(
                    child: GlassActionButton(
                      height: 44,
                      tone: _operator == HistoryTimeOperator.greaterThan
                          ? GlassTone.mint
                          : GlassTone.neutral,
                      emphasized: _operator == HistoryTimeOperator.greaterThan,
                      onPressed: () {
                        setState(
                          () => _operator = HistoryTimeOperator.greaterThan,
                        );
                      },
                      child: const Text('> Slower than'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.space16),
              TextField(
                controller: _controller,
                autofocus: true,
                keyboardType: TextInputType.datetime,
                style: AppTheme.monoBodyStyle.copyWith(fontSize: 18),
                onChanged: (_) {
                  if (_error != null) {
                    setState(() => _error = null);
                  }
                },
                onSubmitted: (_) => _apply(),
                decoration: glassInputDecoration(
                  hintText: '12.00 or 1:05.50',
                  hintStyle: AppTheme.monoBodyStyle.copyWith(
                    color: AppTheme.textTertiary,
                    fontSize: 16,
                  ),
                  errorText: _error,
                ),
              ),
              const SizedBox(height: AppTheme.space12),
              Wrap(
                spacing: AppTheme.space8,
                runSpacing: AppTheme.space8,
                children: [
                  for (final s in _presetSeconds)
                    Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          _controller.text = '$s';
                          setState(() => _error = null);
                        },
                        child: GlassPanel(
                          borderRadius: 10,
                          diagonalSheen: false,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTheme.space12,
                            vertical: 6,
                          ),
                          child: Text(
                            '${s}s',
                            style: AppTheme.monoDeltaStyle.copyWith(
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppTheme.space24),
              Row(
                children: [
                  if (widget.initialThresholdMs != null)
                    TextButton(
                      onPressed: () {
                        Navigator.of(context)
                            .pop(const _TimeFilterResult.cleared());
                      },
                      child: Text(
                        'Clear',
                        style: AppTheme.labelStyle.copyWith(
                          color: AppTheme.duel,
                        ),
                      ),
                    ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: AppTheme.space8),
                  SizedBox(
                    width: 96,
                    child: GlassActionButton(
                      height: AppTheme.minTouchTarget,
                      onPressed: _apply,
                      child: const Text('Apply'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final Color wash;
  final VoidCallback onTap;

  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.accent,
    required this.wash,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final GlassTone tone = !selected
        ? GlassTone.neutral
        : (accent == AppTheme.duel
            ? GlassTone.coral
            : (accent == AppTheme.inspection
                ? GlassTone.amber
                : GlassTone.mint));

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: GlassPanel(
          borderRadius: 10,
          tone: tone,
          emphasized: selected,
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.space12 + 1,
            vertical: 6,
          ),
          child: Center(
            child: Text(
              label,
              style: AppTheme.monoDeltaStyle.copyWith(
                fontSize: 12,
                color: selected ? accent : AppTheme.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DaySectionHeader extends StatelessWidget {
  final HistoryDaySection section;

  const _DaySectionHeader({required this.section});

  @override
  Widget build(BuildContext context) {
    final count = section.solves.length;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            section.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.sectionLabelStyle.copyWith(
              fontSize: 11,
              color: AppTheme.textMuted,
            ),
          ),
        ),
        const SizedBox(width: AppTheme.space8),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              '$count ${count == 1 ? 'solve' : 'solves'} · mean ${section.mean.format()}',
              style: AppTheme.monoDeltaStyle.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppTheme.textTertiary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Compact Twisty-inspired 3-column solve tile elevated with PB/penalty/note cues.
class _SolveGridTile extends StatelessWidget {
  final Solve solve;
  final bool isPb;
  final bool selectionMode;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _SolveGridTile({
    required this.solve,
    required this.isPb,
    required this.selectionMode,
    required this.isSelected,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final formatted = formatSingle(solve.rawMs, solve.penalty);
    final dateLabel = DateFormat('MM/dd').format(solve.createdAt.toLocal());
    final isPlus2 = solve.penalty == SolvePenalty.plus2;
    final isDnf = solve.penalty == SolvePenalty.dnf;
    final hasComment =
        solve.comment != null && solve.comment!.trim().isNotEmpty;

    final GlassTone tileTone;
    bool emphasized = false;
    if (isSelected) {
      tileTone = GlassTone.coral;
      emphasized = true;
    } else if (isDnf) {
      tileTone = GlassTone.coral;
    } else if (isPb) {
      tileTone = GlassTone.mint;
      emphasized = true;
    } else if (isPlus2) {
      tileTone = GlassTone.amber;
    } else {
      tileTone = GlassTone.neutral;
    }

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(14),
        child: GlassPanel(
          borderRadius: 14,
          tone: tileTone,
          emphasized: emphasized,
          padding: const EdgeInsets.fromLTRB(9, 7, 9, 7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        dateLabel,
                        style: AppTheme.monoDeltaStyle.copyWith(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textTertiary,
                        ),
                      ),
                    ),
                  ),
                  if (selectionMode)
                    _SelectionDot(isSelected: isSelected)
                  else if (isPb)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'PB',
                        style: AppTheme.monoDeltaStyle.copyWith(
                          fontSize: 8.5,
                          color: AppTheme.primary,
                        ),
                      ),
                    )
                  else if (hasComment)
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppTheme.streak,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: isPlus2 && formatted.endsWith('+')
                        ? Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: formatted.substring(
                                    0,
                                    formatted.length - 1,
                                  ),
                                  style: AppTheme.monoBodyStyle.copyWith(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                TextSpan(
                                  text: '+',
                                  style: AppTheme.monoBodyStyle.copyWith(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.inspection,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Text(
                            formatted,
                            style: AppTheme.monoBodyStyle.copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: isDnf
                                  ? AppTheme.duel
                                  : (isPb
                                      ? AppTheme.primary
                                      : AppTheme.textPrimary),
                            ),
                          ),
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

class _SelectionDot extends StatelessWidget {
  final bool isSelected;

  const _SelectionDot({required this.isSelected});

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
    return AnimatedContainer(
      duration: duration,
      curve: AppTheme.motionEaseOut,
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: isSelected ? AppTheme.duel : Colors.transparent,
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected ? AppTheme.duel : AppTheme.borderStrong,
          width: 1.5,
        ),
      ),
      child: AnimatedScale(
        scale: isSelected ? 1.0 : 0.0,
        duration: duration,
        curve: Curves.easeOutBack,
        child: const Center(
          child: CornerCutIcon(
            CornerCutIconType.check,
            size: 11,
            color: AppTheme.onSemantic,
          ),
        ),
      ),
    );
  }
}

class _SolveListRow extends StatelessWidget {
  final Solve solve;
  final bool isPb;
  final bool selectionMode;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _SolveListRow({
    required this.solve,
    required this.isPb,
    required this.selectionMode,
    required this.isSelected,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final formatted = formatSingle(solve.rawMs, solve.penalty);
    final clockTime = DateFormat('HH:mm').format(solve.createdAt.toLocal());
    final isPlus2 = solve.penalty == SolvePenalty.plus2;
    final isDnf = solve.penalty == SolvePenalty.dnf;
    final hasComment =
        solve.comment != null && solve.comment!.trim().isNotEmpty;

    return Material(
      color: isSelected ? AppTheme.coralWash : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.space16,
            vertical: AppTheme.space12,
          ),
          child: Row(
            children: [
              if (selectionMode) ...[
                _SelectionDot(isSelected: isSelected),
                const SizedBox(width: AppTheme.space12),
              ],
              if (isPlus2 && formatted.endsWith('+'))
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: formatted.substring(0, formatted.length - 1),
                        style: AppTheme.monoBodyStyle,
                      ),
                      TextSpan(
                        text: '+',
                        style: AppTheme.monoBodyStyle.copyWith(
                          color: AppTheme.inspection,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Text(
                  formatted,
                  style: AppTheme.monoBodyStyle.copyWith(
                    color: isDnf
                        ? AppTheme.duel
                        : (isPb ? AppTheme.primary : AppTheme.textPrimary),
                  ),
                ),
              if (isPb) ...[
                const SizedBox(width: AppTheme.space8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.mintWash,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: AppTheme.primary.withValues(alpha: 0.4),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    'PB',
                    style: AppTheme.monoDeltaStyle.copyWith(
                      fontSize: 10,
                      color: AppTheme.primary,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: AppTheme.space8),
              if (hasComment)
                Expanded(
                  child: Text(
                    solve.comment!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.labelStyle.copyWith(
                      fontSize: 12,
                      color: AppTheme.textTertiary,
                    ),
                  ),
                )
              else
                const Spacer(),
              const SizedBox(width: AppTheme.space8),
              Text(
                clockTime,
                style: AppTheme.monoDeltaStyle.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyHistoryView extends StatelessWidget {
  final bool reduceMotion;
  final VoidCallback onStartSolving;

  const _EmptyHistoryView({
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
              Text('No solves yet', style: AppTheme.titleStyle),
              const SizedBox(height: AppTheme.space8),
              Text(
                'Complete a solve and your times, trend line, and notes will appear here.',
                textAlign: TextAlign.center,
                style: AppTheme.labelStyle,
              ),
              const SizedBox(height: AppTheme.space24),
              GlassActionButton(
                onPressed: onStartSolving,
                child: const Text('Start solving'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
