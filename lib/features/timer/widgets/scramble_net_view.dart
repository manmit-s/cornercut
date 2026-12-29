import 'package:cornercut/core/models/wca_event.dart';
import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/features/timer/widgets/scramble_net.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Unified scramble diagram widget across all official WCA events.
///
/// - For 3×3-family puzzles (`333`, `333oh`, `333bf`, `333fm`), renders the
///   animated pure-Dart [ScrambleNet] with its diagonal per-sticker flip wave.
/// - For all other puzzles (`222`, `444`–`777`, `pyram`, `skewb`, `minx`, `sq1`,
///   `clock`, `444bf`, `555bf`), renders TNoodle's official WCA SVG diagram XML
///   when available, falling back cleanly to a minimal placeholder card.
class ScrambleNetView extends StatelessWidget {
  final WcaEvent event;
  final String scramble;
  final String? svg;
  final double height;
  final double? width;

  const ScrambleNetView({
    super.key,
    required this.event,
    required this.scramble,
    this.svg,
    this.height = 84,
    this.width,
  });

  /// Natural width-to-height ratio per puzzle family for crisp non-clipped layout.
  static double aspectRatioFor(WcaEvent event) {
    return switch (event) {
      WcaEvent.minx => 1.72,
      WcaEvent.clock => 1.85,
      WcaEvent.sq1 => 1.48,
      WcaEvent.pyram => 1.45,
      WcaEvent.skewb => 1.38,
      _ => 1.38,
    };
  }

  @override
  Widget build(BuildContext context) {
    if (event.uses3x3Net) {
      return ScrambleNet(
        scramble: scramble,
        height: height,
      );
    }

    final resolvedWidth = width ?? (height * aspectRatioFor(event));
    final xml = svg;
    if (xml != null && xml.trim().isNotEmpty) {
      return Semantics(
        label: '${event.label} scramble diagram',
        child: SizedBox(
          width: resolvedWidth,
          height: height,
          child: SvgPicture.string(
            xml,
            fit: BoxFit.contain,
            placeholderBuilder: (_) => _FallbackPuzzleBadge(
              event: event,
              width: resolvedWidth,
              height: height,
            ),
          ),
        ),
      );
    }

    return _FallbackPuzzleBadge(
      event: event,
      width: resolvedWidth,
      height: height,
    );
  }
}

class _FallbackPuzzleBadge extends StatelessWidget {
  final WcaEvent event;
  final double width;
  final double height;

  const _FallbackPuzzleBadge({
    required this.event,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${event.label} scramble preview',
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0x55161D20),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: AppTheme.borderStrong.withValues(alpha: 0.7),
            width: 1,
          ),
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Text(
                event.shortLabel,
                style: AppTheme.monoDeltaStyle.copyWith(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
