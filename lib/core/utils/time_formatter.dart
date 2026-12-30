/// Penalty applied to a single solve.
enum SolvePenalty {
  none,
  plus2,
  dnf,
}

/// Threshold in centiseconds (10 minutes) above which times round to whole seconds.
const int kTenMinutesCentiseconds = 60000;

/// Truncates [rawMs] to integer centiseconds and adds +2.00 s if [penalty] is [SolvePenalty.plus2].
///
/// Returns `null` when [penalty] is [SolvePenalty.dnf].
int? effectiveCentiseconds(int rawMs, SolvePenalty penalty) {
  if (penalty == SolvePenalty.dnf) {
    return null;
  }
  final clampedMs = rawMs < 0 ? 0 : rawMs;
  final centiseconds = clampedMs ~/ 10;
  return penalty == SolvePenalty.plus2 ? centiseconds + 200 : centiseconds;
}

/// Formats integer [centiseconds] using `docs/archive/SPEC.md` §6 rules (`9.07`, `1:02.45`, `10:05`).
String formatCentiseconds(int centiseconds) {
  final cs = centiseconds < 0 ? 0 : centiseconds;
  if (cs >= kTenMinutesCentiseconds) {
    final totalSeconds = (cs + 50) ~/ 100;
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  final totalSeconds = cs ~/ 100;
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;
  final hundredths = (cs % 100).toString().padLeft(2, '0');

  if (minutes > 0) {
    return '$minutes:${seconds.toString().padLeft(2, '0')}.$hundredths';
  }
  return '$seconds.$hundredths';
}

/// Formats a single solve from [rawMs] and [penalty] (`14.34+` for +2, `DNF` for DNF).
String formatSingle(int rawMs, SolvePenalty penalty) {
  final cs = effectiveCentiseconds(rawMs, penalty);
  if (cs == null) {
    return 'DNF';
  }
  final formatted = formatCentiseconds(cs);
  return penalty == SolvePenalty.plus2 ? '$formatted+' : formatted;
}

/// Formats a live elapsed [Duration] during solving (truncated to hundredths, whole seconds >= 10m).
String formatElapsed(Duration elapsed) {
  final rawMs = elapsed.inMilliseconds;
  return formatCentiseconds(rawMs < 0 ? 0 : rawMs ~/ 10);
}

/// Formats a signed centisecond difference (e.g. `-0.42`, `+0.18`, `0.00`).
String formatSignedCentiseconds(int deltaCentiseconds) {
  if (deltaCentiseconds == 0) {
    return '0.00';
  }
  final prefix = deltaCentiseconds < 0 ? '-' : '+';
  return '$prefix${formatCentiseconds(deltaCentiseconds.abs())}';
}

/// Formats a relative timestamp label for Home's recent solves list.
String formatRelativeTime(DateTime createdAt, DateTime now) {
  final diff = now.difference(createdAt);
  if (diff.inMinutes < 1) {
    return 'Just now';
  }
  if (diff.inHours < 1) {
    return '${diff.inMinutes} min ago';
  }
  if (diff.inDays < 1) {
    return '${diff.inHours} hr ago';
  }
  if (diff.inDays == 1) {
    return '1 day ago';
  }
  return '${diff.inDays} days ago';
}
