import 'dart:async';

import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/widgets/cornercut_icons.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:material_ui/material_ui.dart';

/// Semantic color tone for [CornerCutToast].
enum CornerCutToastTone {
  info,
  warning,
  danger,
}

/// Provides the vertical height reserved by a persistent bottom navigation dock
/// so root-overlay [CornerCutToast] notifications float cleanly above it.
///
/// Routes pushed above the shell (e.g. `TimerScreen`, `ProfileScreen`) sit
/// outside this scope and automatically return to the default bottom margin.
class BottomDockScope extends InheritedWidget {
  final double bottomInset;

  const BottomDockScope({
    super.key,
    required this.bottomInset,
    required super.child,
  });

  static double insetOf(BuildContext context) {
    final scope =
        context.getInheritedWidgetOfExactType<BottomDockScope>();
    return scope?.bottomInset ?? 0.0;
  }

  @override
  bool updateShouldNotify(covariant BottomDockScope oldWidget) =>
      oldWidget.bottomInset != bottomInset;
}

/// Manages a single animated floating toast rendered on the root [Overlay].
///
/// Guarantees deterministic auto-dismiss (default `2.8 s`) even when an action
/// button like `Undo` is present, avoiding Flutter `SnackBar` persistence bugs.
class CornerCutToast {
  const CornerCutToast._();

  static OverlayEntry? _activeEntry;
  static _CornerCutToastWidgetState? _activeState;

  static const Duration defaultDuration = Duration(milliseconds: 2800);

  /// Displays a floating toast on the root overlay, replacing any active toast.
  static void show(
    BuildContext context, {
    required String message,
    CornerCutToastTone tone = CornerCutToastTone.info,
    CornerCutIconType? icon,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = defaultDuration,
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) {
      return;
    }

    dismissImmediately();

    final extraBottomInset = BottomDockScope.insetOf(context);
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _CornerCutToastWidget(
        message: message,
        tone: tone,
        icon: icon,
        actionLabel: actionLabel,
        onAction: onAction,
        duration: duration,
        extraBottomInset: extraBottomInset,
        onMounted: (state) {
          if (_activeEntry == entry) {
            _activeState = state;
          }
        },
        onRemoved: () {
          if (_activeEntry == entry) {
            _activeEntry = null;
            _activeState = null;
          }
          if (entry.mounted) {
            entry.remove();
          }
        },
      ),
    );

    _activeEntry = entry;
    overlay.insert(entry);
  }

  /// Animates out any currently visible toast.
  static void dismiss() {
    _activeState?.dismiss();
  }

  /// Removes any active toast synchronously without animation.
  static void dismissImmediately() {
    final entry = _activeEntry;
    _activeEntry = null;
    _activeState = null;
    if (entry != null && entry.mounted) {
      entry.remove();
    }
  }
}

class _CornerCutToastWidget extends StatefulWidget {
  final String message;
  final CornerCutToastTone tone;
  final CornerCutIconType? icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;
  final double extraBottomInset;
  final ValueChanged<_CornerCutToastWidgetState> onMounted;
  final VoidCallback onRemoved;

  const _CornerCutToastWidget({
    required this.message,
    required this.tone,
    required this.icon,
    required this.actionLabel,
    required this.onAction,
    required this.duration,
    required this.extraBottomInset,
    required this.onMounted,
    required this.onRemoved,
  });

  @override
  State<_CornerCutToastWidget> createState() => _CornerCutToastWidgetState();
}

class _CornerCutToastWidgetState extends State<_CornerCutToastWidget>
    with TickerProviderStateMixin {
  late final AnimationController _entryController;
  late final AnimationController _progressController;
  Timer? _dismissTimer;
  bool _isDismissing = false;

  @override
  void initState() {
    super.initState();
    widget.onMounted(this);

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _progressController = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: 1.0,
    );

    _entryController.forward();
    _progressController.reverse();
    _dismissTimer = Timer(widget.duration, dismiss);
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    _entryController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  void dismiss() {
    if (_isDismissing || !mounted) {
      return;
    }
    _isDismissing = true;
    _dismissTimer?.cancel();

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      widget.onRemoved();
      return;
    }

    _entryController.reverse().whenComplete(() {
      if (mounted) {
        widget.onRemoved();
      }
    });
  }

  void _handleAction() {
    widget.onAction?.call();
    dismiss();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    final (Color accent, GlassTone glassTone, CornerCutIconType fallbackIcon) =
        switch (widget.tone) {
      CornerCutToastTone.info => (
          AppTheme.primary,
          GlassTone.mint,
          CornerCutIconType.info,
        ),
      CornerCutToastTone.warning => (
          AppTheme.inspection,
          GlassTone.amber,
          CornerCutIconType.warning,
        ),
      CornerCutToastTone.danger => (
          AppTheme.duel,
          GlassTone.coral,
          CornerCutIconType.delete,
        ),
    };

    final curved = CurvedAnimation(
      parent: _entryController,
      curve: AppTheme.motionEaseOut,
      reverseCurve: const Cubic(0.4, 0.0, 1.0, 1.0),
    );

    final toastCard = Semantics(
      liveRegion: true,
      child: Material(
        color: Colors.transparent,
        child: Dismissible(
          key: const ValueKey('cornercut_toast'),
          direction: DismissDirection.down,
          onDismissed: (_) {
            _dismissTimer?.cancel();
            widget.onRemoved();
          },
          child: GlassPanel(
            borderRadius: 16,
            tone: glassTone,
            emphasized: true,
            blur: true,
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.space12,
                    AppTheme.space12,
                    AppTheme.space12,
                    AppTheme.space12,
                  ),
                  child: Row(
                    children: [
                      GlassPanel(
                        borderRadius: 9,
                        tone: glassTone,
                        diagonalSheen: false,
                        width: 30,
                        height: 30,
                        child: Center(
                          child: CornerCutIcon(
                            widget.icon ?? fallbackIcon,
                            size: 16,
                            color: accent,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTheme.space12),
                      Expanded(
                        child: Text(
                          widget.message,
                          style: AppTheme.bodyStyle.copyWith(fontSize: 14),
                        ),
                      ),
                      if (widget.actionLabel != null &&
                          widget.onAction != null) ...[
                        const SizedBox(width: AppTheme.space8),
                        InkWell(
                          onTap: _handleAction,
                          borderRadius:
                              BorderRadius.circular(AppTheme.chipRadius),
                          child: Container(
                            constraints: const BoxConstraints(
                              minHeight: 34,
                              minWidth: 52,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppTheme.space12,
                              vertical: 6,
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
                            child: Center(
                              child: Text(
                                widget.actionLabel!,
                                style: AppTheme.monoDeltaStyle.copyWith(
                                  color: AppTheme.primary,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // Live draining countdown bar at bottom edge
                SizedBox(
                  height: 2,
                  child: reduceMotion
                      ? Container(color: accent.withValues(alpha: 0.45))
                      : AnimatedBuilder(
                          animation: _progressController,
                          builder: (context, _) {
                            return Align(
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: _progressController.value,
                                child: Container(color: accent),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return Positioned(
      left: AppTheme.screenPadding,
      right: AppTheme.screenPadding,
      bottom: bottomInset + widget.extraBottomInset + AppTheme.space24,
      child: Center(
        child: reduceMotion
            ? toastCard
            : FadeTransition(
                opacity: curved,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.45),
                    end: Offset.zero,
                  ).animate(curved),
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.95, end: 1.0).animate(curved),
                    child: toastCard,
                  ),
                ),
              ),
      ),
    );
  }
}
