import 'package:cornercut/app.dart';
import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/widgets/cornercut_icons.dart';
import 'package:cornercut/core/widgets/cornercut_toast.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/features/history/history_screen.dart';
import 'package:cornercut/features/home/home_screen.dart';
import 'package:cornercut/features/shell/stats_screen.dart';
import 'package:cornercut/features/timer/timer_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Persistent tabs hosted inside [AppShell].
enum AppTab {
  home,
  stats,
}

/// Declarative dock entry so future tabs (e.g. Learn, Friends) can be added to
/// the list without rewriting [AppNavDock].
class NavDockItem {
  final String id;
  final String label;
  final CornerCutIconType icon;
  final AppTab? tab;
  final bool isCenterAction;

  const NavDockItem.tab({
    required AppTab this.tab,
    required this.label,
    required this.icon,
  })  : id = label,
        isCenterAction = false;

  const NavDockItem.action({
    required this.id,
    required this.label,
    required this.icon,
    this.isCenterAction = false,
  }) : tab = null;
}

/// Root navigation shell with a frosted glass bottom dock (`Home | Solve | Stats`).
///
/// - `Home` and `Stats` stay mounted in an `IndexedStack` with per-tab
///   `TickerMode` so state persists while hidden animations pause.
/// - `Solve` is a raised centre action that pushes full-screen [TimerScreen]
///   above the shell (dock hidden).
class AppShell extends StatefulWidget {
  /// Vertical clearance reserved for the dock above the bottom system inset.
  static const double dockToastInset = 86.0;

  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const List<NavDockItem> _dockItems = [
    NavDockItem.tab(
      tab: AppTab.home,
      label: 'Home',
      icon: CornerCutIconType.home,
    ),
    NavDockItem.action(
      id: 'solve',
      label: 'Solve',
      icon: CornerCutIconType.timer,
      isCenterAction: true,
    ),
    NavDockItem.tab(
      tab: AppTab.stats,
      label: 'Stats',
      icon: CornerCutIconType.stats,
    ),
  ];

  final HistorySelectionController _historySelectionController =
      HistorySelectionController();

  AppTab _activeTab = AppTab.home;
  StatsSegment _statsSegment = StatsSegment.history;

  @override
  void dispose() {
    _historySelectionController.dispose();
    super.dispose();
  }

  void _selectTab(AppTab next) {
    if (_activeTab == next) {
      return;
    }
    _historySelectionController.exit();
    setState(() => _activeTab = next);
  }

  void _openTimer() {
    _historySelectionController.exit();
    Navigator.of(context).push(buildAppRoute(const TimerScreen()));
  }

  void _handlePopInvoked(bool didPop, Object? _) {
    if (didPop) {
      return;
    }
    if (_activeTab == AppTab.stats &&
        _statsSegment == StatsSegment.history &&
        _historySelectionController.isActive) {
      _historySelectionController.exit();
      return;
    }
    if (_activeTab != AppTab.home) {
      _historySelectionController.exit();
      setState(() => _activeTab = AppTab.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      key: const ValueKey('app_shell_pop_scope'),
      canPop: _activeTab == AppTab.home,
      onPopInvokedWithResult: _handlePopInvoked,
      child: BottomDockScope(
        bottomInset: AppShell.dockToastInset,
        child: Scaffold(
          backgroundColor: AppTheme.bg,
          body: IndexedStack(
            index: _activeTab.index,
            children: [
              TickerMode(
                enabled: _activeTab == AppTab.home,
                child: HomeScreen(isActive: _activeTab == AppTab.home),
              ),
              TickerMode(
                enabled: _activeTab == AppTab.stats,
                child: StatsScreen(
                  isActive: _activeTab == AppTab.stats,
                  selectionController: _historySelectionController,
                  onSegmentChanged: (segment) {
                    _statsSegment = segment;
                  },
                ),
              ),
            ],
          ),
          bottomNavigationBar: AppNavDock(
            items: _dockItems,
            activeTab: _activeTab,
            onTabSelected: _selectTab,
            onActionTap: (id) {
              if (id == 'solve') {
                _openTimer();
              }
            },
          ),
        ),
      ),
    );
  }
}

/// Frosted glass bottom navigation dock driven declaratively by [items].
class AppNavDock extends StatelessWidget {
  final List<NavDockItem> items;
  final AppTab activeTab;
  final ValueChanged<AppTab> onTabSelected;
  final ValueChanged<String> onActionTap;

  const AppNavDock({
    super.key,
    required this.items,
    required this.activeTab,
    required this.onTabSelected,
    required this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.screenPadding,
          AppTheme.space4,
          AppTheme.screenPadding,
          AppTheme.space8,
        ),
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                GlassPanel(
                  borderRadius: 22,
                  blur: true,
                  mintBottomRim: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.space8,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      for (final item in items)
                        Expanded(
                          child: item.isCenterAction
                              ? _CenterActionDockButton(
                                  item: item,
                                  reduceMotion: reduceMotion,
                                  onTap: () => onActionTap(item.id),
                                )
                              : _TabDockButton(
                                  item: item,
                                  selected: item.tab == activeTab,
                                  reduceMotion: reduceMotion,
                                  onTap: () {
                                    final tab = item.tab;
                                    if (tab != null) {
                                      onTabSelected(tab);
                                    } else {
                                      onActionTap(item.id);
                                    }
                                  },
                                ),
                        ),
                    ],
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

class _TabDockButton extends StatelessWidget {
  final NavDockItem item;
  final bool selected;
  final bool reduceMotion;
  final VoidCallback onTap;

  const _TabDockButton({
    required this.item,
    required this.selected,
    required this.reduceMotion,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppTheme.primary : AppTheme.textMuted;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: AnimatedContainer(
            duration: reduceMotion ? Duration.zero : AppTheme.routeFadeDuration,
            curve: AppTheme.motionEaseOut,
            constraints: const BoxConstraints(
              minWidth: AppTheme.minTouchTarget,
              minHeight: 54,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            decoration: selected
                ? BoxDecoration(
                    color: AppTheme.mintWash.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppTheme.primary.withValues(alpha: 0.34),
                      width: 1,
                    ),
                  )
                : BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.transparent, width: 1),
                  ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CornerCutIcon(item.icon, size: 20, color: color),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.label,
                    maxLines: 1,
                    style: AppTheme.labelStyle.copyWith(
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: color,
                      height: 1.0,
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

class _CenterActionDockButton extends StatefulWidget {
  final NavDockItem item;
  final bool reduceMotion;
  final VoidCallback onTap;

  const _CenterActionDockButton({
    required this.item,
    required this.reduceMotion,
    required this.onTap,
  });

  @override
  State<_CenterActionDockButton> createState() =>
      _CenterActionDockButtonState();
}

class _CenterActionDockButtonState extends State<_CenterActionDockButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: widget.item.label,
      excludeSemantics: true,
      child: Transform.translate(
        offset: const Offset(0, -10),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          child: AnimatedScale(
            scale: widget.reduceMotion ? 1.0 : (_pressed ? 0.94 : 1.0),
            duration: Duration(milliseconds: _pressed ? 65 : 130),
            curve: AppTheme.motionSnap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: AppTheme.minTouchTarget,
                minHeight: 54,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GlassPanel(
                    borderRadius: 18,
                    tone: GlassTone.mint,
                    emphasized: true,
                    topBottomGlow: true,
                    blur: true,
                    width: 48,
                    height: 44,
                    child: Center(
                      child: CornerCutIcon(
                        widget.item.icon,
                        size: 22,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      widget.item.label,
                      maxLines: 1,
                      style: AppTheme.labelStyle.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primary,
                        height: 1.0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
