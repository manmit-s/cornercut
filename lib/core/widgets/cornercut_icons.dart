import 'dart:math' as math;

import 'package:cornercut/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Bespoke geometric duotone / monoline icon set for CornerCut.
///
/// All glyphs are authored on a 24×24 coordinate grid with consistent stroke
/// weight (`~1.65`), rounded-crisp joins, and subtle duotone depth fills.
enum CornerCutIconType {
  history,
  bests,
  duels,
  bolt,
  edit,
  refresh,
  copy,
  close,
  expand,
  delete,
  comment,
  commentFilled,
  info,
  warning,
  calendar,
  globe,
  link,
  arrowBack,
  checklist,
  selectAll,
  deselect,
  clock,
  speed,
  gridView,
  listView,
  timer,
  search,
  check,
  chevronDown,
  importData,
  exportData,
  fileCode,
  home,
  learn,
  stats,
  bell,
  share,
}

/// Renders a crisp, resolution-independent [CornerCutIconType] glyph.
class CornerCutIcon extends StatelessWidget {
  final CornerCutIconType type;
  final double size;
  final Color? color;

  const CornerCutIcon(
    this.type, {
    super.key,
    this.size = 20,
    this.color,
  });

  Color _defaultColor() => switch (type) {
        CornerCutIconType.bests => AppTheme.primary,
        CornerCutIconType.duels => AppTheme.duel,
        CornerCutIconType.warning => AppTheme.inspection,
        CornerCutIconType.delete => AppTheme.duel,
        CornerCutIconType.bolt => AppTheme.primary,
        _ => AppTheme.textPrimary,
      };

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ?? _defaultColor();
    return CustomPaint(
      size: Size.square(size),
      painter: _CornerCutIconPainter(
        type: type,
        color: resolvedColor,
      ),
    );
  }
}

class _CornerCutIconPainter extends CustomPainter {
  final CornerCutIconType type;
  final Color color;

  const _CornerCutIconPainter({
    required this.type,
    required this.color,
  });

  Paint _stroke({double width = 1.65, double alpha = 1.0}) => Paint()
    ..color = color.withValues(alpha: alpha)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Paint _fill({double alpha = 1.0}) => Paint()
    ..color = color.withValues(alpha: alpha)
    ..style = PaintingStyle.fill;

  @override
  void paint(Canvas canvas, Size size) {
    switch (type) {
      case CornerCutIconType.duels:
        _paintDuels(canvas, size);
        return;
      default:
        break;
    }

    canvas.save();
    canvas.scale(size.width / 24.0, size.height / 24.0);

    switch (type) {
      case CornerCutIconType.history:
        _paintHistory(canvas);
      case CornerCutIconType.bests:
        _paintBests(canvas);
      case CornerCutIconType.duels:
        break;
      case CornerCutIconType.bolt:
        _paintBolt(canvas);
      case CornerCutIconType.edit:
        _paintEdit(canvas);
      case CornerCutIconType.refresh:
        _paintRefresh(canvas);
      case CornerCutIconType.copy:
        _paintCopy(canvas);
      case CornerCutIconType.close:
        _paintClose(canvas);
      case CornerCutIconType.expand:
        _paintExpand(canvas);
      case CornerCutIconType.delete:
        _paintDelete(canvas);
      case CornerCutIconType.comment:
        _paintComment(canvas, filled: false);
      case CornerCutIconType.commentFilled:
        _paintComment(canvas, filled: true);
      case CornerCutIconType.info:
        _paintInfo(canvas);
      case CornerCutIconType.warning:
        _paintWarning(canvas);
      case CornerCutIconType.calendar:
        _paintCalendar(canvas);
      case CornerCutIconType.globe:
        _paintGlobe(canvas);
      case CornerCutIconType.link:
        _paintLink(canvas);
      case CornerCutIconType.arrowBack:
        _paintArrowBack(canvas);
      case CornerCutIconType.checklist:
        _paintChecklist(canvas);
      case CornerCutIconType.selectAll:
        _paintSelectAll(canvas);
      case CornerCutIconType.deselect:
        _paintDeselect(canvas);
      case CornerCutIconType.clock:
        _paintClock(canvas);
      case CornerCutIconType.speed:
        _paintSpeed(canvas);
      case CornerCutIconType.gridView:
        _paintGridView(canvas);
      case CornerCutIconType.listView:
        _paintListView(canvas);
      case CornerCutIconType.timer:
        _paintTimer(canvas);
      case CornerCutIconType.search:
        _paintSearch(canvas);
      case CornerCutIconType.check:
        _paintCheck(canvas);
      case CornerCutIconType.chevronDown:
        _paintChevronDown(canvas);
      case CornerCutIconType.importData:
        _paintImportData(canvas);
      case CornerCutIconType.exportData:
        _paintExportData(canvas);
      case CornerCutIconType.fileCode:
        _paintFileCode(canvas);
      case CornerCutIconType.home:
        _paintHome(canvas);
      case CornerCutIconType.learn:
        _paintLearn(canvas);
      case CornerCutIconType.stats:
        _paintStats(canvas);
      case CornerCutIconType.bell:
        _paintBell(canvas);
      case CornerCutIconType.share:
        _paintShare(canvas);
    }

    canvas.restore();
  }

  void _paintChevronDown(Canvas canvas) {
    final path = Path()
      ..moveTo(6.5, 9.5)
      ..lineTo(12.0, 15.0)
      ..lineTo(17.5, 9.5);
    canvas.drawPath(path, _stroke(width: 1.9));
  }

  void _paintHistory(Canvas canvas) {
    final backEdge = Path()
      ..moveTo(7.4, 5.8)
      ..lineTo(7.4, 4.8)
      ..quadraticBezierTo(7.4, 2.8, 9.4, 2.8)
      ..lineTo(19.2, 2.8)
      ..quadraticBezierTo(21.2, 2.8, 21.2, 4.8)
      ..lineTo(21.2, 14.6)
      ..quadraticBezierTo(21.2, 16.6, 19.2, 16.6)
      ..lineTo(17.8, 16.6);
    canvas.drawPath(backEdge, _stroke(width: 1.45, alpha: 0.45));

    final frontCard =
        RRect.fromLTRBR(2.8, 6.2, 17.6, 21.2, const Radius.circular(3.0));
    canvas.drawRRect(frontCard, _fill(alpha: 0.1));
    canvas.drawRRect(frontCard, _stroke(width: 1.65));

    canvas.drawCircle(const Offset(6.2, 10.6), 1.05, _fill());
    canvas.drawLine(
      const Offset(8.9, 10.6),
      const Offset(14.3, 10.6),
      _stroke(width: 1.55),
    );

    canvas.drawCircle(const Offset(6.2, 13.8), 0.95, _fill(alpha: 0.68));
    canvas.drawLine(
      const Offset(8.9, 13.8),
      const Offset(13.0, 13.8),
      _stroke(width: 1.45, alpha: 0.68),
    );

    canvas.drawCircle(const Offset(6.2, 17.0), 0.9, _fill(alpha: 0.45));
    canvas.drawLine(
      const Offset(8.9, 17.0),
      const Offset(11.6, 17.0),
      _stroke(width: 1.45, alpha: 0.45),
    );
  }

  void _paintBests(Canvas canvas) {
    final handlePaint = _stroke(width: 1.45, alpha: 0.78);
    final leftHandle = Path()
      ..moveTo(6.9, 6.2)
      ..lineTo(4.6, 6.2)
      ..quadraticBezierTo(3.6, 6.2, 3.8, 7.6)
      ..quadraticBezierTo(4.1, 10.6, 7.6, 11.1);
    final rightHandle = Path()
      ..moveTo(17.1, 6.2)
      ..lineTo(19.4, 6.2)
      ..quadraticBezierTo(20.4, 6.2, 20.2, 7.6)
      ..quadraticBezierTo(19.9, 10.6, 16.4, 11.1);
    canvas.drawPath(leftHandle, handlePaint);
    canvas.drawPath(rightHandle, handlePaint);

    final cup = Path()
      ..moveTo(6.6, 3.8)
      ..lineTo(17.4, 3.8)
      ..lineTo(16.6, 10.4)
      ..quadraticBezierTo(16.1, 14.3, 12.0, 14.6)
      ..quadraticBezierTo(7.9, 14.3, 7.4, 10.4)
      ..close();
    canvas.drawPath(cup, _fill(alpha: 0.18));
    canvas.drawPath(cup, _stroke(width: 1.65));

    final gleam = Path()
      ..moveTo(12.0, 6.7)
      ..lineTo(13.5, 8.7)
      ..lineTo(12.0, 10.7)
      ..lineTo(10.5, 8.7)
      ..close();
    canvas.drawPath(gleam, _fill());

    canvas.drawLine(
      const Offset(12.0, 14.6),
      const Offset(12.0, 17.8),
      _stroke(width: 1.65),
    );

    final base = Path()
      ..moveTo(8.9, 17.8)
      ..lineTo(15.1, 17.8)
      ..lineTo(16.2, 20.4)
      ..lineTo(7.8, 20.4)
      ..close();
    canvas.drawPath(base, _fill(alpha: 0.24));
    canvas.drawPath(base, _stroke(width: 1.65));
  }

  void _paintDuels(Canvas canvas, Size size) {
    void drawBlade({
      required double angleRadians,
      required double fillAlpha,
      required double strokeAlpha,
      required bool knockOutUnder,
    }) {
      canvas.save();
      canvas.translate(12.0, 12.0);
      canvas.rotate(angleRadians);

      final blade = Path()
        ..moveTo(0.0, -9.8)
        ..lineTo(2.05, -6.5)
        ..lineTo(1.55, 4.1)
        ..lineTo(-1.55, 4.1)
        ..lineTo(-2.05, -6.5)
        ..close();

      if (knockOutUnder) {
        canvas.drawPath(
          blade,
          Paint()
            ..blendMode = BlendMode.clear
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.9
            ..strokeJoin = StrokeJoin.round,
        );
        canvas.drawPath(blade, Paint()..blendMode = BlendMode.clear);
      }

      canvas.drawPath(blade, _fill(alpha: fillAlpha));
      canvas.drawPath(blade, _stroke(width: 1.45, alpha: strokeAlpha));

      canvas.drawLine(
        const Offset(0.0, -5.8),
        const Offset(0.0, 3.2),
        _stroke(width: 1.0, alpha: strokeAlpha * 0.45),
      );
      canvas.drawLine(
        const Offset(-3.9, 4.3),
        const Offset(3.9, 4.3),
        _stroke(width: 1.85, alpha: strokeAlpha),
      );
      canvas.drawLine(
        const Offset(0.0, 4.8),
        const Offset(0.0, 8.2),
        _stroke(width: 1.9, alpha: strokeAlpha),
      );

      final pommel = Path()
        ..moveTo(0.0, 7.8)
        ..lineTo(1.5, 9.2)
        ..lineTo(0.0, 10.6)
        ..lineTo(-1.5, 9.2)
        ..close();
      canvas.drawPath(pommel, _fill(alpha: strokeAlpha));

      canvas.restore();
    }

    canvas.saveLayer(Offset.zero & size, Paint());
    canvas.scale(size.width / 24.0, size.height / 24.0);

    const angle = math.pi / 4;
    drawBlade(
      angleRadians: -angle,
      fillAlpha: 0.14,
      strokeAlpha: 0.74,
      knockOutUnder: false,
    );
    drawBlade(
      angleRadians: angle,
      fillAlpha: 0.28,
      strokeAlpha: 1.0,
      knockOutUnder: true,
    );

    canvas.restore();
  }

  void _paintBolt(Canvas canvas) {
    final bolt = Path()
      ..moveTo(13.2, 2.8)
      ..lineTo(5.6, 13.0)
      ..lineTo(11.6, 13.0)
      ..lineTo(10.8, 21.2)
      ..lineTo(18.4, 11.0)
      ..lineTo(12.4, 11.0)
      ..close();
    canvas.drawPath(bolt, _fill(alpha: 0.2));
    canvas.drawPath(bolt, _stroke(width: 1.65));
  }

  void _paintEdit(Canvas canvas) {
    // Baseline
    canvas.drawLine(
      const Offset(4.0, 20.0),
      const Offset(20.0, 20.0),
      _stroke(width: 1.5, alpha: 0.45),
    );
    // Sharp angled stylus
    final pen = Path()
      ..moveTo(14.6, 4.4)
      ..lineTo(18.6, 8.4)
      ..lineTo(9.0, 18.0)
      ..lineTo(4.6, 18.6)
      ..lineTo(5.2, 14.2)
      ..close();
    canvas.drawPath(pen, _fill(alpha: 0.16));
    canvas.drawPath(pen, _stroke(width: 1.65));
    // Collar band near tip
    canvas.drawLine(
      const Offset(12.5, 6.5),
      const Offset(16.5, 10.5),
      _stroke(width: 1.45, alpha: 0.75),
    );
  }

  void _paintRefresh(Canvas canvas) {
    final rect = Rect.fromCircle(center: const Offset(12.0, 12.0), radius: 7.4);
    canvas.drawArc(
      rect,
      -math.pi * 0.15,
      math.pi * 1.68,
      false,
      _stroke(width: 1.75),
    );
    // Subtle inner reference dot
    canvas.drawCircle(const Offset(12.0, 12.0), 1.4, _fill(alpha: 0.28));
    // Crisp arrow tip at upper right
    final arrow = Path()
      ..moveTo(14.2, 4.2)
      ..lineTo(19.0, 5.2)
      ..lineTo(18.1, 9.9);
    canvas.drawPath(arrow, _stroke(width: 1.75));
  }

  void _paintCopy(Canvas canvas) {
    final back =
        RRect.fromLTRBR(4.0, 4.0, 14.8, 15.8, const Radius.circular(2.6));
    canvas.drawRRect(back, _stroke(width: 1.45, alpha: 0.5));

    final front =
        RRect.fromLTRBR(9.2, 8.2, 20.0, 20.0, const Radius.circular(2.6));
    canvas.drawRRect(front, _fill(alpha: 0.16));
    canvas.drawRRect(front, _stroke(width: 1.65));
    canvas.drawLine(
      const Offset(12.2, 12.6),
      const Offset(17.0, 12.6),
      _stroke(width: 1.35, alpha: 0.65),
    );
    canvas.drawLine(
      const Offset(12.2, 15.6),
      const Offset(15.6, 15.6),
      _stroke(width: 1.35, alpha: 0.48),
    );
  }

  void _paintClose(Canvas canvas) {
    final p = _stroke(width: 1.9);
    canvas.drawLine(const Offset(6.2, 6.2), const Offset(17.8, 17.8), p);
    canvas.drawLine(const Offset(17.8, 6.2), const Offset(6.2, 17.8), p);
  }

  void _paintExpand(Canvas canvas) {
    final p = _stroke(width: 1.7);
    // Top-right corner
    final tr = Path()
      ..moveTo(14.0, 4.5)
      ..lineTo(19.5, 4.5)
      ..lineTo(19.5, 10.0);
    // Bottom-left corner
    final bl = Path()
      ..moveTo(10.0, 19.5)
      ..lineTo(4.5, 19.5)
      ..lineTo(4.5, 14.0);
    canvas.drawPath(tr, p);
    canvas.drawPath(bl, p);
    canvas.drawLine(const Offset(19.0, 5.0), const Offset(13.6, 10.4), p);
    canvas.drawLine(const Offset(5.0, 19.0), const Offset(10.4, 13.6), p);
  }

  void _paintDelete(Canvas canvas) {
    // Signature chamfered floating lid tilted slightly open for crisp character
    canvas.save();
    canvas.translate(12.0, 6.4);
    canvas.rotate(-0.14);
    canvas.drawLine(
      const Offset(-7.2, 0.0),
      const Offset(7.2, 0.0),
      _stroke(width: 1.7),
    );
    final cap = Path()
      ..moveTo(-2.6, 0.0)
      ..lineTo(-1.8, -2.5)
      ..lineTo(1.8, -2.5)
      ..lineTo(2.6, 0.0);
    canvas.drawPath(cap, _stroke(width: 1.55));
    canvas.restore();

    // Corner-cut octagonal vessel body
    final body = Path()
      ..moveTo(6.2, 8.6)
      ..lineTo(17.8, 8.6)
      ..lineTo(16.9, 17.8)
      ..lineTo(14.8, 20.2)
      ..lineTo(9.2, 20.2)
      ..lineTo(7.1, 17.8)
      ..close();
    canvas.drawPath(body, _fill(alpha: 0.16));
    canvas.drawPath(body, _stroke(width: 1.65));

    // Precision X-cut core mark inside the vessel
    canvas.drawLine(
      const Offset(9.8, 12.2),
      const Offset(14.2, 16.6),
      _stroke(width: 1.55, alpha: 0.88),
    );
    canvas.drawLine(
      const Offset(14.2, 12.2),
      const Offset(9.8, 16.6),
      _stroke(width: 1.55, alpha: 0.88),
    );
  }

  void _paintComment(Canvas canvas, {required bool filled}) {
    // Corner-cut chamfered note-tag with folded top-right dog-ear
    final card = Path()
      ..moveTo(6.4, 4.0)
      ..lineTo(15.2, 4.0)
      ..lineTo(19.6, 8.4)
      ..lineTo(19.6, 17.2)
      ..lineTo(17.2, 19.6)
      ..lineTo(6.4, 19.6)
      ..lineTo(4.4, 17.6)
      ..lineTo(4.4, 6.0)
      ..close();
    canvas.drawPath(card, _fill(alpha: filled ? 0.28 : 0.08));
    canvas.drawPath(card, _stroke(width: 1.65));

    // Folded corner crease
    final fold = Path()
      ..moveTo(15.0, 4.0)
      ..lineTo(15.0, 8.6)
      ..lineTo(19.6, 8.6);
    canvas.drawPath(fold, _stroke(width: 1.4, alpha: filled ? 0.95 : 0.72));

    // Technical annotation bars
    canvas.drawLine(
      const Offset(7.8, 11.4),
      const Offset(15.8, 11.4),
      _stroke(width: 1.5, alpha: filled ? 1.0 : 0.78),
    );
    canvas.drawLine(
      const Offset(7.8, 14.8),
      const Offset(13.0, 14.8),
      _stroke(width: 1.5, alpha: filled ? 0.92 : 0.56),
    );

    // Active note dot accent when a solve has a saved comment
    if (filled) {
      canvas.drawCircle(
        const Offset(15.8, 14.8),
        1.4,
        Paint()..color = color,
      );
    }
  }

  void _paintInfo(Canvas canvas) {
    final frame =
        RRect.fromLTRBR(3.6, 3.6, 20.4, 20.4, const Radius.circular(6.2));
    canvas.drawRRect(frame, _fill(alpha: 0.14));
    canvas.drawRRect(frame, _stroke(width: 1.65));
    canvas.drawCircle(const Offset(12.0, 8.2), 1.15, _fill());
    canvas.drawLine(
      const Offset(12.0, 11.4),
      const Offset(12.0, 16.4),
      _stroke(width: 1.85),
    );
  }

  void _paintWarning(Canvas canvas) {
    final tri = Path()
      ..moveTo(10.6, 4.5)
      ..quadraticBezierTo(12.0, 2.2, 13.4, 4.5)
      ..lineTo(20.6, 17.2)
      ..quadraticBezierTo(21.8, 19.4, 19.2, 19.4)
      ..lineTo(4.8, 19.4)
      ..quadraticBezierTo(2.2, 19.4, 3.4, 17.2)
      ..close();
    canvas.drawPath(tri, _fill(alpha: 0.18));
    canvas.drawPath(tri, _stroke(width: 1.65));
    canvas.drawLine(
      const Offset(12.0, 8.8),
      const Offset(12.0, 13.6),
      _stroke(width: 1.85),
    );
    canvas.drawCircle(const Offset(12.0, 16.4), 1.05, _fill());
  }

  void _paintCalendar(Canvas canvas) {
    final frame =
        RRect.fromLTRBR(3.4, 5.2, 20.6, 20.6, const Radius.circular(3.0));
    canvas.drawRRect(frame, _fill(alpha: 0.08));
    canvas.drawRRect(frame, _stroke(width: 1.65));

    // Top band
    final band = Path()
      ..moveTo(3.4, 9.6)
      ..lineTo(20.6, 9.6);
    canvas.drawPath(band, _stroke(width: 1.45, alpha: 0.72));

    // Twin ring pins
    canvas.drawLine(
      const Offset(8.2, 3.2),
      const Offset(8.2, 6.4),
      _stroke(width: 1.7),
    );
    canvas.drawLine(
      const Offset(15.8, 3.2),
      const Offset(15.8, 6.4),
      _stroke(width: 1.7),
    );

    // Subtle date grid + active dot
    canvas.drawCircle(const Offset(8.2, 13.4), 1.0, _fill(alpha: 0.4));
    canvas.drawCircle(const Offset(12.0, 13.4), 1.0, _fill(alpha: 0.4));
    canvas.drawCircle(const Offset(15.8, 13.4), 1.1, _fill());
    canvas.drawCircle(const Offset(8.2, 17.0), 1.0, _fill(alpha: 0.4));
    canvas.drawCircle(const Offset(12.0, 17.0), 1.0, _fill(alpha: 0.4));
  }

  void _paintGlobe(Canvas canvas) {
    const center = Offset(12.0, 12.0);
    canvas.drawCircle(center, 8.6, _fill(alpha: 0.1));
    canvas.drawCircle(center, 8.6, _stroke(width: 1.65));
    // Meridian oval
    canvas.drawOval(
      Rect.fromCenter(center: center, width: 8.2, height: 17.2),
      _stroke(width: 1.4, alpha: 0.78),
    );
    // Equator + latitude lines
    canvas.drawLine(
      const Offset(3.6, 12.0),
      const Offset(20.4, 12.0),
      _stroke(width: 1.4, alpha: 0.78),
    );
    canvas.drawLine(
      const Offset(5.2, 7.6),
      const Offset(18.8, 7.6),
      _stroke(width: 1.15, alpha: 0.45),
    );
    canvas.drawLine(
      const Offset(5.2, 16.4),
      const Offset(18.8, 16.4),
      _stroke(width: 1.15, alpha: 0.45),
    );
  }

  void _paintLink(Canvas canvas) {
    canvas.save();
    canvas.translate(12.0, 12.0);
    canvas.rotate(-math.pi / 4);

    // Left chain pill
    final left = RRect.fromLTRBR(-9.6, -3.5, 0.2, 3.5, const Radius.circular(3.5));
    canvas.drawRRect(left, _fill(alpha: 0.14));
    canvas.drawRRect(left, _stroke(width: 1.65));

    // Right chain pill
    final right = RRect.fromLTRBR(-0.2, -3.5, 9.6, 3.5, const Radius.circular(3.5));
    canvas.drawRRect(right, _fill(alpha: 0.14));
    canvas.drawRRect(right, _stroke(width: 1.65));

    // Clean center coupler bar
    canvas.drawLine(
      const Offset(-3.2, 0.0),
      const Offset(3.2, 0.0),
      _stroke(width: 1.8),
    );

    canvas.restore();
  }

  void _paintArrowBack(Canvas canvas) {
    final chevron = Path()
      ..moveTo(11.4, 6.2)
      ..lineTo(5.2, 12.0)
      ..lineTo(11.4, 17.8);
    canvas.drawPath(chevron, _stroke(width: 1.8));
    canvas.drawLine(
      const Offset(5.8, 12.0),
      const Offset(19.0, 12.0),
      _stroke(width: 1.8),
    );
  }

  void _paintChecklist(Canvas canvas) {
    // Row 1 check + bar
    final c1 = Path()
      ..moveTo(3.4, 7.6)
      ..lineTo(5.2, 9.4)
      ..lineTo(8.4, 5.8);
    canvas.drawPath(c1, _stroke(width: 1.65));
    canvas.drawLine(
      const Offset(11.2, 7.8),
      const Offset(20.6, 7.8),
      _stroke(width: 1.65),
    );

    // Row 2 check + bar
    final c2 = Path()
      ..moveTo(3.4, 15.6)
      ..lineTo(5.2, 17.4)
      ..lineTo(8.4, 13.8);
    canvas.drawPath(c2, _stroke(width: 1.65, alpha: 0.72));
    canvas.drawLine(
      const Offset(11.2, 15.8),
      const Offset(18.6, 15.8),
      _stroke(width: 1.65, alpha: 0.72),
    );
  }

  void _paintSelectAll(Canvas canvas) {
    final outer =
        RRect.fromLTRBR(3.2, 3.2, 20.8, 20.8, const Radius.circular(3.8));
    canvas.drawRRect(outer, _stroke(width: 1.5, alpha: 0.48));
    final inner =
        RRect.fromLTRBR(6.8, 6.8, 17.2, 17.2, const Radius.circular(2.4));
    canvas.drawRRect(inner, _fill(alpha: 0.24));
    canvas.drawRRect(inner, _stroke(width: 1.6));
    final tick = Path()
      ..moveTo(9.4, 12.1)
      ..lineTo(11.2, 14.0)
      ..lineTo(14.8, 10.1);
    canvas.drawPath(tick, _stroke(width: 1.6));
  }

  void _paintDeselect(Canvas canvas) {
    final outer =
        RRect.fromLTRBR(3.2, 3.2, 20.8, 20.8, const Radius.circular(3.8));
    canvas.drawRRect(outer, _fill(alpha: 0.14));
    canvas.drawRRect(outer, _stroke(width: 1.65));
    canvas.drawLine(
      const Offset(8.2, 12.0),
      const Offset(15.8, 12.0),
      _stroke(width: 1.9),
    );
  }

  void _paintClock(Canvas canvas) {
    const center = Offset(12.0, 12.0);
    canvas.drawCircle(center, 8.6, _fill(alpha: 0.1));
    canvas.drawCircle(center, 8.6, _stroke(width: 1.65));
    // Crisp 12/3/6/9 ticks
    final tick = _stroke(width: 1.2, alpha: 0.45);
    canvas.drawLine(const Offset(12.0, 5.2), const Offset(12.0, 6.4), tick);
    canvas.drawLine(const Offset(18.8, 12.0), const Offset(17.6, 12.0), tick);
    canvas.drawLine(const Offset(12.0, 18.8), const Offset(12.0, 17.6), tick);
    canvas.drawLine(const Offset(5.2, 12.0), const Offset(6.4, 12.0), tick);
    // Sharp hands
    canvas.drawLine(
      center,
      const Offset(12.0, 8.0),
      _stroke(width: 1.75),
    );
    canvas.drawLine(
      center,
      const Offset(15.2, 13.8),
      _stroke(width: 1.75),
    );
    canvas.drawCircle(center, 1.15, _fill());
  }

  void _paintSpeed(Canvas canvas) {
    final rect = Rect.fromCircle(center: const Offset(12.0, 13.6), radius: 8.2);
    // Back gauge arc
    canvas.drawArc(
      rect,
      math.pi * 0.85,
      math.pi * 1.3,
      false,
      _stroke(width: 1.65, alpha: 0.42),
    );
    // Active high-speed segment
    canvas.drawArc(
      rect,
      math.pi * 1.45,
      math.pi * 0.7,
      false,
      _stroke(width: 1.9),
    );
    // Sharp needle
    canvas.drawLine(
      const Offset(12.0, 13.8),
      const Offset(16.6, 9.2),
      _stroke(width: 1.85),
    );
    canvas.drawCircle(const Offset(12.0, 13.8), 1.8, _fill(alpha: 0.25));
    canvas.drawCircle(const Offset(12.0, 13.8), 1.2, _fill());
  }

  void _paintGridView(Canvas canvas) {
    final r1 = RRect.fromLTRBR(3.6, 3.6, 10.6, 10.6, const Radius.circular(2.2));
    final r2 = RRect.fromLTRBR(13.4, 3.6, 20.4, 10.6, const Radius.circular(2.2));
    final r3 = RRect.fromLTRBR(3.6, 13.4, 10.6, 20.4, const Radius.circular(2.2));
    final r4 = RRect.fromLTRBR(13.4, 13.4, 20.4, 20.4, const Radius.circular(2.2));
    final s = _stroke(width: 1.6);
    canvas.drawRRect(r1, _fill(alpha: 0.24));
    canvas.drawRRect(r1, s);
    canvas.drawRRect(r2, _fill(alpha: 0.08));
    canvas.drawRRect(r2, s);
    canvas.drawRRect(r3, _fill(alpha: 0.08));
    canvas.drawRRect(r3, s);
    canvas.drawRRect(r4, _fill(alpha: 0.16));
    canvas.drawRRect(r4, s);
  }

  void _paintListView(Canvas canvas) {
    final top =
        RRect.fromLTRBR(3.6, 4.4, 20.4, 10.6, const Radius.circular(2.2));
    final bottom =
        RRect.fromLTRBR(3.6, 13.4, 20.4, 19.6, const Radius.circular(2.2));
    canvas.drawRRect(top, _fill(alpha: 0.18));
    canvas.drawRRect(top, _stroke(width: 1.6));
    canvas.drawLine(
      const Offset(6.8, 7.5),
      const Offset(13.6, 7.5),
      _stroke(width: 1.45, alpha: 0.8),
    );
    canvas.drawRRect(bottom, _fill(alpha: 0.08));
    canvas.drawRRect(bottom, _stroke(width: 1.6, alpha: 0.82));
    canvas.drawLine(
      const Offset(6.8, 16.5),
      const Offset(12.2, 16.5),
      _stroke(width: 1.45, alpha: 0.55),
    );
  }

  void _paintTimer(Canvas canvas) {
    // Top crown button + stem
    canvas.drawLine(
      const Offset(9.4, 2.8),
      const Offset(14.6, 2.8),
      _stroke(width: 1.75),
    );
    canvas.drawLine(
      const Offset(12.0, 2.8),
      const Offset(12.0, 5.2),
      _stroke(width: 1.65),
    );
    // Side pusher tick
    canvas.drawLine(
      const Offset(18.0, 6.2),
      const Offset(19.6, 4.6),
      _stroke(width: 1.65),
    );

    const center = Offset(12.0, 13.2);
    canvas.drawCircle(center, 7.6, _fill(alpha: 0.1));
    canvas.drawCircle(center, 7.6, _stroke(width: 1.65));
    // Crisp swept sector arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: 5.0),
      -math.pi / 2,
      math.pi * 0.65,
      false,
      _stroke(width: 1.4, alpha: 0.45),
    );
    canvas.drawLine(
      center,
      const Offset(12.0, 8.8),
      _stroke(width: 1.75),
    );
    canvas.drawCircle(center, 1.15, _fill());
  }

  void _paintSearch(Canvas canvas) {
    const center = Offset(10.8, 10.8);
    canvas.drawCircle(center, 6.4, _fill(alpha: 0.1));
    canvas.drawCircle(center, 6.4, _stroke(width: 1.65));
    // Subtle inner lens glint
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: 3.9),
      math.pi * 1.12,
      math.pi * 0.45,
      false,
      _stroke(width: 1.25, alpha: 0.45),
    );
    canvas.drawLine(
      const Offset(15.6, 15.6),
      const Offset(19.8, 19.8),
      _stroke(width: 1.9),
    );
  }

  void _paintCheck(Canvas canvas) {
    final tick = Path()
      ..moveTo(5.0, 12.6)
      ..lineTo(9.8, 17.4)
      ..lineTo(19.0, 7.2);
    canvas.drawPath(tick, _stroke(width: 2.2));
  }

  void _paintImportData(Canvas canvas) {
    final tray = Path()
      ..moveTo(4.0, 14.5)
      ..lineTo(4.0, 17.8)
      ..quadraticBezierTo(4.0, 20.2, 6.4, 20.2)
      ..lineTo(17.6, 20.2)
      ..quadraticBezierTo(20.0, 20.2, 20.0, 17.8)
      ..lineTo(20.0, 14.5);
    canvas.drawPath(
      Path.from(tray)..lineTo(4.0, 14.5)..close(),
      _fill(alpha: 0.1),
    );
    canvas.drawPath(tray, _stroke(width: 1.65));
    canvas.drawLine(const Offset(12.0, 3.8), const Offset(12.0, 14.2), _stroke(width: 1.8));
    final head = Path()
      ..moveTo(7.8, 10.2)
      ..lineTo(12.0, 14.6)
      ..lineTo(16.2, 10.2);
    canvas.drawPath(head, _stroke(width: 1.8));
  }

  void _paintExportData(Canvas canvas) {
    final tray = Path()
      ..moveTo(4.0, 14.5)
      ..lineTo(4.0, 17.8)
      ..quadraticBezierTo(4.0, 20.2, 6.4, 20.2)
      ..lineTo(17.6, 20.2)
      ..quadraticBezierTo(20.0, 20.2, 20.0, 17.8)
      ..lineTo(20.0, 14.5);
    canvas.drawPath(
      Path.from(tray)..lineTo(4.0, 14.5)..close(),
      _fill(alpha: 0.1),
    );
    canvas.drawPath(tray, _stroke(width: 1.65));
    canvas.drawLine(const Offset(12.0, 14.4), const Offset(12.0, 4.0), _stroke(width: 1.8));
    final head = Path()
      ..moveTo(7.8, 8.0)
      ..lineTo(12.0, 3.6)
      ..lineTo(16.2, 8.0);
    canvas.drawPath(head, _stroke(width: 1.8));
  }

  void _paintFileCode(Canvas canvas) {
    final page = Path()
      ..moveTo(6.0, 3.2)
      ..lineTo(14.0, 3.2)
      ..lineTo(18.6, 7.8)
      ..lineTo(18.6, 18.8)
      ..quadraticBezierTo(18.6, 20.8, 16.6, 20.8)
      ..lineTo(6.0, 20.8)
      ..quadraticBezierTo(4.2, 20.8, 4.2, 18.8)
      ..lineTo(4.2, 5.2)
      ..quadraticBezierTo(4.2, 3.2, 6.0, 3.2)
      ..close();
    canvas.drawPath(page, _fill(alpha: 0.1));
    canvas.drawPath(page, _stroke(width: 1.6));
    final fold = Path()
      ..moveTo(13.8, 3.2)
      ..lineTo(13.8, 7.8)
      ..lineTo(18.6, 7.8);
    canvas.drawPath(fold, _stroke(width: 1.4, alpha: 0.6));
    final leftAngle = Path()
      ..moveTo(9.8, 11.4)
      ..lineTo(7.6, 13.8)
      ..lineTo(9.8, 16.2);
    final rightAngle = Path()
      ..moveTo(13.0, 11.4)
      ..lineTo(15.2, 13.8)
      ..lineTo(13.0, 16.2);
    canvas.drawPath(leftAngle, _stroke(width: 1.6));
    canvas.drawPath(rightAngle, _stroke(width: 1.6));
  }

  void _paintHome(Canvas canvas) {
    final house = Path()
      ..moveTo(4.0, 10.6)
      ..lineTo(12.0, 4.0)
      ..lineTo(20.0, 10.6)
      ..lineTo(20.0, 18.4)
      ..quadraticBezierTo(20.0, 20.2, 18.2, 20.2)
      ..lineTo(5.8, 20.2)
      ..quadraticBezierTo(4.0, 20.2, 4.0, 18.4)
      ..close();
    canvas.drawPath(house, _fill(alpha: 0.12));
    canvas.drawPath(house, _stroke(width: 1.65));
    final door = RRect.fromRectAndCorners(
      const Rect.fromLTWH(9.6, 13.6, 4.8, 6.6),
      topLeft: const Radius.circular(1.6),
      topRight: const Radius.circular(1.6),
    );
    canvas.drawRRect(door, _stroke(width: 1.5, alpha: 0.85));
  }

  void _paintLearn(Canvas canvas) {
    final mortarboard = Path()
      ..moveTo(12.0, 4.0)
      ..lineTo(21.2, 8.6)
      ..lineTo(12.0, 13.2)
      ..lineTo(2.8, 8.6)
      ..close();
    canvas.drawPath(mortarboard, _fill(alpha: 0.14));
    canvas.drawPath(mortarboard, _stroke(width: 1.65));

    final capBase = Path()
      ..moveTo(6.2, 11.5)
      ..lineTo(6.2, 16.3)
      ..quadraticBezierTo(8.6, 19.6, 12.0, 19.6)
      ..quadraticBezierTo(15.4, 19.6, 17.8, 16.3)
      ..lineTo(17.8, 11.5);
    canvas.drawPath(capBase, _stroke(width: 1.55, alpha: 0.85));

    canvas.drawLine(
      const Offset(21.2, 8.6),
      const Offset(21.2, 14.2),
      _stroke(width: 1.5, alpha: 0.85),
    );
    canvas.drawCircle(const Offset(21.2, 15.3), 1.15, _fill());
  }

  void _paintStats(Canvas canvas) {
    final leftBar = RRect.fromRectAndRadius(
      const Rect.fromLTWH(4.0, 13.0, 4.0, 7.2),
      const Radius.circular(1.4),
    );
    final midBar = RRect.fromRectAndRadius(
      const Rect.fromLTWH(10.0, 5.2, 4.0, 15.0),
      const Radius.circular(1.4),
    );
    final rightBar = RRect.fromRectAndRadius(
      const Rect.fromLTWH(16.0, 9.6, 4.0, 10.6),
      const Radius.circular(1.4),
    );
    canvas.drawRRect(leftBar, _fill(alpha: 0.14));
    canvas.drawRRect(midBar, _fill(alpha: 0.2));
    canvas.drawRRect(rightBar, _fill(alpha: 0.14));
    canvas.drawRRect(leftBar, _stroke(width: 1.6));
    canvas.drawRRect(midBar, _stroke(width: 1.65));
    canvas.drawRRect(rightBar, _stroke(width: 1.6));
  }

  void _paintBell(Canvas canvas) {
    final body = Path()
      ..moveTo(6.2, 16.4)
      ..lineTo(6.8, 10.6)
      ..cubicTo(6.8, 7.1, 9.1, 4.8, 12.0, 4.8)
      ..cubicTo(14.9, 4.8, 17.2, 7.1, 17.2, 10.6)
      ..lineTo(17.8, 16.4)
      ..lineTo(19.6, 17.6)
      ..lineTo(4.4, 17.6)
      ..close();
    canvas.drawPath(body, _fill(alpha: 0.14));
    canvas.drawPath(body, _stroke(width: 1.6));
    canvas.drawArc(
      const Rect.fromLTWH(9.7, 17.4, 4.6, 3.0),
      0.15,
      math.pi - 0.3,
      false,
      _stroke(width: 1.55, alpha: 0.9),
    );
    canvas.drawCircle(const Offset(12.0, 3.7), 1.0, _fill());
  }

  void _paintShare(Canvas canvas) {
    final lineTop = Offset(15.6, 6.7);
    final lineLeft = Offset(7.8, 11.2);
    final lineBot = Offset(15.6, 17.3);
    canvas.drawLine(
      const Offset(8.6, 10.7),
      lineTop,
      _stroke(width: 1.55, alpha: 0.85),
    );
    canvas.drawLine(
      const Offset(8.6, 13.3),
      lineBot,
      _stroke(width: 1.55, alpha: 0.85),
    );
    for (final center in [
      const Offset(17.5, 5.5),
      const Offset(6.2, 12.0),
      const Offset(17.5, 18.5),
    ]) {
      canvas.drawCircle(center, 2.5, _fill(alpha: 0.16));
      canvas.drawCircle(center, 2.5, _stroke(width: 1.55));
    }
    // Keep anchor reference subtle and tidy.
    assert(lineLeft.dx > 0);
  }

  @override
  bool shouldRepaint(covariant _CornerCutIconPainter oldDelegate) =>
      oldDelegate.type != type || oldDelegate.color != color;
}
