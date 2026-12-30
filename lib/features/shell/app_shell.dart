import 'dart:ui';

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

/// Root navigation shell with a floating frosted glass dock (`Home | History | Bests`).
///
/// - Tabs live in a swipeable [PageView] backed by keep-alive wrappers and
///   per-tab [TickerMode] so scroll position, filters, and search queries
///   persist while hidden animations pause.
/// - Content flows underneath the dock behind a feathered progressive blur
///   mask; `ProfileScreen` and `TimerScreen` are pushed above the shell with
///   no dock and no blur mask.
class AppShell extends StatefulWidget {
  /// Vertical clearance reserved for the floating dock above the bottom system inset.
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
  late final PageController _pageController;

  AppTab _activeTab = AppTab.home;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _activeTab.index);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _historySelectionController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    final next = AppTab.values[index];
    if (_activeTab == next) {
      return;
    }
    // Never leave multi-select active in a hidden History view.
    if (_activeTab == AppTab.history) {
      _historySelectionController.exit();
    }
    setState(() => _activeTab = next);
  }

  void _selectTab(AppTab next) {
    if (_activeTab == next) {
      return;
    }
    if (_activeTab == AppTab.history) {
      _historySelectionController.exit();
    }
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    setState(() => _activeTab = next);
    if (reduceMotion) {
      _pageController.jumpToPage(next.index);
    } else {
      _pageController.animateToPage(
        next.index,
        duration: const Duration(milliseconds: 240),
        curve: AppTheme.motionEaseOut,
      );
    }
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
      _selectTab(AppTab.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomViewPadding = MediaQuery.viewPaddingOf(context).bottom;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return PopScope<Object?>(
      key: const ValueKey('app_shell_pop_scope'),
      canPop: _activeTab == AppTab.home,
      onPopInvokedWithResult: _handlePopInvoked,
      child: BottomDockScope(
        bottomInset: AppShell.dockToastInset,
        child: Scaffold(
          backgroundColor: AppTheme.bg,
          body: Stack(
            fit: StackFit.expand,
            children: [
              ListenableBuilder(
                listenable: _historySelectionController,
                builder: (context, _) {
                  final blockSwipe = _activeTab == AppTab.history &&
                      _historySelectionController.isActive;
                  return PageView(
                    key: const ValueKey('app_shell_page_view'),
                    controller: _pageController,
                    allowImplicitScrolling: true,
                    onPageChanged: _onPageChanged,
                    physics: blockSwipe
                        ? const NeverScrollableScrollPhysics()
                        : const PageScrollPhysics(),
                    children: [
                      _KeepAliveTab(
                        child: TickerMode(
                          enabled: _activeTab == AppTab.home,
                          child: HomeScreen(
                            isActive: _activeTab == AppTab.home,
                            embedded: true,
                          ),
                        ),
                      ),
                      _KeepAliveTab(
                        child: TickerMode(
                          enabled: _activeTab == AppTab.history,
                          child: HistoryScreen(
                            embedded: true,
                            selectionController: _historySelectionController,
                          ),
                        ),
                      ),
                      _KeepAliveTab(
                        child: TickerMode(
                          enabled: _activeTab == AppTab.bests,
                          child: const BestsScreen(embedded: true),
                        ),
                      ),
                    ],
                  );
                },
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _FeatheredDockBackdrop(
                  bottomInset: bottomViewPadding,
                  reduceMotion: reduceMotion,
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: AppNavDock(
                  items: _dockItems,
                  activeTab: _activeTab,
                  onTabSelected: _selectTab,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KeepAliveTab extends StatefulWidget {
  final Widget child;

  const _KeepAliveTab({required this.child});

  @override
  State<_KeepAliveTab> createState() => _KeepAliveTabState();
}

class _KeepAliveTabState extends State<_KeepAliveTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

/// Progressive feathered backdrop blur + dark fade mask underneath the
/// floating dock so scrolling content diffuses smoothly behind it.
class _FeatheredDockBackdrop extends StatelessWidget {
  final double bottomInset;
  final bool reduceMotion;

  const _FeatheredDockBackdrop({
    required this.bottomInset,
    required this.reduceMotion,
  });

  Widget _blurBand({
    required double height,
    required double sigma,
  }) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: height,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: const ColoredBox(color: Colors.transparent),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalHeight = bottomInset + 118.0;
    return IgnorePointer(
      child: SizedBox(
        key: const ValueKey('dock_feathered_backdrop'),
        height: totalHeight,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (!reduceMotion) ...[
              _blurBand(height: bottomInset + 102.0, sigma: 2.5),
              _blurBand(height: bottomInset + 82.0, sigma: 6.5),
              _blurBand(height: bottomInset + 60.0, sigma: 12.0),
            ],
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.34, 0.68, 1.0],
                  colors: [
                    AppTheme.bg.withValues(alpha: 0.0),
                    AppTheme.bg.withValues(alpha: 0.22),
                    AppTheme.bg.withValues(alpha: 0.56),
                    AppTheme.bg.withValues(alpha: 0.80),
                  ],
                ),
              ),
            ),
          ],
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
