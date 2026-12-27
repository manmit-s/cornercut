import 'package:chronospin/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Variants for [ChunkyButton] matching CornerCut's token palette.
enum ChunkyButtonVariant {
  primary,
  secondary,
  selected,
}

/// Tactile 16 px rounded button with a 4 px bottom pressed ledge.
class ChunkyButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final ChunkyButtonVariant variant;
  final double height;
  final bool expand;
  final String? semanticsLabel;

  const ChunkyButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.variant = ChunkyButtonVariant.primary,
    this.height = AppTheme.mainButtonHeight,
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
    final (Color faceColor, Color ledgeColor, Color textColor) =
        switch (widget.variant) {
      ChunkyButtonVariant.primary || ChunkyButtonVariant.selected => (
          enabled ? AppTheme.primary : AppTheme.surfaceRaised,
          enabled ? AppTheme.primaryLedge : AppTheme.secondaryLedge,
          enabled ? AppTheme.onPrimary : AppTheme.textMuted,
        ),
      ChunkyButtonVariant.secondary => (
          AppTheme.surfaceRaised,
          AppTheme.secondaryLedge,
          enabled ? AppTheme.textPrimary : AppTheme.textMuted,
        ),
    };

    final depressed = _isPressed && enabled;
    final ledge = AppTheme.buttonLedge;
    final topOffset = depressed ? ledge : 0.0;
    final bottomInset = depressed ? 0.0 : ledge;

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
                      borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
                    ),
                  ),
                ),
                Positioned.fill(
                  top: topOffset,
                  bottom: bottomInset,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: faceColor,
                      borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
                    ),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.space16,
                        ),
                        child: DefaultTextStyle.merge(
                          style: AppTheme.bodyStyle.copyWith(color: textColor),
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
