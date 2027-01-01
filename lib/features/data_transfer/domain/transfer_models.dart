import 'package:cornercut/core/models/wca_event.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/data/models/alg_progress.dart';
import 'package:cornercut/data/models/solve.dart';

/// Maximum allowed solve duration during import sanity validation (24 hours).
const int kMaxImportRawMs = 86400000;

/// Maximum allowed import file size (50 MB).
const int kMaxImportFileBytes = 50 * 1024 * 1024;

/// Detected format of an imported solve history file.
enum TransferSource {
  cornerCutJson('CornerCut JSON'),
  csTimerJson('csTimer JSON'),
  csTimerCsv('csTimer CSV'),
  cubeDeskJson('CubeDesk JSON'),
  twistyTimer('Twisty Timer');

  final String label;

  const TransferSource(this.label);
}

/// Supported export file formats.
enum ExportFormat {
  cornerCutJson(
    label: 'CornerCut JSON',
    description: 'Lossless backup with exact timestamps, IDs, and events',
    extension: 'json',
    recommended: true,
  ),
  csTimerJson(
    label: 'csTimer JSON',
    description: 'Grouped into per-event sessions for cstimer.net & CubeDesk',
    extension: 'txt',
  ),
  csv(
    label: 'CSV Spreadsheet',
    description: 'Universal UTF-8 table for Excel, Sheets, and scripts',
    extension: 'csv',
  );

  final String label;
  final String description;
  final String extension;
  final bool recommended;

  const ExportFormat({
    required this.label,
    required this.description,
    required this.extension,
    this.recommended = false,
  });
}

/// Normalizes scramble whitespace for consistent fingerprinting across timers.
String normalizeScrambleForFingerprint(String scramble) {
  return scramble.trim().replaceAll(RegExp(r'\s+'), ' ');
}

/// Builds a penalty-agnostic identity key `(event, rawMs, createdAtSec,
/// normalizedScramble)` so ID-less imports never duplicate a solve whose
/// penalty was edited locally.
String solveBaseFingerprint({
  required String event,
  required int rawMs,
  required String scramble,
  required DateTime createdAt,
}) {
  final sec = createdAt.toUtc().millisecondsSinceEpoch ~/ 1000;
  final normScramble = normalizeScrambleForFingerprint(scramble);
  return '$event|$rawMs|$sec|$normScramble';
}

/// Builds a cross-event deduplication key matching `(event, rawMs, penalty,
/// normalizedScramble, createdAtSec)` so identical scrambles in distinct events
/// (e.g. `333` vs `333oh`) never collide.
String solveFingerprint({
  required String event,
  required int rawMs,
  required SolvePenalty penalty,
  required String scramble,
  required DateTime createdAt,
}) {
  final sec = createdAt.toUtc().millisecondsSinceEpoch ~/ 1000;
  final normScramble = normalizeScrambleForFingerprint(scramble);
  return '$event|$rawMs|${penalty.name}|$sec|$normScramble';
}

/// One validated solve extracted from an external or CornerCut backup file.
class ParsedSolveCandidate {
  final String? sourceId;
  final String sessionKey;
  final String? rawEventType;
  final WcaEvent? mappedEvent;
  final int rawMs;
  final SolvePenalty penalty;
  final String scramble;
  final String? comment;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const ParsedSolveCandidate({
    this.sourceId,
    required this.sessionKey,
    this.rawEventType,
    required this.mappedEvent,
    required this.rawMs,
    required this.penalty,
    required this.scramble,
    this.comment,
    required this.createdAt,
    this.updatedAt,
  });

  /// Converts this candidate into a persistable [Solve] under [targetEvent].
  Solve toSolve({
    required String id,
    required WcaEvent targetEvent,
    DateTime? fallbackNow,
  }) {
    final nowUtc = (fallbackNow ?? DateTime.now()).toUtc();
    final createdUtc = createdAt.toUtc();
    final updatedUtc = (updatedAt ?? createdUtc).toUtc();
    final trimmedComment = comment?.trim();
    return Solve(
      id: id,
      event: targetEvent.id,
      rawMs: rawMs,
      penalty: penalty,
      scramble: scramble.trim(),
      comment: (trimmedComment == null || trimmedComment.isEmpty)
          ? null
          : trimmedComment,
      createdAt: createdUtc,
      updatedAt: updatedUtc == createdUtc ? nowUtc : updatedUtc,
    );
  }
}

/// Summary of one detected session/event group shown in the import preview.
class ParsedSessionSummary {
  final String key;
  final String name;
  final String? rawEventType;
  final WcaEvent? mappedEvent;
  final int solveCount;

  const ParsedSessionSummary({
    required this.key,
    required this.name,
    this.rawEventType,
    required this.mappedEvent,
    required this.solveCount,
  });
}

/// Parsed Learn case progress entry from a CornerCut v2 backup.
class ParsedLearnProgressCandidate {
  final String caseId;
  final AlgProgressStatus status;
  final String? note;
  final String? selectedAlgId;
  final DateTime updatedAt;

  const ParsedLearnProgressCandidate({
    required this.caseId,
    required this.status,
    this.note,
    this.selectedAlgId,
    required this.updatedAt,
  });
}

/// Parsed user-created algorithm variant from a CornerCut v2 backup.
class ParsedCustomAlgCandidate {
  final String id;
  final String caseId;
  final String algorithm;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ParsedCustomAlgCandidate({
    required this.id,
    required this.caseId,
    required this.algorithm,
    required this.createdAt,
    required this.updatedAt,
  });
}

/// Parsed local profile text identity from a CornerCut v2 backup.
class ParsedProfileCandidate {
  final String displayName;
  final String username;

  const ParsedProfileCandidate({
    required this.displayName,
    required this.username,
  });
}

/// Complete result of parsing an import file (safe to pass across isolates).
class ImportParseResult {
  final TransferSource source;
  final List<ParsedSessionSummary> sessions;
  final List<ParsedSolveCandidate> solves;
  final List<ParsedLearnProgressCandidate> learnProgress;
  final List<ParsedCustomAlgCandidate> customAlgs;
  final ParsedProfileCandidate? profile;
  final int invalidRowCount;
  final String? error;

  const ImportParseResult({
    required this.source,
    required this.sessions,
    required this.solves,
    this.learnProgress = const [],
    this.customAlgs = const [],
    this.profile,
    this.invalidRowCount = 0,
    this.error,
  });

  const ImportParseResult.failed(String message)
      : source = TransferSource.cornerCutJson,
        sessions = const [],
        solves = const [],
        learnProgress = const [],
        customAlgs = const [],
        profile = null,
        invalidRowCount = 0,
        error = message;

  bool get hasError => error != null;

  bool get hasExtraBackupData =>
      learnProgress.isNotEmpty || customAlgs.isNotEmpty || profile != null;
}

/// Strips a leading UTF-8 BOM (`\uFEFF`) if present.
String stripUtf8Bom(String input) {
  if (input.isNotEmpty && input.codeUnitAt(0) == 0xFEFF) {
    return input.substring(1);
  }
  return input;
}
