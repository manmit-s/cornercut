import 'package:chronospin/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Semantic variants for [ChunkyButton] aligned with CornerCut's color temperatures.
enum ChunkyButtonVariant {
  primary,
  secondary,
  selected,
  warning,
  danger,
}

/// Refined tactile button with sharp 12 px corners and a 3 px pressed ledge.
class ChunkyButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final ChunkyButtonVariant variant;
  final double height;
  final double radius;
  final bool expand;
  final String? semanticsLabel;

  const ChunkyButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.variant = ChunkyButtonVariant.primary,
    this.height = AppTheme.mainButtonHeight,
    this.radius = AppTheme.buttonRadius,
    this.expand = true,
    this.semanticsLabel,
  });

  @override
  State<ChunkyButton> createState() => _ChunkyButtonState();
}

class _ChunkyButtonState extends State<ChunkyButton> {
  bool _isPressed = false;

  void _setPressed(bool pressed) {
    if (_isPressed != pressed) {
      setState(() => _isPressed = pressed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final (
      Color faceColor,
      Color ledgeColor,
      Color textColor,
      Color? borderColor,
    ) = switch (widget.variant) {
      ChunkyButtonVariant.primary || ChunkyButtonVariant.selected => (
          enabled ? AppTheme.primary : AppTheme.elevated,
          enabled ? AppTheme.primaryLedge : AppTheme.secondaryLedge,
          enabled ? AppTheme.onPrimary : AppTheme.textMuted,
          null,
        ),
      ChunkyButtonVariant.warning => (
          enabled ? AppTheme.inspection : AppTheme.elevated,
          enabled ? AppTheme.inspectionLedge : AppTheme.secondaryLedge,
          enabled ? AppTheme.onSemantic : AppTheme.textMuted,
          null,
        ),
      ChunkyButtonVariant.danger => (
          enabled ? AppTheme.duel : AppTheme.elevated,
          enabled ? AppTheme.duelLedge : AppTheme.secondaryLedge,
          enabled ? AppTheme.onSemantic : AppTheme.textMuted,
          null,
        ),
      ChunkyButtonVariant.secondary => (
          AppTheme.elevated,
          AppTheme.secondaryLedge,
          enabled ? AppTheme.textPrimary : AppTheme.textMuted,
          AppTheme.borderStrong,
        ),
    };

    final depressed = _isPressed && enabled;
    final ledge = AppTheme.buttonLedge;
    final topOffset = depressed ? ledge : 0.0;
    final bottomInset = depressed ? 0.0 : ledge;
    final borderRadius = BorderRadius.circular(widget.radius);

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticsLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _setPressed(true) : null,
        onTapUp: enabled
            ? (_) {
                _setPressed(false);
                widget.onPressed?.call();
              }
            : null,
        onTapCancel: enabled ? () => _setPressed(false) : null,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: widget.expand ? double.infinity : AppTheme.minTouchTarget,
            minHeight: widget.height,
          ),
          child: SizedBox(
            height: widget.height,
            width: widget.expand ? double.infinity : null,
            child: Stack(
              children: [
                Positioned.fill(
                  top: ledge,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: ledgeColor,
                      borderRadius: borderRadius,
                    ),
                  ),
                ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 50),
                  curve: AppTheme.motionSnap,
                  left: 0,
                  right: 0,
                  top: topOffset,
                  bottom: bottomInset,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: faceColor,
                      borderRadius: borderRadius,
                      border: borderColor != null
                          ? Border.all(color: borderColor, width: 1)
                          : null,
                    ),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.space16,
                        ),
                        child: DefaultTextStyle.merge(
                          style: AppTheme.bodyStyle.copyWith(
                            color: textColor,
                            letterSpacing: 0.2,
                          ),
                          child: IconTheme.merge(
                            data: IconThemeData(color: textColor),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: widget.child,
                            ),
                          ),
                        ),
                      ),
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
