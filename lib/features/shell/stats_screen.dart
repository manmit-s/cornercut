import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/features/bests/bests_screen.dart';
import 'package:cornercut/features/history/history_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Segments inside the unified Stats tab.
enum StatsSegment {
  history,
  bests,
}

/// Unified Stats tab hosting embedded [HistoryScreen] and [BestsScreen]
/// inside an `IndexedStack` with per-segment `TickerMode` so scroll position,
/// filters, and search state stay alive while hidden animations pause.
class StatsScreen extends StatefulWidget {
  final bool isActive;
  final HistorySelectionController selectionController;
  final ValueChanged<StatsSegment>? onSegmentChanged;

  const StatsScreen({
    super.key,
    required this.isActive,
    required this.selectionController,
    this.onSegmentChanged,
  });

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  StatsSegment _segment = StatsSegment.history;

  void _selectSegment(StatsSegment next) {
    if (_segment == next) {
      return;
    }
    // Never leave selection active in a hidden History view.
    if (_segment == StatsSegment.history) {
      widget.selectionController.exit();
    }
    setState(() => _segment = next);
    widget.onSegmentChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AmbientBackdrop(
      topLeftMist: true,
      topRightMist: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTheme.screenPadding,
                AppTheme.space12,
                AppTheme.screenPadding,
                AppTheme.space4,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: GlassPanel(
                    borderRadius: 16,
                    diagonalSheen: false,
                    blur: true,
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      children: [
                        Expanded(
                          child: _SegmentButton(
                            label: 'History',
                            selected: _segment == StatsSegment.history,
                            reduceMotion: reduceMotion,
                            onTap: () => _selectSegment(StatsSegment.history),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: _SegmentButton(
                            label: 'Bests',
                            selected: _segment == StatsSegment.bests,
                            reduceMotion: reduceMotion,
                            onTap: () => _selectSegment(StatsSegment.bests),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _segment.index,
              children: [
                TickerMode(
                  enabled: widget.isActive && _segment == StatsSegment.history,
                  child: HistoryScreen(
                    embedded: true,
                    selectionController: widget.selectionController,
                  ),
                ),
                TickerMode(
                  enabled: widget.isActive && _segment == StatsSegment.bests,
                  child: const BestsScreen(embedded: true),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final String label;
  final bool selected;
  final bool reduceMotion;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.reduceMotion,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: AnimatedContainer(
            duration: reduceMotion ? Duration.zero : AppTheme.routeFadeDuration,
            curve: AppTheme.motionEaseOut,
            constraints: const BoxConstraints(minHeight: AppTheme.minTouchTarget),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.space12,
              vertical: 6,
            ),
            decoration: selected
                ? BoxDecoration(
                    color: AppTheme.mintWash.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.primary.withValues(alpha: 0.50),
                      width: 1,
                    ),
                  )
                : BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.transparent, width: 1),
                  ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: AppTheme.bodyStyle.copyWith(
                  fontSize: 13.5,
                  color: selected ? AppTheme.primary : AppTheme.textMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
