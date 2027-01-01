import 'dart:convert';

import 'package:cornercut/core/models/wca_event.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/data/models/alg_progress.dart';
import 'package:cornercut/features/data_transfer/domain/event_mapper.dart';
import 'package:cornercut/features/data_transfer/domain/transfer_models.dart';

/// Auto-detects and parses a solve export file from:
/// - **CornerCut JSON v1** (`schema == "cornercut.solves"`)
/// - **csTimer JSON** (`session1`, `session2`, ... + stringified `sessionData`)
/// - **csTimer CSV** (`No.;Time;Comment;Scramble;Date;...`)
/// - **CubeDesk JSON** (flat `sessions[]` + `solves[]` or nested `sessions[].solves[]`)
/// - **Twisty Timer TXT/CSV** (semicolon-delimited quoted rows)
///
/// Safe to execute inside `Isolate.run`.
ImportParseResult parseSolveImport(String rawContent, {String? fileName}) {
  final content = stripUtf8Bom(rawContent).trim();
  if (content.isEmpty) {
    return const ImportParseResult.failed('Selected file is empty.');
  }

  if (content.startsWith('{') || content.startsWith('[')) {
    return _parseJsonImport(content);
  }

  final lines = content
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();
  if (lines.isEmpty) {
    return const ImportParseResult.failed('Selected file has no solve rows.');
  }

  final firstLower = lines.first.toLowerCase();
  if (firstLower.startsWith('no.;time;') ||
      firstLower.startsWith('"no.";"time";')) {
    return _parseCsTimerCsv(lines, fileName: fileName);
  }

  if (_looksLikeTwistyHeader(lines.first) || _looksLikeTwistyRow(lines.first)) {
    return _parseTwistyTimer(lines);
  }

  if (_looksLikeTwistySimpleRow(lines.first)) {
    return _parseTwistySimpleExport(lines, fileName: fileName);
  }

  return const ImportParseResult.failed(
    'Unrecognized file format. Choose a CornerCut, csTimer, CubeDesk, or Twisty Timer export.',
  );
}

ImportParseResult _parseJsonImport(String content) {
  final Object? decoded;
  try {
    decoded = jsonDecode(content);
  } catch (_) {
    return const ImportParseResult.failed('File is not valid JSON.');
  }

  if (decoded is! Map<String, dynamic>) {
    return const ImportParseResult.failed('Unsupported JSON structure.');
  }
  final root = decoded;

  if (root['schema'] == 'cornercut.solves' && root['solves'] is List) {
    return _parseCornerCutJson(root);
  }

  final hasCsTimerSession = root.keys.any(
    (k) => RegExp(r'^session\d+$').hasMatch(k) && root[k] is List,
  );
  if (hasCsTimerSession) {
    return _parseCsTimerJson(root);
  }

  if (root['solves'] is List || root['sessions'] is List) {
    return _parseCubeDeskJson(root);
  }

  return const ImportParseResult.failed(
    'Unrecognized JSON format. Choose a CornerCut, csTimer, or CubeDesk backup.',
  );
}

bool _isValidRawMs(int? rawMs) {
  return rawMs != null && rawMs >= 0 && rawMs <= kMaxImportRawMs;
}

DateTime? _parseTimestampMs(Object? value, {bool seconds = false}) {
  if (value is num) {
    if (!value.isFinite || value <= 0) {
      return null;
    }
    final ms = seconds ? (value * 1000).round() : value.round();
    if (ms <= 0) {
      return null;
    }
    return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final asNum = num.tryParse(trimmed);
    if (asNum != null) {
      return _parseTimestampMs(asNum, seconds: seconds);
    }
    // Treat naive YYYY-MM-DD HH:MM:SS as UTC.
    final normalized = trimmed.contains('T')
        ? trimmed
        : trimmed.replaceFirst(' ', 'T');
    final withZone = normalized.endsWith('Z') ||
            RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(normalized)
        ? normalized
        : '${normalized}Z';
    return DateTime.tryParse(withZone)?.toUtc();
  }
  return null;
}

ImportParseResult _parseCornerCutJson(Map<String, dynamic> root) {
  final rawList = root['solves'] as List<dynamic>;
  final solves = <ParsedSolveCandidate>[];
  final counts = <String, int>{};
  final rawTypes = <String, String?>{};
  final mappedByKey = <String, WcaEvent?>{};
  int invalid = 0;

  for (final item in rawList) {
    if (item is! Map<String, dynamic>) {
      invalid++;
      continue;
    }
    final rawMs = (item['rawMs'] is num && (item['rawMs'] as num).isFinite)
        ? (item['rawMs'] as num).round()
        : null;
    final scramble = item['scramble'] as String?;
    final createdAt = _parseTimestampMs(item['createdAtMs']) ??
        _parseTimestampMs(item['createdAt']);
    if (!_isValidRawMs(rawMs) ||
        scramble == null ||
        scramble.trim().isEmpty ||
        createdAt == null) {
      invalid++;
      continue;
    }

    final penaltyStr = (item['penalty'] as String? ?? 'ok').toLowerCase();
    final penalty = switch (penaltyStr) {
      'plus2' || '+2' => SolvePenalty.plus2,
      'dnf' => SolvePenalty.dnf,
      _ => SolvePenalty.none,
    };

    final rawEvent = (item['event'] as String?)?.trim();
    final mapped = mapStrictWcaEventId(rawEvent);
    final sessionKey = mapped?.id ?? 'unknown:${rawEvent ?? 'unknown'}';
    final updatedAt = _parseTimestampMs(item['updatedAt']);
    final comment = item['comment'] as String?;
    final sourceId = item['id'] as String?;

    solves.add(
      ParsedSolveCandidate(
        sourceId: (sourceId == null || sourceId.trim().isEmpty)
            ? null
            : sourceId.trim(),
        sessionKey: sessionKey,
        rawEventType: rawEvent,
        mappedEvent: mapped,
        rawMs: rawMs!,
        penalty: penalty,
        scramble: scramble.trim(),
        comment: comment,
        createdAt: createdAt,
        updatedAt: updatedAt,
      ),
    );
    counts[sessionKey] = (counts[sessionKey] ?? 0) + 1;
    rawTypes[sessionKey] = rawEvent;
    mappedByKey[sessionKey] = mapped;
  }

  final sessions = counts.entries.map((entry) {
    final mapped = mappedByKey[entry.key];
    return ParsedSessionSummary(
      key: entry.key,
      name: mapped?.label ?? (rawTypes[entry.key] ?? 'Unknown'),
      rawEventType: rawTypes[entry.key],
      mappedEvent: mapped,
      solveCount: entry.value,
    );
  }).toList();

  final learnProgress = _parseLearnProgressList(root['learnProgress']);
  final customAlgs = _parseCustomAlgsList(root['customAlgs']);
  final profile = _parseProfileObject(root['profile']);

  return ImportParseResult(
    source: TransferSource.cornerCutJson,
    sessions: sessions,
    solves: solves,
    learnProgress: learnProgress,
    customAlgs: customAlgs,
    profile: profile,
    invalidRowCount: invalid,
  );
}

List<ParsedLearnProgressCandidate> _parseLearnProgressList(Object? raw) {
  if (raw is! List) {
    return const [];
  }
  final out = <ParsedLearnProgressCandidate>[];
  final fallback = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  for (final item in raw) {
    if (item is! Map<String, dynamic>) {
      continue;
    }
    final caseId = (item['caseId'] as String?)?.trim();
    if (caseId == null || caseId.isEmpty) {
      continue;
    }
    final statusName = (item['status'] as String?)?.trim();
    final status = switch (statusName) {
      'learning' => AlgProgressStatus.learning,
      'mastered' => AlgProgressStatus.mastered,
      _ => AlgProgressStatus.notStarted,
    };
    final noteRaw = (item['note'] as String?)?.trim();
    final note = (noteRaw == null || noteRaw.isEmpty) ? null : noteRaw;
    final selectedRaw = (item['selectedAlgId'] as String?)?.trim();
    final selectedAlgId =
        (selectedRaw == null || selectedRaw.isEmpty) ? null : selectedRaw;
    final updatedAt = _parseTimestampMs(item['updatedAtMs']) ??
        _parseTimestampMs(item['updatedAt']) ??
        fallback;
    out.add(
      ParsedLearnProgressCandidate(
        caseId: caseId,
        status: status,
        note: note,
        selectedAlgId: selectedAlgId,
        updatedAt: updatedAt,
      ),
    );
  }
  return out;
}

List<ParsedCustomAlgCandidate> _parseCustomAlgsList(Object? raw) {
  if (raw is! List) {
    return const [];
  }
  final out = <ParsedCustomAlgCandidate>[];
  final fallback = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  for (final item in raw) {
    if (item is! Map<String, dynamic>) {
      continue;
    }
    final id = (item['id'] as String?)?.trim();
    final caseId = (item['caseId'] as String?)?.trim();
    final algorithm = (item['algorithm'] as String?)?.trim();
    if (id == null ||
        id.isEmpty ||
        caseId == null ||
        caseId.isEmpty ||
        algorithm == null ||
        algorithm.isEmpty) {
      continue;
    }
    final createdAt = _parseTimestampMs(item['createdAtMs']) ??
        _parseTimestampMs(item['createdAt']) ??
        fallback;
    final updatedAt = _parseTimestampMs(item['updatedAtMs']) ??
        _parseTimestampMs(item['updatedAt']) ??
        createdAt;
    out.add(
      ParsedCustomAlgCandidate(
        id: id,
        caseId: caseId,
        algorithm: algorithm,
        createdAt: createdAt,
        updatedAt: updatedAt,
      ),
    );
  }
  return out;
}

ParsedProfileCandidate? _parseProfileObject(Object? raw) {
  if (raw is! Map<String, dynamic>) {
    return null;
  }
  final displayName = (raw['displayName'] as String?)?.trim() ?? '';
  final username = (raw['username'] as String?)?.trim() ?? '';
  if (displayName.isEmpty && username.isEmpty) {
    return null;
  }
  return ParsedProfileCandidate(
    displayName: displayName.isEmpty ? 'Cuber' : displayName,
    username: username.isEmpty ? 'cuber' : username,
  );
}

ImportParseResult _parseCsTimerJson(Map<String, dynamic> root) {
  final sessionMeta = <String, ({String name, String? scrType})>{};
  final props = root['properties'];
  if (props is Map<String, dynamic>) {
    final rawMeta = props['sessionData'];
    Map<String, dynamic>? parsedMeta;
    if (rawMeta is String && rawMeta.trim().isNotEmpty) {
      try {
        final decodedMeta = jsonDecode(rawMeta);
        if (decodedMeta is Map<String, dynamic>) {
          parsedMeta = decodedMeta;
        }
      } catch (_) {
        // Ignore corrupt sessionData metadata; sessions remain selectable.
      }
    } else if (rawMeta is Map<String, dynamic>) {
      parsedMeta = rawMeta;
    }

    if (parsedMeta != null) {
      for (final entry in parsedMeta.entries) {
        final data = entry.value;
        if (data is! Map<String, dynamic>) {
          continue;
        }
        final name = (data['name']?.toString() ?? 'Session ${entry.key}').trim();
        final opt = data['opt'];
        final scrType = opt is Map<String, dynamic>
            ? (opt['scrType'] as String?)?.trim()
            : null;
        sessionMeta['session${entry.key}'] = (
          name: name.isEmpty ? 'Session ${entry.key}' : name,
          scrType: (scrType == null || scrType.isEmpty) ? null : scrType,
        );
      }
    }
  }

  final sessionKeys = root.keys
      .where((k) => RegExp(r'^session\d+$').hasMatch(k) && root[k] is List)
      .toList()
    ..sort((a, b) {
      final ai = int.tryParse(a.substring(7)) ?? 0;
      final bi = int.tryParse(b.substring(7)) ?? 0;
      return ai.compareTo(bi);
    });

  final solves = <ParsedSolveCandidate>[];
  final sessions = <ParsedSessionSummary>[];
  int invalid = 0;

  for (final key in sessionKeys) {
    final rawEntries = root[key] as List<dynamic>;
    final meta = sessionMeta[key];
    final scrType = meta?.scrType;
    final mapped = mapCsTimerScrType(scrType);
    int sessionCount = 0;

    for (final entry in rawEntries) {
      if (entry is! List || entry.length < 2) {
        invalid++;
        continue;
      }
      final timeTuple = entry[0];
      if (timeTuple is! List || timeTuple.length < 2) {
        invalid++;
        continue;
      }
      final rawPenalty = timeTuple[0];
      final rawTimeVal = timeTuple[1];
      if (rawTimeVal is! num || !rawTimeVal.isFinite) {
        invalid++;
        continue;
      }
      final rawMs = rawTimeVal.round();
      if (!_isValidRawMs(rawMs)) {
        invalid++;
        continue;
      }

      final penalty = switch (rawPenalty is num ? rawPenalty.round() : 0) {
        2000 => SolvePenalty.plus2,
        -1 => SolvePenalty.dnf,
        _ => SolvePenalty.none,
      };
      final scramble = (entry[1]?.toString() ?? '').trim();
      if (scramble.isEmpty) {
        invalid++;
        continue;
      }
      final comment = entry.length >= 3 ? entry[2]?.toString() : null;
      final createdAt = (entry.length >= 4
              ? _parseTimestampMs(entry[3], seconds: true)
              : null) ??
          DateTime.now().toUtc();

      solves.add(
        ParsedSolveCandidate(
          sessionKey: key,
          rawEventType: scrType,
          mappedEvent: mapped,
          rawMs: rawMs,
          penalty: penalty,
          scramble: scramble,
          comment: comment,
          createdAt: createdAt,
        ),
      );
      sessionCount++;
    }

    if (sessionCount > 0) {
      sessions.add(
        ParsedSessionSummary(
          key: key,
          name: meta?.name ?? 'Session ${key.substring(7)}',
          rawEventType: scrType,
          mappedEvent: mapped,
          solveCount: sessionCount,
        ),
      );
    }
  }

  return ImportParseResult(
    source: TransferSource.csTimerJson,
    sessions: sessions,
    solves: solves,
    invalidRowCount: invalid,
  );
}

ImportParseResult _parseCsTimerCsv(List<String> lines, {String? fileName}) {
  final header = _splitDelimitedLine(lines.first, ';')
      .map((h) => h.trim().toLowerCase())
      .toList();
  final timeIdx = header.indexOf('time');
  final commentIdx = header.indexOf('comment');
  final scrambleIdx = header.indexOf('scramble');
  final dateIdx = header.indexOf('date');

  if (timeIdx < 0 || scrambleIdx < 0) {
    return const ImportParseResult.failed('Invalid csTimer CSV header row.');
  }

  final solves = <ParsedSolveCandidate>[];
  int invalid = 0;

  for (int i = 1; i < lines.length; i++) {
    final cols = _splitDelimitedLine(lines[i], ';');
    if (cols.length <= timeIdx || cols.length <= scrambleIdx) {
      invalid++;
      continue;
    }
    final parsed = _parseFormattedTime(cols[timeIdx]);
    final scramble = cols[scrambleIdx].trim();
    if (parsed == null || scramble.isEmpty || !_isValidRawMs(parsed.rawMs)) {
      invalid++;
      continue;
    }

    final comment = commentIdx >= 0 && cols.length > commentIdx
        ? cols[commentIdx]
        : null;
    final createdAt = (dateIdx >= 0 && cols.length > dateIdx
            ? _parseTimestampMs(cols[dateIdx], seconds: false)
            : null) ??
        DateTime.now().toUtc();

    solves.add(
      ParsedSolveCandidate(
        sessionKey: 'csv',
        mappedEvent: null, // CSV has no event field -> user chooses in preview.
        rawMs: parsed.rawMs,
        penalty: parsed.penalty,
        scramble: scramble,
        comment: comment,
        createdAt: createdAt,
      ),
    );
  }

  final label = (fileName != null && fileName.trim().isNotEmpty)
      ? fileName.trim()
      : 'csTimer CSV';
  return ImportParseResult(
    source: TransferSource.csTimerCsv,
    sessions: solves.isEmpty
        ? const []
        : [
            ParsedSessionSummary(
              key: 'csv',
              name: label,
              mappedEvent: null,
              solveCount: solves.length,
            ),
          ],
    solves: solves,
    invalidRowCount: invalid,
  );
}

({int rawMs, SolvePenalty penalty})? _parseFormattedTime(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return null;
  }

  final upper = trimmed.toUpperCase();
  if (upper == 'DNF') {
    return (rawMs: 0, penalty: SolvePenalty.dnf);
  }
  if (upper.startsWith('DNF(') && upper.endsWith(')')) {
    final inner = trimmed.substring(4, trimmed.length - 1).trim();
    final innerMs = _parseDurationTextToMs(inner) ?? 0;
    return (rawMs: innerMs, penalty: SolvePenalty.dnf);
  }

  final isPlus2 = trimmed.endsWith('+');
  final core = isPlus2 ? trimmed.substring(0, trimmed.length - 1) : trimmed;
  final totalMs = _parseDurationTextToMs(core);
  if (totalMs == null) {
    return null;
  }
  final rawMs = isPlus2 ? (totalMs - 2000) : totalMs;
  if (rawMs < 0) {
    return null;
  }
  return (
    rawMs: rawMs,
    penalty: isPlus2 ? SolvePenalty.plus2 : SolvePenalty.none,
  );
}

int? _parseDurationTextToMs(String text) {
  final parts = text.trim().split(':');
  double totalSeconds = 0;
  if (parts.length == 1) {
    final s = double.tryParse(parts[0]);
    if (s == null || !s.isFinite || s < 0) {
      return null;
    }
    totalSeconds = s;
  } else if (parts.length == 2) {
    final m = int.tryParse(parts[0]);
    final s = double.tryParse(parts[1]);
    if (m == null || m < 0 || s == null || !s.isFinite || s < 0) {
      return null;
    }
    totalSeconds = m * 60 + s;
  } else if (parts.length == 3) {
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final s = double.tryParse(parts[2]);
    if (h == null ||
        h < 0 ||
        m == null ||
        m < 0 ||
        s == null ||
        !s.isFinite ||
        s < 0) {
      return null;
    }
    totalSeconds = h * 3600 + m * 60 + s;
  } else {
    return null;
  }
  return (totalSeconds * 1000).round();
}

ImportParseResult _parseCubeDeskJson(Map<String, dynamic> root) {
  final sessionNames = <String, String>{};
  final rawSolves = <Map<String, dynamic>>[];

  final sessionsJson = root['sessions'];
  if (sessionsJson is List) {
    for (final s in sessionsJson) {
      if (s is! Map<String, dynamic>) {
        continue;
      }
      final id = s['id']?.toString();
      final name = (s['name']?.toString() ?? 'Session').trim();
      if (id != null) {
        sessionNames[id] = name.isEmpty ? 'Session' : name;
      }
      // Support nested variant (`sessions[].solves[]`).
      final nestedSolves = s['solves'];
      if (nestedSolves is List) {
        for (final ns in nestedSolves) {
          if (ns is Map<String, dynamic>) {
            rawSolves.add({
              ...ns,
              'session_id': ns['session_id'] ?? id ?? 'default',
            });
          }
        }
      }
    }
  }

  final flatSolves = root['solves'];
  if (flatSolves is List) {
    for (final s in flatSolves) {
      if (s is Map<String, dynamic>) {
        rawSolves.add(s);
      }
    }
  }

  final solves = <ParsedSolveCandidate>[];
  final counts = <String, int>{};
  final namesByKey = <String, String>{};
  final rawTypeByKey = <String, String?>{};
  final mappedByKey = <String, WcaEvent?>{};
  int invalid = 0;

  for (final item in rawSolves) {
    final isDnf = item['dnf'] == true;
    final isPlus2 = item['plus_two'] == true;
    final penalty = isDnf
        ? SolvePenalty.dnf
        : (isPlus2 ? SolvePenalty.plus2 : SolvePenalty.none);

    final rawTimeSec = item['raw_time'];
    final timeSec = item['time'];
    int? rawMs;
    if (rawTimeSec is num && rawTimeSec.isFinite) {
      rawMs = (rawTimeSec * 1000).round();
    } else if (timeSec is num && timeSec.isFinite) {
      final totalMs = (timeSec * 1000).round();
      rawMs = isPlus2 && !isDnf ? totalMs - 2000 : totalMs;
    }

    final scramble = (item['scramble']?.toString() ?? '').trim();
    if (!_isValidRawMs(rawMs) || scramble.isEmpty) {
      invalid++;
      continue;
    }

    final createdAt = _parseTimestampMs(item['ended_at']) ??
        _parseTimestampMs(item['created_at']) ??
        _parseTimestampMs(item['started_at']) ??
        DateTime.now().toUtc();
    final cubeType = item['cube_type']?.toString().trim();
    final mapped = mapCubeDeskCubeType(cubeType);
    final baseSessionId = item['session_id']?.toString() ?? 'default';
    final sessionKey = '$baseSessionId|${cubeType ?? 'unknown'}';
    final sessionName = sessionNames[baseSessionId] ??
        (mapped?.label ?? cubeType ?? 'CubeDesk');
    final comment = (item['comment'] ?? item['notes'])?.toString();
    final sourceId = item['id']?.toString();

    solves.add(
      ParsedSolveCandidate(
        sourceId: (sourceId == null || sourceId.trim().isEmpty)
            ? null
            : sourceId.trim(),
        sessionKey: sessionKey,
        rawEventType: cubeType,
        mappedEvent: mapped,
        rawMs: rawMs!,
        penalty: penalty,
        scramble: scramble,
        comment: comment,
        createdAt: createdAt,
      ),
    );
    counts[sessionKey] = (counts[sessionKey] ?? 0) + 1;
    namesByKey[sessionKey] = sessionName;
    rawTypeByKey[sessionKey] = cubeType;
    mappedByKey[sessionKey] = mapped;
  }

  final sessions = counts.entries
      .map(
        (e) => ParsedSessionSummary(
          key: e.key,
          name: namesByKey[e.key] ?? 'CubeDesk',
          rawEventType: rawTypeByKey[e.key],
          mappedEvent: mappedByKey[e.key],
          solveCount: e.value,
        ),
      )
      .toList();

  return ImportParseResult(
    source: TransferSource.cubeDeskJson,
    sessions: sessions,
    solves: solves,
    invalidRowCount: invalid,
  );
}

bool _looksLikeTwistyHeader(String line) {
  final lower = line.toLowerCase();
  return lower.startsWith('puzzle;category;') ||
      lower.startsWith('"puzzle";"category";');
}

bool _looksLikeTwistyRow(String line) {
  final cols = _splitDelimitedLine(line, ';');
  if (cols.length < 6) {
    return false;
  }
  final timeField = cols[2].trim();
  final hasTime = int.tryParse(timeField) != null ||
      _parseFormattedTime(timeField) != null;
  final hasDate = int.tryParse(cols[3].trim()) != null ||
      _parseTimestampMs(cols[3].trim()) != null;
  return hasTime && hasDate;
}

bool _looksLikeTwistySimpleRow(String line) {
  final cols = _splitDelimitedLine(line, ';');
  if (cols.length < 3 || cols.length > 4) {
    return false;
  }
  final parsedTime = _parseFormattedTime(cols[0]);
  final scramble = cols[1].trim();
  final parsedDate = _parseTimestampMs(cols[2]);
  return parsedTime != null && scramble.isNotEmpty && parsedDate != null;
}

/// Parses Twisty Timer's 3/4-column `"For other timers"` export:
/// `"11.83";"U2 L2 ...";"2022-06-29T15:06:08.105+05:30"[;"DNF"|"+2"|"comment"]`
///
/// Automatically infers `(puzzle, category)` from Twisty's default filename
/// pattern (`Solves_<puzzle>_<category>_YYYY-MM-DD_HH-mm.txt`).
ImportParseResult _parseTwistySimpleExport(
  List<String> lines, {
  String? fileName,
}) {
  String? puzzle;
  String? category;
  WcaEvent? mapped;
  if (fileName != null) {
    final match = RegExp(
      r'^Solves_([^_]+)_(.+?)_\d{4}-\d{2}-\d{2}',
      caseSensitive: false,
    ).firstMatch(fileName.trim());
    if (match != null) {
      puzzle = match.group(1)?.trim();
      category = match.group(2)?.trim();
      mapped = mapTwistyEvent(puzzle, category);
    }
  }

  final sessionKey = (puzzle != null && category != null)
      ? '$puzzle|$category'
      : 'twisty_simple';
  final displayName = mapped != null &&
          (category == null || category.toLowerCase() == 'normal')
      ? mapped.label
      : ((puzzle != null && category != null)
          ? '$puzzle · $category'
          : (fileName?.trim().isNotEmpty == true
              ? fileName!.trim()
              : 'Twisty Timer'));

  final solves = <ParsedSolveCandidate>[];
  int invalid = 0;

  for (final line in lines) {
    final cols = _splitDelimitedLine(line, ';');
    if (cols.length < 3) {
      invalid++;
      continue;
    }
    final parsedTime = _parseFormattedTime(cols[0]);
    final scramble = cols[1].trim();
    final createdAt = _parseTimestampMs(cols[2]);

    if (parsedTime == null ||
        scramble.isEmpty ||
        createdAt == null ||
        !_isValidRawMs(parsedTime.rawMs)) {
      invalid++;
      continue;
    }

    var rawMs = parsedTime.rawMs;
    var penalty = parsedTime.penalty;
    String? comment;

    if (cols.length >= 4) {
      final extra = cols[3].trim();
      final extraUpper = extra.toUpperCase();
      if (extraUpper == 'DNF') {
        penalty = SolvePenalty.dnf;
      } else if (extraUpper == '+2') {
        penalty = SolvePenalty.plus2;
      } else if (extra.isNotEmpty) {
        comment = extra;
      }
    }

    solves.add(
      ParsedSolveCandidate(
        sessionKey: sessionKey,
        rawEventType: displayName,
        mappedEvent: mapped,
        rawMs: rawMs,
        penalty: penalty,
        scramble: scramble,
        comment: comment,
        createdAt: createdAt,
      ),
    );
  }

  return ImportParseResult(
    source: TransferSource.twistyTimer,
    sessions: solves.isEmpty
        ? const []
        : [
            ParsedSessionSummary(
              key: sessionKey,
              name: displayName,
              rawEventType: puzzle != null && category != null
                  ? '$puzzle · $category'
                  : null,
              mappedEvent: mapped,
              solveCount: solves.length,
            ),
          ],
    solves: solves,
    invalidRowCount: invalid,
  );
}

ImportParseResult _parseTwistyTimer(List<String> lines) {
  final solves = <ParsedSolveCandidate>[];
  final counts = <String, int>{};
  final namesByKey = <String, String>{};
  final rawTypeByKey = <String, String?>{};
  final mappedByKey = <String, WcaEvent?>{};
  int invalid = 0;

  for (int i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (i == 0 && _looksLikeTwistyHeader(line)) {
      continue;
    }
    final cols = _splitDelimitedLine(line, ';');
    if (cols.length < 6) {
      invalid++;
      continue;
    }
    final puzzle = cols[0].trim();
    final category = cols[1].trim();
    final timeField = cols[2].trim();
    int? rawMs = int.tryParse(timeField);
    SolvePenalty timePenalty = SolvePenalty.none;
    if (rawMs == null) {
      final parsedTime = _parseFormattedTime(timeField);
      if (parsedTime != null) {
        rawMs = parsedTime.rawMs;
        timePenalty = parsedTime.penalty;
      }
    }
    final createdAt = _parseTimestampMs(cols[3].trim(), seconds: false);
    final scramble = cols[4].trim();
    final penaltyCode = cols[5].trim();
    final comment = cols.length >= 7 ? cols[6] : null;

    if (!_isValidRawMs(rawMs) || createdAt == null || scramble.isEmpty) {
      invalid++;
      continue;
    }

    final penalty = switch (penaltyCode) {
      '1' || '2000' => SolvePenalty.plus2,
      '2' || '-1' => SolvePenalty.dnf,
      _ => timePenalty,
    };

    final mapped = mapTwistyEvent(puzzle, category);
    final sessionKey = '$puzzle|$category';
    final displayName = category.isEmpty ? puzzle : '$puzzle · $category';

    solves.add(
      ParsedSolveCandidate(
        sessionKey: sessionKey,
        rawEventType: displayName,
        mappedEvent: mapped,
        rawMs: rawMs!,
        penalty: penalty,
        scramble: scramble,
        comment: comment,
        createdAt: createdAt,
      ),
    );
    counts[sessionKey] = (counts[sessionKey] ?? 0) + 1;
    namesByKey[sessionKey] = mapped?.label != null && category.toLowerCase() == 'normal'
        ? mapped!.label
        : displayName;
    rawTypeByKey[sessionKey] = displayName;
    mappedByKey[sessionKey] = mapped;
  }

  final sessions = counts.entries
      .map(
        (e) => ParsedSessionSummary(
          key: e.key,
          name: namesByKey[e.key] ?? e.key,
          rawEventType: rawTypeByKey[e.key],
          mappedEvent: mappedByKey[e.key],
          solveCount: e.value,
        ),
      )
      .toList();

  return ImportParseResult(
    source: TransferSource.twistyTimer,
    sessions: sessions,
    solves: solves,
    invalidRowCount: invalid,
  );
}

/// Splits a delimited line honoring RFC-4180 double quotes and escaped `""`.
List<String> _splitDelimitedLine(String line, String delimiter) {
  final result = <String>[];
  final buffer = StringBuffer();
  bool inQuotes = false;

  for (int i = 0; i < line.length; i++) {
    final ch = line[i];
    if (ch == '"') {
      if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
        buffer.write('"');
        i++;
      } else {
        inQuotes = !inQuotes;
      }
    } else if (ch == delimiter && !inQuotes) {
      result.add(buffer.toString());
      buffer.clear();
    } else {
      buffer.write(ch);
    }
  }
  result.add(buffer.toString());
  return result;
}
