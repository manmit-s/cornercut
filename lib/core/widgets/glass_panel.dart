import 'dart:ui';

import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/widgets/cornercut_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Semantic surface tone for [GlassPanel].
enum GlassTone {
  neutral,
  mint,
  coral,
  amber,
}

/// Translucent smoked-obsidian glass container with double-beveled specular
/// edges, a subtle diagonal reflection sheen, and optional edge light blooms.
///
/// Set [blur] to `true` only on hero/large non-scrolling panels so dense grids
/// stay locked at high refresh rates.
class GlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final GlassTone tone;
  final bool emphasized;
  final bool mintBottomRim;
  final bool topBottomGlow;
  final bool diagonalSheen;
  final bool blur;
  final double? width;
  final double? height;
  final BoxConstraints? constraints;
  final Clip clipBehavior;

  const GlassPanel({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = AppTheme.cornerRadius + 4,
    this.tone = GlassTone.neutral,
    this.emphasized = false,
    this.mintBottomRim = false,
    this.topBottomGlow = false,
    this.diagonalSheen = true,
    this.blur = false,
    this.width,
    this.height,
    this.constraints,
    this.clipBehavior = Clip.antiAlias,
  });

  @override
  Widget build(BuildContext context) {
    final (
      List<Color> fillColors,
      List<Color> outerBorderColors,
      Color innerBevelColor,
      Color rimGlowColor,
      List<BoxShadow>? shadows,
    ) = switch (tone) {
      GlassTone.mint => (
          emphasized
              ? const [
                  Color(0x99235B4A),
                  Color(0x80102A22),
                  Color(0x8C0B1C17),
                ]
              : const [
                  Color(0x801E4A3C),
                  Color(0x6E0F241E),
                  Color(0x780B1915),
                ],
          emphasized
              ? const [
                  Color(0xF0A6FFE2),
                  Color(0xCC00E5A0),
                  Color(0xB84CEEC0),
                ]
              : const [
                  Color(0xD97EF7D1),
                  Color(0x9900E5A0),
                  Color(0x7800B87A),
                ],
          const Color(0x3D9CFDE0),
          AppTheme.primary,
          [
            BoxShadow(
              color: AppTheme.primary.withValues(alpha: emphasized ? 0.30 : 0.16),
              blurRadius: emphasized ? 26 : 16,
              spreadRadius: emphasized ? 0.5 : 0,
            ),
            if (emphasized)
              BoxShadow(
                color: AppTheme.primary.withValues(alpha: 0.14),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
          ],
        ),
      GlassTone.coral => (
          const [
            Color(0x8C3D1D25),
            Color(0x78231116),
            Color(0x82170C10),
          ],
          [
            Color(emphasized ? 0xD9FF9AAB : 0xA6FF7D93),
            AppTheme.duel.withValues(alpha: emphasized ? 0.72 : 0.44),
            AppTheme.duel.withValues(alpha: emphasized ? 0.52 : 0.30),
          ],
          const Color(0x2EFF8EA2),
          AppTheme.duel,
          [
            BoxShadow(
              color: AppTheme.duel.withValues(alpha: emphasized ? 0.22 : 0.10),
              blurRadius: emphasized ? 18 : 12,
            ),
          ],
        ),
      GlassTone.amber => (
          const [
            Color(0x85382B13),
            Color(0x73211A0D),
            Color(0x7D16120B),
          ],
          [
            Color(emphasized ? 0xD9FFE082 : 0xA6F7CE4E),
            AppTheme.inspection.withValues(alpha: emphasized ? 0.65 : 0.40),
            AppTheme.inspection.withValues(alpha: emphasized ? 0.42 : 0.24),
          ],
          const Color(0x2BFFDF82),
          AppTheme.inspection,
          emphasized
              ? [
                  BoxShadow(
                    color: AppTheme.inspection.withValues(alpha: 0.16),
                    blurRadius: 14,
                  ),
                ]
              : null,
        ),
      GlassTone.neutral => (
          const [
            Color(0x8C30393D),
            Color(0x701B2124),
            Color(0x7A121619),
          ],
          const [
            Color(0x9EF4F1EA),
            Color(0x45809299),
            Color(0x5C64747A),
          ],
          const Color(0x1CF4F1EA),
          AppTheme.primary,
          [
            if (mintBottomRim)
              BoxShadow(
                color: AppTheme.primary.withValues(alpha: 0.16),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            const BoxShadow(
              color: Color(0x3D000000),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
    };

    final radius = BorderRadius.circular(borderRadius);

    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: fillColors,
          stops: const [0.0, 0.48, 1.0],
        ),
      ),
      child: Stack(
        children: [
          // Soft top internal glass frost reflection
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 30,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFFF4F1EA).withValues(
                        alpha: tone == GlassTone.mint ? 0.14 : 0.09,
                      ),
                      const Color(0x00F4F1EA),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Subtle diagonal glass gleam catching light across the upper edge
          if (diagonalSheen)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: const Alignment(-1.1, -1.0),
                      end: const Alignment(0.55, 0.9),
                      colors: [
                        const Color(0x00F4F1EA),
                        const Color(0xFFF4F1EA).withValues(
                          alpha: tone == GlassTone.mint ? 0.08 : 0.045,
                        ),
                        const Color(0x00F4F1EA),
                      ],
                      stops: const [0.18, 0.42, 0.66],
                    ),
                  ),
                ),
              ),
            ),
          if (padding != null)
            Padding(padding: padding!, child: child)
          else
            child,
        ],
      ),
    );

    if (blur) {
      surface = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: surface,
        ),
      );
    } else {
      surface = ClipRRect(
        borderRadius: radius,
        clipBehavior: clipBehavior,
        child: surface,
      );
    }

    return Container(
      width: width,
      height: height,
      constraints: constraints,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: shadows,
      ),
      child: CustomPaint(
        foregroundPainter: _BeveledGlassBorderPainter(
          borderRadius: borderRadius,
          outerColors: outerBorderColors,
          innerBevelColor: innerBevelColor,
          rimGlowColor: rimGlowColor,
          strokeWidth: emphasized ? 1.35 : 1.15,
          mintBottomRim: mintBottomRim,
          topBottomGlow: topBottomGlow,
        ),
        child: surface,
      ),
    );
  }
}

class _BeveledGlassBorderPainter extends CustomPainter {
  final double borderRadius;
  final List<Color> outerColors;
  final Color innerBevelColor;
  final Color rimGlowColor;
  final double strokeWidth;
  final bool mintBottomRim;
  final bool topBottomGlow;

  const _BeveledGlassBorderPainter({
    required this.borderRadius,
    required this.outerColors,
    required this.innerBevelColor,
    required this.rimGlowColor,
    required this.strokeWidth,
    required this.mintBottomRim,
    required this.topBottomGlow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final outerRRect = RRect.fromRectAndRadius(
      rect.deflate(strokeWidth / 2),
      Radius.circular((borderRadius - strokeWidth / 2).clamp(0, 999)),
    );

    // 1. Primary frosted specular outer rim (bright top, softer sides, lit bottom)
    canvas.drawRRect(
      outerRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: outerColors,
          stops: const [0.0, 0.50, 1.0],
        ).createShader(rect),
    );

    // 2. Subtle inner machined chamfer bevel (gives true thick-glass depth)
    if (size.width > 24 && size.height > 24) {
      final inset = strokeWidth + 1.1;
      final innerRRect = RRect.fromRectAndRadius(
        rect.deflate(inset),
        Radius.circular((borderRadius - inset).clamp(0, 999)),
      );
      canvas.drawRRect(
        innerRRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.75
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              innerBevelColor,
              innerBevelColor.withValues(alpha: 0.04),
              innerBevelColor.withValues(alpha: 0.14),
            ],
            stops: const [0.0, 0.45, 1.0],
          ).createShader(rect),
      );
    }

    // 3. Soft center top-edge specular streak (real glass light catch)
    final streakStart = (borderRadius + 6).clamp(8.0, size.width * 0.35);
    final streakEnd = (size.width - streakStart).clamp(streakStart, size.width);
    if (streakEnd > streakStart) {
      canvas.drawLine(
        Offset(streakStart, strokeWidth / 2),
        Offset(streakEnd, strokeWidth / 2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = topBottomGlow ? 2.2 : 1.5
          ..strokeCap = StrokeCap.round
          ..shader = LinearGradient(
            colors: [
              const Color(0x00FFFFFF),
              topBottomGlow
                  ? const Color(0xD9C8FFEE)
                  : const Color(0x73F4F1EA),
              const Color(0x00FFFFFF),
            ],
            stops: const [0.0, 0.5, 1.0],
          ).createShader(Rect.fromLTWH(streakStart, 0, streakEnd - streakStart, 4)),
      );
    }

    // 4. Optional glowing mint/accent bottom rim bloom
    if ((mintBottomRim || topBottomGlow) && streakEnd > streakStart) {
      final y = size.height - strokeWidth / 2;
      canvas.drawLine(
        Offset(streakStart, y),
        Offset(streakEnd, y),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = topBottomGlow ? 4.2 : 2.6
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.2)
          ..shader = LinearGradient(
            colors: [
              rimGlowColor.withValues(alpha: 0.0),
              rimGlowColor.withValues(alpha: topBottomGlow ? 0.72 : 0.46),
              rimGlowColor.withValues(alpha: 0.0),
            ],
            stops: const [0.08, 0.5, 0.92],
          ).createShader(Rect.fromLTWH(streakStart, y - 2, streakEnd - streakStart, 4)),
      );
      canvas.drawLine(
        Offset(streakStart, y),
        Offset(streakEnd, y),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = topBottomGlow ? 1.8 : 1.3
          ..strokeCap = StrokeCap.round
          ..shader = LinearGradient(
            colors: [
              rimGlowColor.withValues(alpha: 0.0),
              topBottomGlow
                  ? const Color(0xEB9EFCE0)
                  : rimGlowColor.withValues(alpha: 0.65),
              rimGlowColor.withValues(alpha: 0.0),
            ],
            stops: const [0.10, 0.5, 0.90],
          ).createShader(Rect.fromLTWH(streakStart, y - 2, streakEnd - streakStart, 4)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BeveledGlassBorderPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.mintBottomRim != mintBottomRim ||
        oldDelegate.topBottomGlow != topBottomGlow ||
        oldDelegate.innerBevelColor != innerBevelColor ||
        oldDelegate.rimGlowColor != rimGlowColor ||
        oldDelegate.outerColors != outerColors;
  }
}

/// Circular frosted-glass icon button matching Profile's floating Back control.
class GlassIconButton extends StatelessWidget {
  final CornerCutIconType icon;
  final String tooltip;
  final VoidCallback onPressed;
  final double visualSize;
  final double iconSize;
  final Color? color;
  final GlassTone tone;
  final bool emphasized;

  const GlassIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.visualSize = 40,
    this.iconSize = 18,
    this.color,
    this.tone = GlassTone.neutral,
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ??
        (tone == GlassTone.mint ? AppTheme.primary : AppTheme.textPrimary);

    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: visualSize < 42 ? 42 : visualSize + 4,
              height: AppTheme.minTouchTarget,
              child: Center(
                child: GlassPanel(
                  borderRadius: 999,
                  tone: tone,
                  emphasized: emphasized,
                  diagonalSheen: false,
                  width: visualSize,
                  height: visualSize,
                  child: Center(
                    child: CornerCutIcon(
                      icon,
                      size: iconSize,
                      color: resolvedColor,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Recessed smoked-glass [InputDecoration] shared across all dialogs and sheets.
InputDecoration glassInputDecoration({
  String? labelText,
  String? hintText,
  String? prefixText,
  TextStyle? prefixStyle,
  String? suffixText,
  TextStyle? suffixStyle,
  TextStyle? hintStyle,
  String? errorText,
  int? errorMaxLines,
  Widget? prefixIcon,
  BoxConstraints? prefixIconConstraints,
  Widget? suffixIcon,
  EdgeInsetsGeometry contentPadding = const EdgeInsets.symmetric(
    horizontal: AppTheme.space12 + 2,
    vertical: AppTheme.space12,
  ),
  double borderRadius = 14,
}) {
  return InputDecoration(
    labelText: labelText,
    labelStyle: AppTheme.labelStyle,
    hintText: hintText,
    hintStyle: hintStyle ??
        AppTheme.labelStyle.copyWith(color: AppTheme.textTertiary),
    prefixText: prefixText,
    prefixStyle: prefixStyle,
    suffixText: suffixText,
    suffixStyle: suffixStyle,
    errorText: errorText,
    errorMaxLines: errorMaxLines,
    prefixIcon: prefixIcon,
    prefixIconConstraints: prefixIconConstraints,
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: const Color(0x88111619),
    contentPadding: contentPadding,
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(borderRadius),
      borderSide: const BorderSide(color: Color(0x667D8D93), width: 1),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(borderRadius),
      borderSide: const BorderSide(color: AppTheme.primary, width: 1.4),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(borderRadius),
      borderSide: const BorderSide(color: AppTheme.duel, width: 1.2),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(borderRadius),
      borderSide: const BorderSide(color: AppTheme.duel, width: 1.4),
    ),
  );
}

/// Smoked-obsidian ambient backdrop with emerald (and optional coral) mist blooms
/// designed to shine visibly through translucent [GlassPanel] cards.
class AmbientBackdrop extends StatelessWidget {
  final Widget child;
  final bool timerCenterGlow;
  final bool topLeftMist;
  final bool topRightMist;
  final bool bottomCoralMist;

  const AmbientBackdrop({
    super.key,
    required this.child,
    this.timerCenterGlow = false,
    this.topLeftMist = false,
    this.topRightMist = false,
    this.bottomCoralMist = false,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFF0A0D0E)),
        if (topLeftMist)
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(-0.78, -0.82),
                  radius: 1.05,
                  colors: [
                    Color(0x2E00E5A0),
                    Color(0x12162A24),
                    Color(0x000A0D0E),
                  ],
                  stops: [0.0, 0.44, 1.0],
                ),
              ),
            ),
          ),
        if (topRightMist)
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.92, -0.85),
                  radius: 0.92,
                  colors: [
                    Color(0x3000E5A0),
                    Color(0x12152621),
                    Color(0x000A0D0E),
                  ],
                  stops: [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
        if (timerCenterGlow)
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.0, 0.02),
                  radius: 0.88,
                  colors: [
                    Color(0x2E00E5A0),
                    Color(0x14152822),
                    Color(0x000A0D0E),
                  ],
                  stops: [0.0, 0.46, 1.0],
                ),
              ),
            ),
          ),
        if (bottomCoralMist)
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(-0.65, 0.92),
                  radius: 0.72,
                  colors: [
                    Color(0x26FF4D6A),
                    Color(0x0D2B141A),
                    Color(0x000A0D0E),
                  ],
                  stops: [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
        child,
      ],
    );
  }
}
