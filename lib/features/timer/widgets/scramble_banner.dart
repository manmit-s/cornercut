import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/core/widgets/chunky_button.dart';
import 'package:chronospin/core/widgets/cornercut_icons.dart';
import 'package:chronospin/core/widgets/cornercut_toast.dart';
import 'package:chronospin/features/timer/scramble_providers.dart';
import 'package:chronospin/features/timer/widgets/scramble_net.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Formats a 3×3 scramble into **at most 2 balanced lines** with tight spacing.
///
/// Short scrambles (<= 6 moves) stay on 1 line.
String formatScrambleInTwoLines(String scramble) {
  final moves = scramble
      .trim()
      .split(RegExp(r'\s+'))
      .where((m) => m.isNotEmpty)
      .toList();
  if (moves.isEmpty) {
    return '';
  }
  if (moves.length <= 6) {
    return moves.join(' ');
  }
  final splitIndex = (moves.length + 1) ~/ 2;
  final line1 = moves.sublist(0, splitIndex).join(' ');
  final line2 = moves.sublist(splitIndex).join(' ');
  return '$line1\n$line2';
}

/// Alias preserved for callers importing the previous helper name.
String formatScrambleInGroupsOfFive(String scramble) =>
    formatScrambleInTwoLines(scramble);

/// Returns true if [text] styled with [style] overflows [maxLines] within [maxWidth].
bool doesScrambleOverflow({
  required String text,
  required TextStyle style,
  required double maxWidth,
  required TextScaler textScaler,
  int maxLines = 2,
}) {
  if (maxWidth <= 0) {
    return false;
  }
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: textScaler,
    maxLines: maxLines,
  )..layout(maxWidth: maxWidth);
  return painter.didExceedMaxLines;
}

/// Shows an animated centered overlay dialog enlarging the 2D scramble net.
Future<void> showEnlargedScrambleNet(BuildContext context, String scramble) {
  return _showScaledCenterDialog(
    context,
    child: _EnlargedScrambleNetDialog(scramble: scramble),
  );
}

/// Shows an animated centered overlay dialog displaying the full scramble.
Future<void> showEnlargedScrambleText(BuildContext context, String scramble) {
  return _showScaledCenterDialog(
    context,
    child: _EnlargedScrambleTextDialog(scramble: scramble),
  );
}

Future<void> _showScaledCenterDialog(
  BuildContext context, {
  required Widget child,
}) {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss',
    barrierColor: const Color(0xCC0B0C0F),
    transitionDuration:
        reduceMotion ? Duration.zero : const Duration(milliseconds: 220),
    pageBuilder: (dialogContext, _, _) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.screenPadding,
            vertical: AppTheme.space24,
          ),
          child: child,
        ),
      );
    },
    transitionBuilder: (dialogContext, animation, _, dialogChild) {
      if (reduceMotion) {
        return dialogChild;
      }
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppTheme.motionEaseOut,
        reverseCurve: const Cubic(0.4, 0.0, 1.0, 1.0),
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.88, end: 1.0).animate(curved),
          child: dialogChild,
        ),
      );
    },
  );
}

/// Displays the active 3×3 scramble side-by-side with its 2D net (left),
/// tight 2-line scramble text (right), and optional Edit / Refresh buttons.
///
/// - Tapping the 2D net **always** enlarges it at the center of the screen (when [interactive] is true).
/// - When the scramble sequence overflows 2 lines, displays `"Tap to see scramble"`
///   and tapping enlarges the full scramble at the center of the screen.
class ScrambleBanner extends ConsumerWidget {
  final VoidCallback? onRefresh;
  final VoidCallback? onEdit;
  final bool interactive;

  const ScrambleBanner({
    super.key,
    this.onRefresh,
    this.onEdit,
    this.interactive = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scrambleAsync = ref.watch(scrambleControllerProvider);

    return scrambleAsync.when(
      loading: () => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppTheme.space12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const _ScramblePulseMark(),
            const SizedBox(width: AppTheme.space12),
            Flexible(
              child: Text(
                'Getting scramble…',
                textAlign: TextAlign.center,
                style: AppTheme.labelStyle,
              ),
            ),
          ],
        ),
      ),
      error: (_, _) => Container(
        padding: const EdgeInsets.all(AppTheme.space16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
          border: Border.all(
            color: AppTheme.duel.withValues(alpha: 0.45),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Couldn't create a scramble.",
              textAlign: TextAlign.center,
              style: AppTheme.bodyStyle,
            ),
            const SizedBox(height: AppTheme.space12),
            ChunkyButton(
              variant: ChunkyButtonVariant.secondary,
              height: AppTheme.minTouchTarget,
              expand: false,
              onPressed: () {
                ref.read(scrambleControllerProvider.notifier).loadNext();
              },
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
      data: (scramble) {
        final normalizedMoves = scramble
            .trim()
            .split(RegExp(r'\s+'))
            .where((m) => m.isNotEmpty)
            .toList();
        // Keep short/10-move scrambles cleanly split into 1–2 lines; let
        // full 3×3 (18–25 move) scrambles wrap naturally across up to 4 lines
        // beside the larger 2D net so they never overflow on 360 dp phones.
        final displayText = normalizedMoves.length <= 12
            ? formatScrambleInTwoLines(scramble)
            : normalizedMoves.join(' ');
        final textStyle = AppTheme.scrambleStyle.copyWith(
          fontSize: 13.5,
          height: 1.38,
          letterSpacing: -0.2,
        );
        final textScaler = MediaQuery.textScalerOf(context);
        const int maxLines = 4;

        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
            border: Border.all(color: AppTheme.border, width: 1),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Left: 2D scramble net (always tappable to enlarge when interactive)
              if (interactive)
                Semantics(
                  button: true,
                  label: 'Enlarge scramble net',
                  excludeSemantics: true,
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(AppTheme.chipRadius),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppTheme.chipRadius),
                      onTap: () => showEnlargedScrambleNet(context, scramble),
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: ScrambleNet(
                          scramble: scramble,
                          height: 82,
                        ),
                      ),
                    ),
                  ),
                )
              else
                IgnorePointer(
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: ScrambleNet(
                      scramble: scramble,
                      height: 82,
                    ),
                  ),
                ),
              const SizedBox(width: 10),
              // Right: readable 3-line max scramble (or overflow prompt) + Edit / Refresh
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final overflows = doesScrambleOverflow(
                          text: displayText,
                          style: textStyle,
                          maxWidth: constraints.maxWidth,
                          textScaler: textScaler,
                          maxLines: maxLines,
                        );

                        if (overflows) {
                          final overflowPrompt = Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppTheme.space12,
                              vertical: AppTheme.space8,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceRaised,
                              borderRadius:
                                  BorderRadius.circular(AppTheme.chipRadius),
                              border: Border.all(
                                color: AppTheme.borderStrong,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const CornerCutIcon(
                                  CornerCutIconType.expand,
                                  size: 14,
                                  color: AppTheme.primary,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Tap to see scramble',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.labelStyle.copyWith(
                                      fontSize: 12,
                                      color: AppTheme.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );

                          if (!interactive) {
                            return overflowPrompt;
                          }
                          return Semantics(
                            button: true,
                            label: 'Tap to see full scramble',
                            excludeSemantics: true,
                            child: InkWell(
                              borderRadius:
                                  BorderRadius.circular(AppTheme.chipRadius),
                              onTap: () =>
                                  showEnlargedScrambleText(context, scramble),
                              child: overflowPrompt,
                            ),
                          );
                        }

                        return Align(
                          alignment: Alignment.centerLeft,
                          child: Semantics(
                            label: 'Scramble: $scramble',
                            excludeSemantics: true,
                            child: Text(
                              displayText,
                              maxLines: maxLines,
                              textAlign: TextAlign.left,
                              style: textStyle,
                            ),
                          ),
                        );
                      },
                    ),
                    if (onEdit != null || onRefresh != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (onEdit != null)
                            _BannerActionButton(
                              icon: CornerCutIconType.edit,
                              semanticsLabel: 'Edit scramble',
                              onTap: onEdit!,
                            ),
                          if (onEdit != null && onRefresh != null)
                            const SizedBox(width: 6),
                          if (onRefresh != null)
                            _BannerActionButton(
                              icon: CornerCutIconType.refresh,
                              semanticsLabel: 'Refresh scramble',
                              onTap: onRefresh!,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _EnlargedScrambleNetDialog extends StatelessWidget {
  final String scramble;

  const _EnlargedScrambleNetDialog({required this.scramble});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final netHeight = ((screenWidth - 96) / 1.4).clamp(150.0, 240.0);

    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(AppTheme.sheetRadius),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.sheetRadius),
          border: Border.all(color: AppTheme.borderStrong, width: 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('SCRAMBLE NET', style: AppTheme.sectionLabelStyle),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const CornerCutIcon(
                    CornerCutIconType.close,
                    color: AppTheme.textMuted,
                    size: 18,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space8),
            Container(
              padding: const EdgeInsets.all(AppTheme.space16),
              decoration: BoxDecoration(
                color: AppTheme.bg,
                borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
                border: Border.all(color: AppTheme.border, width: 1),
              ),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: ScrambleNet(
                    scramble: scramble,
                    height: netHeight,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppTheme.space12),
            Text(
              'White top · Green front',
              textAlign: TextAlign.center,
              style: AppTheme.monoDeltaStyle.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppTheme.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EnlargedScrambleTextDialog extends StatelessWidget {
  final String scramble;

  const _EnlargedScrambleTextDialog({required this.scramble});

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: scramble));
    if (!context.mounted) {
      return;
    }
    CornerCutToast.show(
      context,
      message: 'Scramble copied',
      tone: CornerCutToastTone.info,
      icon: CornerCutIconType.copy,
      duration: const Duration(milliseconds: 2200),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(AppTheme.sheetRadius),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.sheetRadius),
          border: Border.all(color: AppTheme.borderStrong, width: 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('SCRAMBLE', style: AppTheme.sectionLabelStyle),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const CornerCutIcon(
                    CornerCutIconType.close,
                    color: AppTheme.textMuted,
                    size: 18,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: SingleChildScrollView(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppTheme.space16),
                  decoration: BoxDecoration(
                    color: AppTheme.bg,
                    borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
                    border: Border.all(color: AppTheme.border, width: 1),
                  ),
                  child: Text(
                    scramble.trim().split(RegExp(r'\s+')).join(' '),
                    textAlign: TextAlign.center,
                    style: AppTheme.scrambleStyle.copyWith(
                      fontSize: 20,
                      height: 1.65,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppTheme.space16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => _copy(context),
                  icon: const CornerCutIcon(
                    CornerCutIconType.copy,
                    size: 16,
                    color: AppTheme.primary,
                  ),
                  label: Text(
                    'Copy',
                    style: AppTheme.labelStyle.copyWith(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppTheme.space8),
                SizedBox(
                  width: 96,
                  child: ChunkyButton(
                    height: AppTheme.minTouchTarget,
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Done'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BannerActionButton extends StatelessWidget {
  final CornerCutIconType icon;
  final String semanticsLabel;
  final VoidCallback onTap;

  const _BannerActionButton({
    required this.icon,
    required this.semanticsLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticsLabel,
      excludeSemantics: true,
      child: Material(
        color: AppTheme.elevated,
        borderRadius: BorderRadius.circular(AppTheme.chipRadius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.chipRadius),
          child: Container(
            width: 34,
            height: 32,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTheme.chipRadius),
              border: Border.all(
                color: AppTheme.borderStrong,
                width: 1,
              ),
            ),
            child: Center(
              child: CornerCutIcon(
                icon,
                color: AppTheme.textMuted,
                size: 16,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Precise 2×2 geometric pulse used while generating a TNoodle scramble.
class _ScramblePulseMark extends StatefulWidget {
  const _ScramblePulseMark();

  @override
  State<_ScramblePulseMark> createState() => _ScramblePulseMarkState();
}

class _ScramblePulseMarkState extends State<_ScramblePulseMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      return CustomPaint(
        size: const Size.square(16),
        painter: const _ScrambleGridPainter(activeIndex: 0),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final step = (_controller.value * 16).floor() % 4;
        return CustomPaint(
          size: const Size.square(16),
          painter: _ScrambleGridPainter(activeIndex: step),
        );
      },
    );
  }
}

class _ScrambleGridPainter extends CustomPainter {
  final int activeIndex;

  const _ScrambleGridPainter({required this.activeIndex});

  @override
  void paint(Canvas canvas, Size size) {
    const double gap = 2;
    final cell = (size.width - gap) / 2;
    const order = [0, 1, 3, 2];
    final activeCell = order[activeIndex];

    for (int i = 0; i < 4; i++) {
      final col = i % 2;
      final row = i ~/ 2;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(col * (cell + gap), row * (cell + gap), cell, cell),
        const Radius.circular(1.5),
      );
      final isActive = i == activeCell;
      canvas.drawRRect(
        rect,
        Paint()..color = isActive ? AppTheme.primary : AppTheme.borderStrong,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ScrambleGridPainter oldDelegate) {
    return oldDelegate.activeIndex != activeIndex;
  }
}
