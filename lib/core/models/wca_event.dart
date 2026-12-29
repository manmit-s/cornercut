/// Visual grouping in the event picker sheet.
enum WcaEventGroup {
  core,
  side,
  bigAndBlind,
}

/// Official WCA ranking format used for hero stat emphasis.
enum WcaRankFormat {
  ao5,
  mo3,
}

/// Scramble layout tier controlling adaptive banner height and net sizing.
enum ScrambleLayoutTier {
  compact,
  medium,
  extraLong,
}

/// Official WCA puzzle catalog with exact WCA IDs and TNoodle registry keys.
enum WcaEvent {
  three33(
    id: '333',
    label: '3×3',
    shortLabel: '3×3',
    tnoodleKey: 'THREE',
    group: WcaEventGroup.core,
    rankFormat: WcaRankFormat.ao5,
    layoutTier: ScrambleLayoutTier.compact,
    isPrimary: true,
    uses3x3Net: true,
    queueSize: 3,
  ),
  two22(
    id: '222',
    label: '2×2',
    shortLabel: '2×2',
    tnoodleKey: 'TWO',
    group: WcaEventGroup.core,
    rankFormat: WcaRankFormat.ao5,
    layoutTier: ScrambleLayoutTier.compact,
    isPrimary: true,
    uses3x3Net: false,
    queueSize: 3,
  ),
  four44(
    id: '444',
    label: '4×4',
    shortLabel: '4×4',
    tnoodleKey: 'FOUR',
    group: WcaEventGroup.core,
    rankFormat: WcaRankFormat.ao5,
    layoutTier: ScrambleLayoutTier.medium,
    isPrimary: true,
    uses3x3Net: false,
    queueSize: 2,
  ),
  five55(
    id: '555',
    label: '5×5',
    shortLabel: '5×5',
    tnoodleKey: 'FIVE',
    group: WcaEventGroup.core,
    rankFormat: WcaRankFormat.ao5,
    layoutTier: ScrambleLayoutTier.medium,
    isPrimary: true,
    uses3x3Net: false,
    queueSize: 1,
  ),
  threeOh(
    id: '333oh',
    label: '3×3 OH',
    shortLabel: 'OH',
    tnoodleKey: 'THREE',
    group: WcaEventGroup.core,
    rankFormat: WcaRankFormat.ao5,
    layoutTier: ScrambleLayoutTier.compact,
    isPrimary: true,
    uses3x3Net: true,
    queueSize: 3,
  ),
  pyram(
    id: 'pyram',
    label: 'Pyraminx',
    shortLabel: 'Pyra',
    tnoodleKey: 'PYRA',
    group: WcaEventGroup.side,
    rankFormat: WcaRankFormat.ao5,
    layoutTier: ScrambleLayoutTier.compact,
    isPrimary: true,
    uses3x3Net: false,
    queueSize: 3,
  ),
  skewb(
    id: 'skewb',
    label: 'Skewb',
    shortLabel: 'Skewb',
    tnoodleKey: 'SKEWB',
    group: WcaEventGroup.side,
    rankFormat: WcaRankFormat.ao5,
    layoutTier: ScrambleLayoutTier.compact,
    isPrimary: true,
    uses3x3Net: false,
    queueSize: 3,
  ),
  minx(
    id: 'minx',
    label: 'Megaminx',
    shortLabel: 'Mega',
    tnoodleKey: 'MEGA',
    group: WcaEventGroup.side,
    rankFormat: WcaRankFormat.ao5,
    layoutTier: ScrambleLayoutTier.extraLong,
    isPrimary: true,
    uses3x3Net: false,
    queueSize: 2,
  ),
  sq1(
    id: 'sq1',
    label: 'Square-1',
    shortLabel: 'Sq-1',
    tnoodleKey: 'SQ1',
    group: WcaEventGroup.side,
    rankFormat: WcaRankFormat.ao5,
    layoutTier: ScrambleLayoutTier.medium,
    isPrimary: true,
    uses3x3Net: false,
    queueSize: 2,
  ),
  clock(
    id: 'clock',
    label: 'Clock',
    shortLabel: 'Clock',
    tnoodleKey: 'CLOCK',
    group: WcaEventGroup.side,
    rankFormat: WcaRankFormat.ao5,
    layoutTier: ScrambleLayoutTier.medium,
    isPrimary: true,
    uses3x3Net: false,
    queueSize: 2,
  ),
  six66(
    id: '666',
    label: '6×6',
    shortLabel: '6×6',
    tnoodleKey: 'SIX',
    group: WcaEventGroup.bigAndBlind,
    rankFormat: WcaRankFormat.mo3,
    layoutTier: ScrambleLayoutTier.extraLong,
    isPrimary: true,
    uses3x3Net: false,
    queueSize: 1,
  ),
  seven77(
    id: '777',
    label: '7×7',
    shortLabel: '7×7',
    tnoodleKey: 'SEVEN',
    group: WcaEventGroup.bigAndBlind,
    rankFormat: WcaRankFormat.mo3,
    layoutTier: ScrambleLayoutTier.extraLong,
    isPrimary: true,
    uses3x3Net: false,
    queueSize: 1,
  ),
  threeBf(
    id: '333bf',
    label: '3BLD',
    shortLabel: '3BLD',
    tnoodleKey: 'THREE_NI',
    group: WcaEventGroup.bigAndBlind,
    rankFormat: WcaRankFormat.mo3,
    layoutTier: ScrambleLayoutTier.compact,
    isPrimary: true,
    uses3x3Net: true,
    queueSize: 3,
  ),
  fourBf(
    id: '444bf',
    label: '4BLD',
    shortLabel: '4BLD',
    tnoodleKey: 'FOUR_NI',
    group: WcaEventGroup.bigAndBlind,
    rankFormat: WcaRankFormat.mo3,
    layoutTier: ScrambleLayoutTier.medium,
    isPrimary: false,
    uses3x3Net: false,
    queueSize: 1,
  ),
  fiveBf(
    id: '555bf',
    label: '5BLD',
    shortLabel: '5BLD',
    tnoodleKey: 'FIVE_NI',
    group: WcaEventGroup.bigAndBlind,
    rankFormat: WcaRankFormat.mo3,
    layoutTier: ScrambleLayoutTier.medium,
    isPrimary: false,
    uses3x3Net: false,
    queueSize: 1,
  ),
  threeFm(
    id: '333fm',
    label: 'FMC',
    shortLabel: 'FMC',
    tnoodleKey: 'THREE_FM',
    group: WcaEventGroup.bigAndBlind,
    rankFormat: WcaRankFormat.mo3,
    layoutTier: ScrambleLayoutTier.compact,
    isPrimary: false,
    uses3x3Net: true,
    queueSize: 2,
  );

  final String id;
  final String label;
  final String shortLabel;
  final String tnoodleKey;
  final WcaEventGroup group;
  final WcaRankFormat rankFormat;
  final ScrambleLayoutTier layoutTier;
  final bool isPrimary;
  final bool uses3x3Net;
  final int queueSize;

  const WcaEvent({
    required this.id,
    required this.label,
    required this.shortLabel,
    required this.tnoodleKey,
    required this.group,
    required this.rankFormat,
    required this.layoutTier,
    required this.isPrimary,
    required this.uses3x3Net,
    required this.queueSize,
  });

  /// Resolves an event by exact WCA ID, defaulting safely to [WcaEvent.three33].
  static WcaEvent fromId(String? id) {
    if (id == null) {
      return WcaEvent.three33;
    }
    for (final event in WcaEvent.values) {
      if (event.id == id) {
        return event;
      }
    }
    return WcaEvent.three33;
  }

  /// Primary 13 events shown by default in the picker sheet.
  static List<WcaEvent> get primaryEvents =>
      values.where((e) => e.isPrimary).toList(growable: false);

  /// Secondary blind / FMC events tucked behind "More events".
  static List<WcaEvent> get extraEvents =>
      values.where((e) => !e.isPrimary).toList(growable: false);

  /// Events belonging to [group], filtered optionally to primary events only.
  static List<WcaEvent> byGroup(
    WcaEventGroup group, {
    bool includeExtra = false,
  }) {
    return values
        .where((e) => e.group == group && (includeExtra || e.isPrimary))
        .toList(growable: false);
  }
}

/// Formats a TNoodle scramble cleanly for display according to [event].
///
/// - **Megaminx:** breaks after every `U` / `U'` row terminator into 7 crisp
///   WCA lines (`R++ D-- ... U'`).
/// - **Other events:** normalizes redundant whitespace while preserving single
///   spaces between move tokens.
String formatScrambleForEvent(WcaEvent event, String scramble) {
  final normalized = scramble.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (normalized.isEmpty) {
    return '';
  }

  if (event == WcaEvent.minx) {
    final tokens = normalized.split(' ');
    final lines = <String>[];
    final current = <String>[];
    for (final token in tokens) {
      current.add(token);
      if (token == 'U' || token == "U'") {
        lines.add(current.join(' '));
        current.clear();
      }
    }
    if (current.isNotEmpty) {
      lines.add(current.join(' '));
    }
    return lines.join('\n');
  }

  return normalized;
}
