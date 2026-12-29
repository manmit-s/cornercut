import 'dart:math' as math;

import 'package:cornercut/core/models/wca_event.dart';
import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/widgets/cornercut_icons.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Compact frosted glass pill displaying the active [WcaEvent] and opening
/// [showEventPickerSheet] on tap.
class EventPickerPill extends ConsumerWidget {
  final VoidCallback? onBeforeOpen;
  final bool compact;
  final String? prefixLabel;

  const EventPickerPill({
    super.key,
    this.onBeforeOpen,
    this.compact = false,
    this.prefixLabel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeEventProvider);
    final prefix = prefixLabel;
    return Semantics(
      button: true,
      label: 'Select puzzle event: ${active.label}',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () {
            onBeforeOpen?.call();
            showEventPickerSheet(context);
          },
          child: GlassPanel(
            borderRadius: 999,
            tone: GlassTone.mint,
            emphasized: false,
            diagonalSheen: false,
            height: compact ? 34 : 36,
            padding: EdgeInsets.symmetric(
              horizontal: prefix != null ? 14 : (compact ? 11 : 13),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  PuzzleGlyph(
                    event: active,
                    size: compact ? 14 : 15,
                    color: AppTheme.primary,
                  ),
                  const SizedBox(width: 6),
                  if (prefix != null)
                    Text.rich(
                      TextSpan(
                        style: AppTheme.monoDeltaStyle.copyWith(
                          fontSize: compact ? 11.5 : 12,
                          height: 1.0,
                        ),
                        children: [
                          TextSpan(
                            text: prefix,
                            style: const TextStyle(color: AppTheme.textMuted),
                          ),
                          TextSpan(
                            text: active.shortLabel,
                            style:
                                const TextStyle(color: AppTheme.textPrimary),
                          ),
                        ],
                      ),
                      maxLines: 1,
                    )
                  else
                    Text(
                      active.shortLabel,
                      maxLines: 1,
                      style: AppTheme.monoDeltaStyle.copyWith(
                        fontSize: compact ? 11.5 : 12,
                        height: 1.0,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  const SizedBox(width: 4),
                  const CornerCutIcon(
                    CornerCutIconType.chevronDown,
                    size: 13,
                    color: AppTheme.primary,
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

/// Opens the unified frosted-glass WCA event picker bottom sheet.
///
/// When [onSelected] is omitted, updates [Settings.activeEvent].
Future<void> showEventPickerSheet(
  BuildContext context, {
  String title = 'SELECT EVENT',
  WcaEvent? selectedEvent,
  ValueChanged<WcaEvent>? onSelected,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0xBA06080A),
    isScrollControlled: true,
    builder: (_) => _EventPickerSheet(
      title: title,
      selectedEvent: selectedEvent,
      onSelected: onSelected,
    ),
  );
}

class _EventPickerSheet extends ConsumerStatefulWidget {
  final String title;
  final WcaEvent? selectedEvent;
  final ValueChanged<WcaEvent>? onSelected;

  const _EventPickerSheet({
    required this.title,
    this.selectedEvent,
    this.onSelected,
  });

  @override
  ConsumerState<_EventPickerSheet> createState() => _EventPickerSheetState();
}

class _EventPickerSheetState extends ConsumerState<_EventPickerSheet> {
  bool _showMore = false;

  @override
  void initState() {
    super.initState();
    // Auto-expand if the selected event lives inside the extra blind/FMC section.
    final WcaEvent active =
        widget.selectedEvent ?? ref.read(activeEventProvider);
    if (!active.isPrimary) {
      _showMore = true;
    }
  }

  Future<void> _select(WcaEvent event) async {
    final callback = widget.onSelected;
    if (callback != null) {
      callback(event);
    } else {
      await ref.read(settingsRepositoryProvider).setActiveEvent(event.id);
    }
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final WcaEvent active =
        widget.selectedEvent ?? ref.watch(activeEventProvider);
    final counts =
        ref.watch(eventCountsStreamProvider).value ?? const <String, int>{};
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppTheme.space12,
          AppTheme.space24,
          AppTheme.space12,
          AppTheme.space12 + bottomInset,
        ),
        child: GlassPanel(
          borderRadius: AppTheme.sheetRadius + 2,
          blur: true,
          mintBottomRim: true,
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.78,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag handle & header
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppTheme.screenPadding,
                  AppTheme.space12,
                  AppTheme.space12,
                  AppTheme.space8,
                ),
                child: Column(
                  children: [
                    Container(
                      width: 36,
                      height: 3.5,
                      decoration: BoxDecoration(
                        color: AppTheme.borderStrong,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(height: AppTheme.space12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.title,
                            style: AppTheme.sectionLabelStyle.copyWith(
                              fontSize: 12.5,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                        GlassIconButton(
                          icon: CornerCutIconType.close,
                          tooltip: 'Close',
                          visualSize: 34,
                          iconSize: 15,
                          color: AppTheme.textMuted,
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.space16,
                    0,
                    AppTheme.space16,
                    AppTheme.space16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _EventSection(
                        title: 'CORE',
                        events: WcaEvent.byGroup(WcaEventGroup.core),
                        active: active,
                        counts: counts,
                        onSelect: _select,
                      ),
                      const SizedBox(height: AppTheme.space16),
                      _EventSection(
                        title: 'WCA SIDE',
                        events: WcaEvent.byGroup(WcaEventGroup.side),
                        active: active,
                        counts: counts,
                        onSelect: _select,
                      ),
                      const SizedBox(height: AppTheme.space16),
                      _EventSection(
                        title: 'BIG & BLIND',
                        events: WcaEvent.byGroup(
                          WcaEventGroup.bigAndBlind,
                          includeExtra: _showMore,
                        ),
                        active: active,
                        counts: counts,
                        onSelect: _select,
                      ),
                      const SizedBox(height: AppTheme.space12),
                      Center(
                        child: TextButton.icon(
                          onPressed: () =>
                              setState(() => _showMore = !_showMore),
                          icon: CornerCutIcon(
                            _showMore
                                ? CornerCutIconType.chevronDown
                                : CornerCutIconType.expand,
                            size: 14,
                            color: AppTheme.textMuted,
                          ),
                          label: Text(
                            _showMore
                                ? 'Hide extra events'
                                : 'More events (4BLD, 5BLD, FMC)',
                            style: AppTheme.labelStyle.copyWith(
                              fontSize: 12,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EventSection extends StatelessWidget {
  final String title;
  final List<WcaEvent> events;
  final WcaEvent active;
  final Map<String, int> counts;
  final ValueChanged<WcaEvent> onSelect;

  const _EventSection({
    required this.title,
    required this.events,
    required this.active,
    required this.counts,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: AppTheme.sectionLabelStyle.copyWith(
              fontSize: 10.5,
              color: AppTheme.textTertiary,
            ),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final event in events)
              _EventTile(
                event: event,
                selected: event == active,
                solveCount: counts[event.id] ?? 0,
                onTap: () => onSelect(event),
              ),
          ],
        ),
      ],
    );
  }
}

class _EventTile extends StatelessWidget {
  final WcaEvent event;
  final bool selected;
  final int solveCount;
  final VoidCallback onTap;

  const _EventTile({
    required this.event,
    required this.selected,
    required this.solveCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;
    // Clean 3-column grid inside the sheet padding.
    final tileW = ((screenW - AppTheme.space12 * 2 - AppTheme.space16 * 2 - 16) / 3)
        .clamp(92.0, 140.0);

    return Semantics(
      button: true,
      selected: selected,
      label: '${event.label}, $solveCount solves',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: GlassPanel(
            borderRadius: 14,
            tone: selected ? GlassTone.mint : GlassTone.neutral,
            emphasized: selected,
            diagonalSheen: false,
            width: tileW,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PuzzleGlyph(
                  event: event,
                  size: 22,
                  color: selected ? AppTheme.primary : AppTheme.textPrimary,
                ),
                const SizedBox(height: 6),
                Text(
                  event.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTheme.bodyStyle.copyWith(
                    fontSize: 12,
                    color: selected ? AppTheme.primary : AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  solveCount > 0 ? '$solveCount' : '—',
                  style: AppTheme.monoDeltaStyle.copyWith(
                    fontSize: 10,
                    color: selected
                        ? AppTheme.primary.withValues(alpha: 0.85)
                        : AppTheme.textTertiary,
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

/// Minimal geometric vector icon distinguishing every official WCA puzzle.
class PuzzleGlyph extends StatelessWidget {
  final WcaEvent event;
  final double size;
  final Color color;

  const PuzzleGlyph({
    super.key,
    required this.event,
    this.size = 20,
    this.color = AppTheme.textPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _PuzzleGlyphPainter(event: event, color: color),
    );
  }
}

class _PuzzleGlyphPainter extends CustomPainter {
  final WcaEvent event;
  final Color color;

  const _PuzzleGlyphPainter({
    required this.event,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.save();
    canvas.scale(s, s);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color.withValues(alpha: 0.16)
      ..style = PaintingStyle.fill;

    switch (event) {
      case WcaEvent.two22:
        _drawGridSquare(canvas, 2, stroke, fill);
      case WcaEvent.three33:
      case WcaEvent.threeOh:
      case WcaEvent.threeFm:
        _drawGridSquare(canvas, 3, stroke, fill);
        if (event == WcaEvent.threeOh) {
          canvas.drawCircle(
            const Offset(19, 5),
            2.4,
            Paint()..color = color,
          );
        } else if (event == WcaEvent.threeFm) {
          canvas.drawLine(
            const Offset(4, 20),
            const Offset(20, 4),
            stroke..strokeWidth = 1.4,
          );
        }
      case WcaEvent.four44:
        _drawGridSquare(canvas, 4, stroke, fill);
      case WcaEvent.five55:
      case WcaEvent.six66:
      case WcaEvent.seven77:
        _drawGridSquare(canvas, 5, stroke, fill);
      case WcaEvent.pyram:
        final tri = Path()
          ..moveTo(12, 3.2)
          ..lineTo(20.6, 19.2)
          ..lineTo(3.4, 19.2)
          ..close();
        canvas.drawPath(tri, fill);
        canvas.drawPath(tri, stroke);
        canvas.drawLine(const Offset(7.7, 11.2), const Offset(16.3, 11.2), stroke);
        canvas.drawLine(const Offset(7.7, 11.2), const Offset(12, 19.2), stroke);
        canvas.drawLine(const Offset(16.3, 11.2), const Offset(12, 19.2), stroke);
      case WcaEvent.skewb:
        final box = RRect.fromRectAndRadius(
          const Rect.fromLTWH(4, 4, 16, 16),
          const Radius.circular(3),
        );
        canvas.drawRRect(box, fill);
        canvas.drawRRect(box, stroke);
        final diamond = Path()
          ..moveTo(12, 4)
          ..lineTo(20, 12)
          ..lineTo(12, 20)
          ..lineTo(4, 12)
          ..close();
        canvas.drawPath(diamond, stroke);
      case WcaEvent.minx:
        final pent = Path();
        for (int i = 0; i < 5; i++) {
          final a = -math.pi / 2 + i * (2 * math.pi / 5);
          final pt = Offset(12 + math.cos(a) * 8.6, 12.2 + math.sin(a) * 8.6);
          if (i == 0) {
            pent.moveTo(pt.dx, pt.dy);
          } else {
            pent.lineTo(pt.dx, pt.dy);
          }
        }
        pent.close();
        canvas.drawPath(pent, fill);
        canvas.drawPath(pent, stroke);
        final inner = Path();
        for (int i = 0; i < 5; i++) {
          final a = -math.pi / 2 + i * (2 * math.pi / 5);
          final pt = Offset(12 + math.cos(a) * 4.2, 12.2 + math.sin(a) * 4.2);
          if (i == 0) {
            inner.moveTo(pt.dx, pt.dy);
          } else {
            inner.lineTo(pt.dx, pt.dy);
          }
        }
        inner.close();
        canvas.drawPath(inner, stroke..strokeWidth = 1.3);
      case WcaEvent.sq1:
        final sq = RRect.fromRectAndRadius(
          const Rect.fromLTWH(4, 4, 16, 16),
          const Radius.circular(3),
        );
        canvas.drawRRect(sq, fill);
        canvas.drawRRect(sq, stroke);
        canvas.drawLine(const Offset(4, 10), const Offset(20, 10), stroke);
        canvas.drawLine(const Offset(4, 14), const Offset(20, 14), stroke);
        canvas.drawLine(const Offset(9.5, 4), const Offset(14.5, 10), stroke);
        canvas.drawLine(const Offset(14.5, 14), const Offset(9.5, 20), stroke);
      case WcaEvent.clock:
        canvas.drawCircle(const Offset(12, 12), 8.2, fill);
        canvas.drawCircle(const Offset(12, 12), 8.2, stroke);
        for (final pos in const [
          Offset(9, 9),
          Offset(15, 9),
          Offset(9, 15),
          Offset(15, 15),
        ]) {
          canvas.drawCircle(pos, 1.5, Paint()..color = color);
        }
      case WcaEvent.threeBf:
      case WcaEvent.fourBf:
      case WcaEvent.fiveBf:
        final eye = Path()
          ..moveTo(2.8, 12)
          ..quadraticBezierTo(12, 5.2, 21.2, 12)
          ..quadraticBezierTo(12, 18.8, 2.8, 12)
          ..close();
        canvas.drawPath(eye, fill);
        canvas.drawPath(eye, stroke);
        canvas.drawLine(const Offset(5, 19), const Offset(19, 5), stroke);
    }

    canvas.restore();
  }

  void _drawGridSquare(
    Canvas canvas,
    int n,
    Paint stroke,
    Paint fill,
  ) {
    const double start = 4.0;
    const double len = 16.0;
    final box = RRect.fromRectAndRadius(
      const Rect.fromLTWH(start, start, len, len),
      const Radius.circular(3),
    );
    canvas.drawRRect(box, fill);
    canvas.drawRRect(box, stroke);
    final step = len / n;
    final thin = Paint()
      ..color = color.withValues(alpha: n >= 4 ? 0.65 : 0.85)
      ..strokeWidth = n >= 5 ? 0.9 : 1.25;
    for (int i = 1; i < n; i++) {
      final p = start + step * i;
      canvas.drawLine(Offset(p, start), Offset(p, start + len), thin);
      canvas.drawLine(Offset(start, p), Offset(start + len, p), thin);
    }
  }

  @override
  bool shouldRepaint(covariant _PuzzleGlyphPainter oldDelegate) =>
      oldDelegate.event != event || oldDelegate.color != color;
}
