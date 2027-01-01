import 'dart:convert';

import 'package:cornercut/core/models/wca_event.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/data/models/alg_progress.dart';
import 'package:cornercut/data/models/profile.dart';
import 'package:cornercut/data/models/solve.dart';
import 'package:cornercut/features/data_transfer/domain/event_mapper.dart';
import 'package:cornercut/features/data_transfer/domain/transfer_models.dart';

/// Builds a timestamped, filesystem-safe export file name including date and time
/// (`cornercut_<scope>_YYYYMMDD_HHmmss.<ext>`) so repeated exports stay unique.
String buildExportFileName(
  ExportFormat format, {
  DateTime? exportedAt,
  Set<String>? selectedEvents,
}) {
  final dt = exportedAt ?? DateTime.now();
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  final ss = dt.second.toString().padLeft(2, '0');
  final scope = (selectedEvents != null && selectedEvents.length == 1)
      ? selectedEvents.first
      : 'all';
  return 'cornercut_${scope}_$y$m${d}_$hh$mm$ss.${format.extension}';
}

/// Serializes active (non-deleted) [solves] into the requested [format].
///
/// For [ExportFormat.cornerCutJson] (v2), optional [learnProgress],
/// [customAlgs], and text-only [profile] fields can be included while keeping
/// the `solves` array readable by CornerCut v1.0.0.
String exportSolves(
  List<Solve> solves,
  ExportFormat format, {
  DateTime? exportedAt,
  List<AlgProgress> learnProgress = const [],
  List<CustomAlg> customAlgs = const [],
  Profile? profile,
}) {
  final active = solves.where((s) => !s.isDeleted).toList()
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  final stamp = (exportedAt ?? DateTime.now()).toUtc();

  return switch (format) {
    ExportFormat.cornerCutJson => _exportCornerCutJson(
        active,
        stamp,
        learnProgress: learnProgress,
        customAlgs: customAlgs,
        profile: profile,
      ),
    ExportFormat.csTimerJson => _exportCsTimerJson(active),
    ExportFormat.csv => _exportCsv(active),
  };
}

String _exportCornerCutJson(
  List<Solve> active,
  DateTime exportedAt, {
  required List<AlgProgress> learnProgress,
  required List<CustomAlg> customAlgs,
  required Profile? profile,
}) {
  final byEvent = <String, int>{};
  final eventsOrder = <String>[];
  for (final solve in active) {
    if (!byEvent.containsKey(solve.event)) {
      eventsOrder.add(solve.event);
    }
    byEvent[solve.event] = (byEvent[solve.event] ?? 0) + 1;
  }

  final payload = <String, dynamic>{
    'schema': 'cornercut.solves',
    'version': 2,
    'app': 'CornerCut',
    'exportedAt': exportedAt.toIso8601String(),
    'events': eventsOrder,
    'stats': <String, dynamic>{
      'totalSolves': active.length,
      'activeSolves': active.length,
      'byEvent': byEvent,
    },
    'solves': [
      for (final s in active)
        <String, dynamic>{
          'id': s.id,
          'event': s.event,
          'rawMs': s.rawMs,
          'penalty': switch (s.penalty) {
            SolvePenalty.none => 'ok',
            SolvePenalty.plus2 => 'plus2',
            SolvePenalty.dnf => 'dnf',
          },
          'scramble': s.scramble,
          'comment': s.comment,
          'createdAt': s.createdAt.toUtc().toIso8601String(),
          'createdAtMs': s.createdAt.toUtc().millisecondsSinceEpoch,
          'updatedAt': s.updatedAt.toUtc().toIso8601String(),
        },
    ],
    if (learnProgress.isNotEmpty)
      'learnProgress': [
        for (final p in learnProgress)
          <String, dynamic>{
            'caseId': p.caseId,
            'status': p.status.name,
            'note': p.note,
            'selectedAlgId': p.selectedAlgId,
            'updatedAt': (p.updatedAt ?? exportedAt).toUtc().toIso8601String(),
            'updatedAtMs':
                (p.updatedAt ?? exportedAt).toUtc().millisecondsSinceEpoch,
          },
      ],
    if (customAlgs.isNotEmpty)
      'customAlgs': [
        for (final a in customAlgs)
          <String, dynamic>{
            'id': a.id,
            'caseId': a.caseId,
            'algorithm': a.algorithm,
            'createdAt': a.createdAt.toUtc().toIso8601String(),
            'createdAtMs': a.createdAt.toUtc().millisecondsSinceEpoch,
            'updatedAt': a.updatedAt.toUtc().toIso8601String(),
            'updatedAtMs': a.updatedAt.toUtc().millisecondsSinceEpoch,
          },
      ],
    if (profile != null)
      'profile': <String, dynamic>{
        'displayName': profile.displayName,
        'username': profile.username,
      },
  };

  return const JsonEncoder.withIndent('  ').convert(payload);
}

String _exportCsTimerJson(List<Solve> active) {
  final grouped = <String, List<Solve>>{};
  for (final solve in active) {
    grouped.putIfAbsent(solve.event, () => <Solve>[]).add(solve);
  }

  final root = <String, dynamic>{};
  final sessionData = <String, dynamic>{};
  var rank = 1;

  for (final entry in grouped.entries) {
    final event = WcaEvent.fromId(entry.key);
    final sessionKey = 'session$rank';
    final sessionSolves = entry.value;
    var dnfCount = 0;
    var validSumMs = 0;
    var validCount = 0;
    int? minSec;
    int? maxSec;

    root[sessionKey] = [
      for (final s in sessionSolves)
        () {
          final sec = s.createdAt.toUtc().millisecondsSinceEpoch ~/ 1000;
          minSec = minSec == null ? sec : (sec < minSec! ? sec : minSec);
          maxSec = maxSec == null ? sec : (sec > maxSec! ? sec : maxSec);
          if (s.penalty == SolvePenalty.dnf) {
            dnfCount++;
          } else {
            validSumMs +=
                s.penalty == SolvePenalty.plus2 ? s.rawMs + 2000 : s.rawMs;
            validCount++;
          }
          return <dynamic>[
            <int>[
              switch (s.penalty) {
                SolvePenalty.none => 0,
                SolvePenalty.plus2 => 2000,
                SolvePenalty.dnf => -1,
              },
              s.rawMs,
            ],
            s.scramble,
            s.comment ?? '',
            sec,
          ];
        }(),
    ];

    final meanMs = validCount == 0 ? -1 : (validSumMs / validCount).round();
    sessionData['$rank'] = <String, dynamic>{
      'name': event.label,
      'opt': <String, dynamic>{'scrType': csTimerScrTypeFor(event)},
      'rank': rank,
      'stat': <int>[sessionSolves.length, dnfCount, meanMs],
      'date': <int>[minSec ?? 0, maxSec ?? 0],
    };
    rank++;
  }

  root['properties'] = <String, dynamic>{
    'sessionData': jsonEncode(sessionData),
    'sessionN': rank - 1,
    'session': 1,
  };

  return jsonEncode(root);
}

String _exportCsv(List<Solve> active) {
  final buffer = StringBuffer()
    ..writeln('No.,Event,DisplayTime,RawMs,Penalty,Scramble,Comment,CreatedAtUtc');

  for (int i = 0; i < active.length; i++) {
    final s = active[i];
    final penalty = switch (s.penalty) {
      SolvePenalty.none => 'ok',
      SolvePenalty.plus2 => 'plus2',
      SolvePenalty.dnf => 'dnf',
    };
    final row = [
      '${i + 1}',
      _csvEscape(s.event),
      _csvEscape(formatSingle(s.rawMs, s.penalty)),
      '${s.rawMs}',
      penalty,
      _csvEscape(s.scramble),
      _csvEscape(s.comment ?? ''),
      s.createdAt.toUtc().toIso8601String(),
    ].join(',');
    buffer.writeln(row);
  }
  return buffer.toString();
}

String _csvEscape(String value) {
  if (value.contains(',') ||
      value.contains('"') ||
      value.contains('\n') ||
      value.contains('\r')) {
    return '"${value.replaceAll('"', '""')}"';
  }
  return value;
}
