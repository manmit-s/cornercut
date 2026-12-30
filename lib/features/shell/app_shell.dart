import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/widgets/cornercut_icons.dart';
import 'package:cornercut/core/widgets/cornercut_toast.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/features/bests/bests_screen.dart';
import 'package:cornercut/features/history/history_screen.dart';
import 'package:cornercut/features/home/home_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Persistent tabs hosted inside [AppShell].
enum AppTab {
  home,
  history,
  bests,
}

/// Declarative dock entry so future tabs (e.g. Learn, Friends) can be added to
/// the list without rewriting [AppNavDock].
class NavDockItem {
  final AppTab tab;
  final String label;
  final CornerCutIconType icon;

  const NavDockItem({
    required this.tab,
    required this.label,
    required this.icon,
  });
}

/// Root navigation shell with a frosted glass bottom dock (`Home | History | Bests`).
///
/// - Each tab stays mounted in an `IndexedStack` with per-tab `TickerMode` so
///   scroll position, filters, and search queries persist while hidden
///   animations pause.
/// - `History` and `Bests` omit Back buttons when embedded; `History` pushed
///   from `TimerScreen` keeps its Back button, swipe-back, and has no dock.
class AppShell extends StatefulWidget {
  /// Vertical clearance reserved for the dock above the bottom system inset.
  static const double dockToastInset = 76.0;

  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const List<NavDockItem> _dockItems = [
    NavDockItem(
      tab: AppTab.home,
      label: 'Home',
      icon: CornerCutIconType.home,
    ),
    NavDockItem(
      tab: AppTab.history,
      label: 'History',
      icon: CornerCutIconType.history,
    ),
    NavDockItem(
      tab: AppTab.bests,
      label: 'Bests',
      icon: CornerCutIconType.bests,
    ),
  ];

  final HistorySelectionController _historySelectionController =
      HistorySelectionController();

  AppTab _activeTab = AppTab.home;

  @override
  void dispose() {
    _historySelectionController.dispose();
    super.dispose();
  }

  void _selectTab(AppTab next) {
    if (_activeTab == next) {
      return;
    }
    // Never leave multi-select active in a hidden History view.
    if (_activeTab == AppTab.history) {
      _historySelectionController.exit();
    }
    setState(() => _activeTab = next);
  }

  void _handlePopInvoked(bool didPop, Object? _) {
    if (didPop) {
      return;
    }
    if (_activeTab == AppTab.history && _historySelectionController.isActive) {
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
          extendBody: true,
          body: IndexedStack(
            index: _activeTab.index,
            children: [
              TickerMode(
                enabled: _activeTab == AppTab.home,
                child: HomeScreen(isActive: _activeTab == AppTab.home),
              ),
              TickerMode(
                enabled: _activeTab == AppTab.history,
                child: HistoryScreen(
                  embedded: true,
                  selectionController: _historySelectionController,
                ),
              ),
              TickerMode(
                enabled: _activeTab == AppTab.bests,
                child: const BestsScreen(embedded: true),
              ),
            ],
          ),
          bottomNavigationBar: AppNavDock(
            items: _dockItems,
            activeTab: _activeTab,
            onTabSelected: _selectTab,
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

  const AppNavDock({
    super.key,
    required this.items,
    required this.activeTab,
    required this.onTabSelected,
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
            child: GlassPanel(
              borderRadius: 22,
              blur: true,
              mintBottomRim: true,
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.space8,
                vertical: 5,
              ),
              child: Row(
                children: [
                  for (final item in items)
                    Expanded(
                      child: _TabDockButton(
                        item: item,
                        selected: item.tab == activeTab,
                        reduceMotion: reduceMotion,
                        onTap: () => onTabSelected(item.tab),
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
              minHeight: 52,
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
