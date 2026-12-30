import 'dart:math' as math;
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
  final double blurSigma;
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
    this.blurSigma = 12,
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
                  Color(0x9916332A),
                  Color(0x880E1B18),
                  Color(0x940A1211),
                ]
              : const [
                  Color(0x88132620),
                  Color(0x780D1614),
                  Color(0x820A100F),
                ],
          emphasized
              ? const [
                  Color(0xD98DECD2),
                  Color(0x9900E5A0),
                  Color(0x8036C9A2),
                ]
              : const [
                  Color(0xBF6FE2C2),
                  Color(0x7300E5A0),
                  Color(0x5C00B87A),
                ],
          const Color(0x289CFDE0),
          AppTheme.primary,
          [
            BoxShadow(
              color: AppTheme.primary.withValues(alpha: emphasized ? 0.16 : 0.08),
              blurRadius: emphasized ? 20 : 12,
            ),
            if (emphasized)
              BoxShadow(
                color: AppTheme.primary.withValues(alpha: 0.08),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
          ],
        ),
      GlassTone.coral => (
          const [
            Color(0x88351921),
            Color(0x781E0F13),
            Color(0x85140A0E),
          ],
          [
            Color(emphasized ? 0xCCFF96A7 : 0x99FF7D93),
            AppTheme.duel.withValues(alpha: emphasized ? 0.62 : 0.38),
            AppTheme.duel.withValues(alpha: emphasized ? 0.44 : 0.25),
          ],
          const Color(0x26FF8EA2),
          AppTheme.duel,
          [
            BoxShadow(
              color: AppTheme.duel.withValues(alpha: emphasized ? 0.18 : 0.08),
              blurRadius: emphasized ? 16 : 10,
            ),
          ],
        ),
      GlassTone.amber => (
          const [
            Color(0x82302511),
            Color(0x731C160B),
            Color(0x7D130F0A),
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
        alignment: Alignment.center,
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
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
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

/// Circular frosted-glass icon button matching Profile's floating Back control,
/// with a crisp tactile micro-press dip.
class GlassIconButton extends StatefulWidget {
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
  State<GlassIconButton> createState() => _GlassIconButtonState();
}

class _GlassIconButtonState extends State<GlassIconButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) {
      setState(() => _pressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final resolvedColor = widget.color ??
        (widget.tone == GlassTone.mint
            ? AppTheme.primary
            : AppTheme.textPrimary);

    return Tooltip(
      message: widget.tooltip,
      child: Semantics(
        button: true,
        label: widget.tooltip,
        excludeSemantics: true,
        child: AnimatedScale(
          scale: reduceMotion ? 1.0 : (_pressed ? 0.88 : 1.0),
          duration: Duration(milliseconds: _pressed ? 75 : 150),
          curve: AppTheme.motionSnap,
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: widget.onPressed,
              onTapDown: (_) => _setPressed(true),
              onTapUp: (_) => _setPressed(false),
              onTapCancel: () => _setPressed(false),
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: widget.visualSize < 42 ? 42 : widget.visualSize + 4,
                height: AppTheme.minTouchTarget,
                child: Center(
                  child: GlassPanel(
                    borderRadius: 999,
                    tone: widget.tone,
                    emphasized: widget.emphasized,
                    diagonalSheen: false,
                    width: widget.visualSize,
                    height: widget.visualSize,
                    child: Center(
                      child: CornerCutIcon(
                        widget.icon,
                        size: widget.iconSize,
                        color: resolvedColor,
                      ),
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
///
/// When [ambientPulse] is enabled (Home / Profile), the mist blooms drift slowly
/// on an `18 s` cycle to keep the dark glass quietly alive while honoring
/// reduced-motion settings.
class AmbientBackdrop extends StatefulWidget {
  final Widget child;
  final bool timerCenterGlow;
  final bool topLeftMist;
  final bool topRightMist;
  final bool bottomCoralMist;
  final bool ambientPulse;

  const AmbientBackdrop({
    super.key,
    required this.child,
    this.timerCenterGlow = false,
    this.topLeftMist = false,
    this.topRightMist = false,
    this.bottomCoralMist = false,
    this.ambientPulse = false,
  });

  @override
  State<AmbientBackdrop> createState() => _AmbientBackdropState();
}

class _AmbientBackdropState extends State<AmbientBackdrop>
    with SingleTickerProviderStateMixin {
  AnimationController? _driftController;

  @override
  void initState() {
    super.initState();
    if (widget.ambientPulse) {
      _driftController = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 9),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncController();
  }

  @override
  void didUpdateWidget(covariant AmbientBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ambientPulse && _driftController == null) {
      _driftController = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 9),
      );
    }
    _syncController();
  }

  void _syncController() {
    final controller = _driftController;
    if (controller == null) {
      return;
    }
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (widget.ambientPulse && !reduceMotion) {
      if (!controller.isAnimating) {
        controller.repeat();
      }
    } else {
      controller.stop();
    }
  }

  @override
  void dispose() {
    _driftController?.dispose();
    super.dispose();
  }

  Widget _buildMistLayers(double phase) {
    final tau = phase * math.pi * 2;
    final dx = math.sin(tau) * 0.18;
    final dy = math.cos(tau) * 0.14;
    final breath = 1.0 + math.sin(tau) * 0.12;

    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFF0A0C0E)),
        if (widget.topLeftMist)
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(-0.78 + dx, -0.82 + dy),
                  radius: 1.02 * breath,
                  colors: const [
                    Color(0x1400E5A0),
                    Color(0x0813201C),
                    Color(0x000A0C0E),
                  ],
                  stops: const [0.0, 0.46, 1.0],
                ),
              ),
            ),
          ),
        if (widget.topRightMist)
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.92 - dx, -0.85 + dy),
                  radius: 0.92 * breath,
                  colors: const [
                    Color(0x1500E5A0),
                    Color(0x0813201C),
                    Color(0x000A0C0E),
                  ],
                  stops: const [0.0, 0.46, 1.0],
                ),
              ),
            ),
          ),
        if (widget.timerCenterGlow)
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(dx * 0.75, 0.02 - dy * 0.75),
                  radius: 0.88 * breath,
                  colors: const [
                    Color(0x1200E5A0),
                    Color(0x07121E1A),
                    Color(0x000A0C0E),
                  ],
                  stops: const [0.0, 0.48, 1.0],
                ),
              ),
            ),
          ),
        if (widget.bottomCoralMist)
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(-0.65 - dx, 0.92 - dy * 0.65),
                  radius: 0.76 * (2.0 - breath),
                  colors: const [
                    Color(0x2FFF4D6A),
                    Color(0x112B141A),
                    Color(0x000A0C0E),
                  ],
                  stops: const [0.0, 0.48, 1.0],
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _driftController;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (controller != null && widget.ambientPulse && !reduceMotion)
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: controller,
              builder: (context, _) => _buildMistLayers(controller.value),
            ),
          )
        else
          _buildMistLayers(0.0),
        widget.child,
      ],
    );
  }
}

/// Static refined electric-mint rim ring around an avatar.
class AvatarHaloRing extends StatelessWidget {
  final Widget child;
  final double padding;

  const AvatarHaloRing({
    super.key,
    required this.child,
    this.padding = 2.5,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xB88CE6CC),
            Color(0xD900C98E),
            Color(0x88009966),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withValues(alpha: 0.16),
            blurRadius: 12,
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Frosted, beveled glass CTA button with a crisp tactile micro-press dip.
class GlassActionButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final GlassTone tone;
  final double height;
  final double borderRadius;
  final bool expand;
  final bool emphasized;
  final Color? inkColor;
  final String? semanticsLabel;

  const GlassActionButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.tone = GlassTone.mint,
    this.height = 50,
    this.borderRadius = 14,
    this.expand = true,
    this.emphasized = true,
    this.inkColor,
    this.semanticsLabel,
  });

  @override
  State<GlassActionButton> createState() => _GlassActionButtonState();
}

class _GlassActionButtonState extends State<GlassActionButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) {
      setState(() => _pressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final inkColor = !enabled
        ? AppTheme.textMuted
        : (widget.inkColor ??
            switch (widget.tone) {
              GlassTone.mint => AppTheme.primary,
              GlassTone.coral => AppTheme.duel,
              GlassTone.amber => AppTheme.streak,
              GlassTone.neutral => widget.emphasized
                  ? AppTheme.textPrimary
                  : AppTheme.textMuted,
            });

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticsLabel,
      child: AnimatedScale(
        scale: reduceMotion ? 1.0 : (_pressed && enabled ? 0.96 : 1.0),
        duration: Duration(milliseconds: _pressed ? 65 : 130),
        curve: AppTheme.motionSnap,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: InkWell(
            onTap: widget.onPressed,
            onTapDown: enabled ? (_) => _setPressed(true) : null,
            onTapUp: enabled ? (_) => _setPressed(false) : null,
            onTapCancel: enabled ? () => _setPressed(false) : null,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            child: GlassPanel(
              borderRadius: widget.borderRadius,
              tone: enabled ? widget.tone : GlassTone.neutral,
              emphasized: enabled && widget.emphasized,
              topBottomGlow: enabled &&
                  widget.emphasized &&
                  widget.tone == GlassTone.mint,
              blur: true,
              height: widget.height,
              width: widget.expand ? double.infinity : null,
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.space16),
              child: DefaultTextStyle.merge(
                style: AppTheme.bodyStyle.copyWith(
                  color: inkColor,
                  fontSize: 15,
                  letterSpacing: 0.2,
                  height: 1.0,
                ),
                child: Center(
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
    );
  }
}
