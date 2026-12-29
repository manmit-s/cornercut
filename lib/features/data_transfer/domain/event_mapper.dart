import 'package:cornercut/core/models/wca_event.dart';

/// Maps a csTimer `opt.scrType` string to a supported [WcaEvent], or `null`
/// for unknown / non-WCA scramble types (never silently guessed as `333`).
WcaEvent? mapCsTimerScrType(String? rawType) {
  final key = rawType?.trim().toLowerCase();
  if (key == null || key.isEmpty) {
    return null;
  }
  return switch (key) {
    '333' || '333o' || '333l' || '333drud' || '333custom' => WcaEvent.three33,
    '222so' || '222o' || '222eg' || '222eg0' || '222eg1' || '222eg2' =>
      WcaEvent.two22,
    '444wca' || '444' || '444m' || '444yj' => WcaEvent.four44,
    '555wca' || '555' => WcaEvent.five55,
    '666wca' || '666si' || '666p' || '666s' => WcaEvent.six66,
    '777wca' || '777si' || '777p' || '777s' => WcaEvent.seven77,
    '333oh' => WcaEvent.threeOh,
    'pyrso' || 'pyro' || 'pyrm' || 'pyram' || 'pyra' => WcaEvent.pyram,
    'skbso' || 'skbo' || 'skewb' => WcaEvent.skewb,
    'mgmp' || 'mgmo' || 'minx' || 'mega' => WcaEvent.minx,
    'sqrs' || 'sqrcsp' || 'sq1' || 'sq1h' || 'sq1t' => WcaEvent.sq1,
    'clkwca' || 'clko' || 'clk' || 'clock' || 'clkw' => WcaEvent.clock,
    '333ni' || '333bf' || '333bld' => WcaEvent.threeBf,
    '444bld' || '444ni' || '444bf' => WcaEvent.fourBf,
    '555bld' || '555ni' || '555bf' => WcaEvent.fiveBf,
    '333fm' || 'fmc' => WcaEvent.threeFm,
    _ => null,
  };
}

/// Returns the canonical csTimer `opt.scrType` used when exporting [event].
String csTimerScrTypeFor(WcaEvent event) {
  return switch (event) {
    WcaEvent.three33 => '333',
    WcaEvent.two22 => '222so',
    WcaEvent.four44 => '444wca',
    WcaEvent.five55 => '555wca',
    WcaEvent.six66 => '666wca',
    WcaEvent.seven77 => '777wca',
    WcaEvent.threeOh => '333oh',
    WcaEvent.pyram => 'pyrso',
    WcaEvent.skewb => 'skbso',
    WcaEvent.minx => 'mgmp',
    WcaEvent.sq1 => 'sqrs',
    WcaEvent.clock => 'clkwca',
    WcaEvent.threeBf => '333ni',
    WcaEvent.fourBf => '444bld',
    WcaEvent.fiveBf => '555bld',
    WcaEvent.threeFm => '333fm',
  };
}

/// Maps a CubeDesk `cube_type` string to a supported [WcaEvent], or `null`
/// for unknown / `"other"` puzzle types.
WcaEvent? mapCubeDeskCubeType(String? rawType) {
  final key = rawType?.trim().toLowerCase();
  if (key == null || key.isEmpty) {
    return null;
  }
  return switch (key) {
    '333' || '3x3' => WcaEvent.three33,
    '222' || '2x2' => WcaEvent.two22,
    '444' || '4x4' => WcaEvent.four44,
    '555' || '5x5' => WcaEvent.five55,
    '666' || '6x6' => WcaEvent.six66,
    '777' || '7x7' => WcaEvent.seven77,
    '333oh' || 'oh' => WcaEvent.threeOh,
    'pyram' || 'pyra' || 'pyraminx' => WcaEvent.pyram,
    'skewb' => WcaEvent.skewb,
    'minx' || 'mega' || 'megaminx' => WcaEvent.minx,
    'sq1' || 'square1' || 'square-1' => WcaEvent.sq1,
    'clock' => WcaEvent.clock,
    '333bf' || '333bld' || '3bld' => WcaEvent.threeBf,
    '444bf' || '444bld' || '4bld' => WcaEvent.fourBf,
    '555bf' || '555bld' || '5bld' => WcaEvent.fiveBf,
    '333fm' || 'fmc' => WcaEvent.threeFm,
    _ => null,
  };
}

/// Maps a Twisty Timer `(Puzzle, Category)` pair to a supported [WcaEvent].
///
/// Category overrides are checked first so `("333", "OH")`, `("333", "BLD")`,
/// `("444", "BLD")`, `("555", "BLD")`, and `("333", "FMC")` map cleanly.
WcaEvent? mapTwistyEvent(String? rawPuzzle, String? rawCategory) {
  final puzzle = rawPuzzle?.trim().toLowerCase();
  final category = rawCategory?.trim().toLowerCase() ?? '';
  if (puzzle == null || puzzle.isEmpty) {
    return null;
  }

  final isOh = category == 'oh' || category.contains('one hand');
  final isBld = category == 'bld' || category.contains('blind');
  final isFmc = category == 'fmc' || category.contains('fewest');

  if (puzzle == '333' || puzzle == '3x3' || puzzle == '3x3x3') {
    if (isOh) return WcaEvent.threeOh;
    if (isBld) return WcaEvent.threeBf;
    if (isFmc) return WcaEvent.threeFm;
    return WcaEvent.three33;
  }
  if (puzzle == '444' || puzzle == '4x4' || puzzle == '4x4x4') {
    return isBld ? WcaEvent.fourBf : WcaEvent.four44;
  }
  if (puzzle == '555' || puzzle == '5x5' || puzzle == '5x5x5') {
    return isBld ? WcaEvent.fiveBf : WcaEvent.five55;
  }

  return mapCubeDeskCubeType(puzzle);
}

/// Maps a CornerCut `event` ID strictly to a known [WcaEvent] (returns `null`
/// for unrecognized IDs rather than silently coercing them).
WcaEvent? mapStrictWcaEventId(String? rawId) {
  final key = rawId?.trim().toLowerCase();
  if (key == null || key.isEmpty) {
    return null;
  }
  for (final event in WcaEvent.values) {
    if (event.id == key) {
      return event;
    }
  }
  return null;
}
