import 'dart:async';

import 'package:cornercut/core/models/wca_event.dart';
import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/utils/time_formatter.dart';
import 'package:cornercut/core/widgets/cornercut_icons.dart';
import 'package:cornercut/core/widgets/cornercut_toast.dart';
import 'package:cornercut/core/widgets/event_picker_sheet.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/data/models/alg_progress.dart';
import 'package:cornercut/data/models/profile.dart';
import 'package:cornercut/data/models/solve.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/data/repositories/profile_repository.dart';
import 'package:cornercut/features/data_transfer/data/transfer_file_service.dart';
import 'package:cornercut/features/data_transfer/domain/solve_importers.dart';
import 'package:cornercut/features/data_transfer/domain/transfer_models.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

/// Top-level isolate entry point so closures never capture widget `State` / `Ref`.
ImportParseResult _parseBackupInIsolate((String content, String fileName) args) {
  return parseSolveImport(args.$1, fileName: args.$2);
}

/// Prompts the user to pick a solve backup file, parses it off the main thread,
/// and opens a frosted-glass preview dialog with per-puzzle selection and
/// `Select all` / `Deselect all` toggles before committing atomically.
Future<void> startImportSolvesFlow(BuildContext context, WidgetRef ref) async {
  PickedTransferFile? picked;
  try {
    picked = await ref.read(transferFileServiceProvider).pickImportFile();
  } catch (error) {
    if (!context.mounted) {
      return;
    }
    CornerCutToast.show(
      context,
      message: error.toString(),
      tone: CornerCutToastTone.danger,
      icon: CornerCutIconType.warning,
    );
    return;
  }

  if (picked == null || !context.mounted) {
    return;
  }

  final pickedFile = picked;
  final result = await showDialog<
      ({
        int inserted,
        int skipped,
        List<String> insertedIds,
        int penaltiesUpdated,
        int learnApplied,
        int algsInserted,
        bool profileApplied,
      })>(
    context: context,
    barrierColor: const Color(0xBA06080A),
    builder: (_) => _ImportSolvesDialog(pickedFile: pickedFile),
  );
  if (result == null || !context.mounted) {
    return;
  }

  final repo = ref.read(solveRepositoryProvider);
  final parts = <String>[
    if (result.inserted > 0 ||
        (!result.profileApplied &&
            result.penaltiesUpdated == 0 &&
            result.learnApplied == 0 &&
            result.algsInserted == 0))
      '${result.inserted} ${result.inserted == 1 ? 'solve' : 'solves'}',
    if (result.penaltiesUpdated > 0)
      '${result.penaltiesUpdated} ${result.penaltiesUpdated == 1 ? 'penalty' : 'penalties'} updated',
    if (result.learnApplied > 0) '${result.learnApplied} Learn',
    if (result.algsInserted > 0)
      '${result.algsInserted} ${result.algsInserted == 1 ? 'alg' : 'algs'}',
    if (result.profileApplied) 'profile updated',
    if (result.skipped > 0) '${result.skipped} skipped',
  ];
  final message = 'Imported ${parts.join(' · ')}';
  CornerCutToast.show(
    context,
    message: message,
    tone: CornerCutToastTone.info,
    icon: CornerCutIconType.importData,
    actionLabel: result.insertedIds.isEmpty ? null : 'Undo',
    onAction: result.insertedIds.isEmpty
        ? null
        : () {
            unawaited(repo.softDeleteSolves(result.insertedIds));
          },
  );
}

class _ImportSolvesDialog extends ConsumerStatefulWidget {
  final PickedTransferFile pickedFile;

  const _ImportSolvesDialog({required this.pickedFile});

  @override
  ConsumerState<_ImportSolvesDialog> createState() =>
      _ImportSolvesDialogState();
}

class _ImportSolvesDialogState extends ConsumerState<_ImportSolvesDialog> {
  static const Uuid _uuid = Uuid();

  bool _loading = true;
  bool _importing = false;
  bool _includeLearnData = true;
  bool _applyProfile = false;
  bool _updateMismatchedPenalties = false;
  String? _error;
  ImportParseResult? _parsed;
  Profile? _currentProfile;
  Set<String> _existingIds = const {};
  Set<String> _existingFingerprints = const {};
  Map<String, ({String id, SolvePenalty penalty})> _existingByBaseFingerprint =
      const {};

  final Map<String, WcaEvent?> _eventOverrides = {};
  final Set<String> _selectedSessions = {};

  @override
  void initState() {
    super.initState();
    unawaited(_analyzeFile());
  }

  Future<void> _analyzeFile() async {
    try {
      final args = (widget.pickedFile.content, widget.pickedFile.name);
      final parsed = await compute(_parseBackupInIsolate, args);
      if (parsed.hasError) {
        if (!mounted) {
          return;
        }
        setState(() {
          _loading = false;
          _error = parsed.error;
        });
        return;
      }

      final existingKeys =
          await ref.read(solveRepositoryProvider).getExistingImportKeys();
      final currentProfile =
          await ref.read(profileRepositoryProvider).getProfile();
      if (!mounted) {
        return;
      }

      for (final session in parsed.sessions) {
        _eventOverrides[session.key] = session.mappedEvent;
        if (session.mappedEvent != null) {
          _selectedSessions.add(session.key);
        }
      }

      setState(() {
        _loading = false;
        _parsed = parsed;
        _currentProfile = currentProfile;
        _includeLearnData =
            parsed.learnProgress.isNotEmpty || parsed.customAlgs.isNotEmpty;
        // Never silently overwrite an existing profile or local penalty; opt-in only.
        _applyProfile = false;
        _updateMismatchedPenalties = false;
        _existingIds = existingKeys.ids;
        _existingFingerprints = existingKeys.fingerprints;
        _existingByBaseFingerprint = existingKeys.byBaseFingerprint;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = 'Could not read backup: $error';
      });
    }
  }

  ({String id, SolvePenalty penalty})? _matchPenaltyMismatch(
    ParsedSolveCandidate candidate,
    WcaEvent targetEvent,
  ) {
    if (candidate.sourceId != null) {
      return null;
    }
    final baseFp = solveBaseFingerprint(
      event: targetEvent.id,
      rawMs: candidate.rawMs,
      scramble: candidate.scramble,
      createdAt: candidate.createdAt,
    );
    final existing = _existingByBaseFingerprint[baseFp];
    if (existing != null && existing.penalty != candidate.penalty) {
      return existing;
    }
    return null;
  }

  bool _isDuplicate(ParsedSolveCandidate candidate, WcaEvent targetEvent) {
    final sourceId = candidate.sourceId;
    if (sourceId != null && _existingIds.contains(sourceId)) {
      return true;
    }
    final fp = solveFingerprint(
      event: targetEvent.id,
      rawMs: candidate.rawMs,
      penalty: candidate.penalty,
      scramble: candidate.scramble,
      createdAt: candidate.createdAt,
    );
    if (_existingFingerprints.contains(fp)) {
      return true;
    }
    return _matchPenaltyMismatch(candidate, targetEvent) != null;
  }

  ({
    List<Solve> toInsert,
    List<({String id, SolvePenalty penalty})> penaltyUpdates,
    int duplicateCount,
    int penaltyMismatchCount,
  }) _computeSelection() {
    final parsed = _parsed;
    if (parsed == null) {
      return (
        toInsert: const [],
        penaltyUpdates: const [],
        duplicateCount: 0,
        penaltyMismatchCount: 0,
      );
    }
    final toInsert = <Solve>[];
    final penaltyUpdates = <({String id, SolvePenalty penalty})>[];
    final seenFingerprints = <String>{};
    final seenBaseFingerprints = <String>{};
    final seenMismatchIds = <String>{};
    var duplicateCount = 0;
    var penaltyMismatchCount = 0;

    for (final candidate in parsed.solves) {
      if (!_selectedSessions.contains(candidate.sessionKey)) {
        continue;
      }
      final targetEvent = _eventOverrides[candidate.sessionKey];
      if (targetEvent == null) {
        continue;
      }
      final mismatch = _matchPenaltyMismatch(candidate, targetEvent);
      if (mismatch != null) {
        if (seenMismatchIds.add(mismatch.id)) {
          penaltyMismatchCount++;
          penaltyUpdates.add((id: mismatch.id, penalty: candidate.penalty));
        } else {
          duplicateCount++;
        }
        continue;
      }
      final fp = solveFingerprint(
        event: targetEvent.id,
        rawMs: candidate.rawMs,
        penalty: candidate.penalty,
        scramble: candidate.scramble,
        createdAt: candidate.createdAt,
      );
      final baseFp = solveBaseFingerprint(
        event: targetEvent.id,
        rawMs: candidate.rawMs,
        scramble: candidate.scramble,
        createdAt: candidate.createdAt,
      );
      final isBatchDup = candidate.sourceId == null
          ? !seenBaseFingerprints.add(baseFp)
          : !seenFingerprints.add(fp);
      if (_isDuplicate(candidate, targetEvent) || isBatchDup) {
        duplicateCount++;
        continue;
      }
      toInsert.add(
        candidate.toSolve(
          id: candidate.sourceId ?? _uuid.v4(),
          targetEvent: targetEvent,
        ),
      );
    }

    return (
      toInsert: toInsert,
      penaltyUpdates: penaltyUpdates,
      duplicateCount: duplicateCount,
      penaltyMismatchCount: penaltyMismatchCount,
    );
  }

  int _newCountForSession(String sessionKey) {
    final parsed = _parsed;
    final targetEvent = _eventOverrides[sessionKey];
    if (parsed == null || targetEvent == null) {
      return 0;
    }
    var count = 0;
    for (final c in parsed.solves) {
      if (c.sessionKey == sessionKey && !_isDuplicate(c, targetEvent)) {
        count++;
      }
    }
    return count;
  }

  void _toggleSelectAll() {
    final parsed = _parsed;
    if (parsed == null) {
      return;
    }
    final mappedKeys = parsed.sessions
        .where((s) => _eventOverrides[s.key] != null)
        .map((s) => s.key)
        .toSet();
    final allSelected =
        mappedKeys.isNotEmpty && mappedKeys.every(_selectedSessions.contains);
    setState(() {
      if (allSelected) {
        _selectedSessions.clear();
      } else {
        _selectedSessions
          ..clear()
          ..addAll(mappedKeys);
      }
    });
  }

  void _pickEventForSession(ParsedSessionSummary session) {
    showEventPickerSheet(
      context,
      title: 'MAP TO PUZZLE',
      selectedEvent: _eventOverrides[session.key],
      onSelected: (event) {
        setState(() {
          _eventOverrides[session.key] = event;
          _selectedSessions.add(session.key);
        });
      },
    );
  }

  bool get _hasLearnInBackup {
    final parsed = _parsed;
    return parsed != null &&
        (parsed.learnProgress.isNotEmpty || parsed.customAlgs.isNotEmpty);
  }

  bool get _profileDiffers {
    final incoming = _parsed?.profile;
    final current = _currentProfile;
    if (incoming == null || current == null) {
      return false;
    }
    return incoming.displayName != current.displayName ||
        normalizeUsername(incoming.username) != current.username;
  }

  Future<void> _confirmImport() async {
    if (_importing) {
      return;
    }
    final parsed = _parsed;
    if (parsed == null) {
      return;
    }
    final selection = _computeSelection();
    final importLearn = _includeLearnData && _hasLearnInBackup;
    final applyProfile = _applyProfile && _profileDiffers;
    final applyPenaltyUpdates =
        _updateMismatchedPenalties && selection.penaltyUpdates.isNotEmpty;
    if (selection.toInsert.isEmpty &&
        !applyPenaltyUpdates &&
        !importLearn &&
        !applyProfile) {
      return;
    }

    setState(() => _importing = true);
    final solveRepo = ref.read(solveRepositoryProvider);
    final algRepo = ref.read(algRepositoryProvider);
    final profileRepo = ref.read(profileRepositoryProvider);

    try {
      final insertedIds = selection.toInsert.isEmpty
          ? const <String>[]
          : await solveRepo.importSolves(selection.toInsert);
      final penaltiesUpdated = applyPenaltyUpdates
          ? await solveRepo.updatePenalties(selection.penaltyUpdates)
          : 0;
      var algsInserted = 0;
      var learnApplied = 0;
      var totalSkipped = selection.duplicateCount +
          (applyPenaltyUpdates ? 0 : selection.penaltyMismatchCount);

      if (importLearn) {
        final algRes = await algRepo.importCustomAlgs([
          for (final a in parsed.customAlgs)
            CustomAlg(
              id: a.id,
              caseId: a.caseId,
              algorithm: a.algorithm,
              createdAt: a.createdAt,
              updatedAt: a.updatedAt,
            ),
        ]);
        algsInserted = algRes.inserted;
        totalSkipped += algRes.skipped;

        final learnRes = await algRepo.importLearnProgress(
          [
            for (final p in parsed.learnProgress)
              AlgProgress(
                caseId: p.caseId,
                status: p.status,
                note: p.note,
                selectedAlgId: p.selectedAlgId,
                updatedAt: p.updatedAt,
              ),
          ],
          algIdMap: algRes.idMap,
        );
        learnApplied = learnRes.applied;
        totalSkipped += learnRes.skipped;
      }

      if (applyProfile && parsed.profile != null) {
        await profileRepo.updateProfileDetails(
          displayName: parsed.profile!.displayName,
          username: parsed.profile!.username,
        );
      }

      if (!mounted) {
        return;
      }
      Navigator.of(context).pop((
        inserted: insertedIds.length,
        skipped: totalSkipped,
        insertedIds: insertedIds,
        penaltiesUpdated: penaltiesUpdated,
        learnApplied: learnApplied,
        algsInserted: algsInserted,
        profileApplied: applyProfile,
      ));
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _importing = false;
        _error = 'Import failed and was rolled back: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final parsed = _parsed;
    final selection = _computeSelection();
    final mappedKeys = parsed == null
        ? const <String>{}
        : parsed.sessions
            .where((s) => _eventOverrides[s.key] != null)
            .map((s) => s.key)
            .toSet();
    final allMappedSelected =
        mappedKeys.isNotEmpty && mappedKeys.every(_selectedSessions.contains);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppTheme.screenPadding,
        vertical: AppTheme.space24,
      ),
      child: GlassPanel(
        borderRadius: AppTheme.sheetRadius,
        blur: true,
        mintBottomRim: _error == null,
        tone: _error != null ? GlassTone.coral : GlassTone.neutral,
        constraints: BoxConstraints(
          maxWidth: 440,
          maxHeight: MediaQuery.sizeOf(context).height * 0.80,
        ),
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Import solves', style: AppTheme.titleStyle),
                      const SizedBox(height: 2),
                      Text(
                        widget.pickedFile.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.labelStyle.copyWith(
                          fontSize: 12,
                          color: AppTheme.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
                GlassIconButton(
                  icon: CornerCutIconType.close,
                  tooltip: 'Close',
                  visualSize: 34,
                  iconSize: 15,
                  color: AppTheme.textMuted,
                  onPressed: () {
                    if (!_importing) {
                      Navigator.of(context).pop();
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space16),
            if (_loading) ...[
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppTheme.space24),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppTheme.primary,
                        ),
                      ),
                      SizedBox(height: AppTheme.space12),
                      Text('Analyzing backup…', style: AppTheme.labelStyle),
                    ],
                  ),
                ),
              ),
            ] else if (_error != null) ...[
              Flexible(
                child: SingleChildScrollView(
                  child: GlassPanel(
                    borderRadius: 14,
                    tone: GlassTone.coral,
                    diagonalSheen: false,
                    padding: const EdgeInsets.all(AppTheme.space16),
                    child: Text(
                      _error!,
                      style: AppTheme.bodyStyle.copyWith(
                        fontSize: 13.5,
                        color: AppTheme.duel,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.space16),
              GlassActionButton(
                height: AppTheme.minTouchTarget,
                tone: GlassTone.neutral,
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ] else if (parsed != null) ...[
              // Source pill + Select all toggle
              Row(
                children: [
                  GlassPanel(
                    borderRadius: 999,
                    tone: GlassTone.mint,
                    diagonalSheen: false,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    child: Text(
                      parsed.source.label,
                      style: AppTheme.monoDeltaStyle.copyWith(
                        fontSize: 11,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (mappedKeys.isNotEmpty)
                    TextButton(
                      onPressed: _toggleSelectAll,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      child: Text(
                        allMappedSelected ? 'Deselect all' : 'Select all',
                        style: AppTheme.labelStyle.copyWith(
                          fontSize: 12,
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppTheme.space8),
              if (parsed.sessions.isEmpty && !parsed.hasExtraBackupData)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppTheme.space16),
                  child: Text(
                    'No valid solves found in this file.',
                    textAlign: TextAlign.center,
                    style: AppTheme.labelStyle,
                  ),
                )
              else
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final session in parsed.sessions) ...[
                          _ImportSessionRow(
                            session: session,
                            mappedEvent: _eventOverrides[session.key],
                            selected: _selectedSessions.contains(session.key),
                            newCount: _newCountForSession(session.key),
                            onToggle: () {
                              if (_eventOverrides[session.key] == null) {
                                _pickEventForSession(session);
                                return;
                              }
                              setState(() {
                                if (_selectedSessions.contains(session.key)) {
                                  _selectedSessions.remove(session.key);
                                } else {
                                  _selectedSessions.add(session.key);
                                }
                              });
                            },
                            onChangeEvent: () => _pickEventForSession(session),
                          ),
                          const SizedBox(height: AppTheme.space8),
                        ],
                        if (selection.penaltyMismatchCount > 0) ...[
                          const SizedBox(height: AppTheme.space4),
                          _ImportExtraToggleRow(
                            key: const ValueKey('import_update_penalties'),
                            title: 'Update penalties from backup',
                            subtitle:
                                '${selection.penaltyMismatchCount} ${selection.penaltyMismatchCount == 1 ? 'solve matches' : 'solves match'} with a different penalty · keeping local by default',
                            selected: _updateMismatchedPenalties,
                            onTap: () => setState(
                              () => _updateMismatchedPenalties =
                                  !_updateMismatchedPenalties,
                            ),
                          ),
                          const SizedBox(height: AppTheme.space8),
                        ],
                        if (_hasLearnInBackup) ...[
                          const SizedBox(height: AppTheme.space4),
                          _ImportExtraToggleRow(
                            key: const ValueKey('import_include_learn'),
                            title: 'Learn progress & custom algs',
                            subtitle:
                                '${parsed.learnProgress.length} ${parsed.learnProgress.length == 1 ? 'case' : 'cases'} · ${parsed.customAlgs.length} custom ${parsed.customAlgs.length == 1 ? 'alg' : 'algs'} (newer wins)',
                            selected: _includeLearnData,
                            onTap: () => setState(
                              () => _includeLearnData = !_includeLearnData,
                            ),
                          ),
                          const SizedBox(height: AppTheme.space8),
                        ],
                        if (parsed.profile != null) ...[
                          _ImportExtraToggleRow(
                            key: const ValueKey('import_apply_profile'),
                            title: _profileDiffers
                                ? 'Replace profile name & handle'
                                : 'Profile matches current',
                            subtitle: _profileDiffers
                                ? '${_currentProfile?.displayName ?? 'Cuber'} (${_currentProfile?.handle ?? '@cuber'}) → ${parsed.profile!.displayName} (@${normalizeUsername(parsed.profile!.username)})'
                                : '${parsed.profile!.displayName} (@${normalizeUsername(parsed.profile!.username)})',
                            selected: _profileDiffers && _applyProfile,
                            enabled: _profileDiffers,
                            onTap: () => setState(
                              () => _applyProfile = !_applyProfile,
                            ),
                          ),
                          const SizedBox(height: AppTheme.space8),
                        ],
                      ],
                    ),
                  ),
                ),
              if (selection.duplicateCount > 0 || parsed.invalidRowCount > 0)
                Padding(
                  padding: const EdgeInsets.only(top: AppTheme.space4),
                  child: Text(
                    [
                      if (selection.duplicateCount > 0)
                        '${selection.duplicateCount} duplicate${selection.duplicateCount == 1 ? '' : 's'} skipped',
                      if (parsed.invalidRowCount > 0)
                        '${parsed.invalidRowCount} invalid row${parsed.invalidRowCount == 1 ? '' : 's'} ignored',
                    ].join(' · '),
                    style: AppTheme.monoDeltaStyle.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textTertiary,
                    ),
                  ),
                ),
              const SizedBox(height: AppTheme.space16),
              GlassActionButton(
                height: AppTheme.minTouchTarget,
                onPressed: (_importing ||
                        (selection.toInsert.isEmpty &&
                            !(_updateMismatchedPenalties &&
                                selection.penaltyUpdates.isNotEmpty) &&
                            !(_includeLearnData && _hasLearnInBackup) &&
                            !(_applyProfile && _profileDiffers)))
                    ? null
                    : _confirmImport,
                child: Text(
                  _importing
                      ? 'Importing…'
                      : (selection.toInsert.isNotEmpty ||
                              (!_hasLearnInBackup &&
                                  !(_applyProfile && _profileDiffers) &&
                                  !(_updateMismatchedPenalties &&
                                      selection.penaltyUpdates.isNotEmpty))
                          ? 'Import ${selection.toInsert.length} ${selection.toInsert.length == 1 ? 'solve' : 'solves'}'
                          : 'Apply backup'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ImportExtraToggleRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  const _ImportExtraToggleRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selected,
    this.enabled = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.65,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(14),
          child: GlassPanel(
            borderRadius: 14,
            tone: selected ? GlassTone.mint : GlassTone.neutral,
            emphasized: selected,
            diagonalSheen: false,
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.space12,
              vertical: 10,
            ),
            child: Row(
              children: [
                CornerCutIcon(
                  selected
                      ? CornerCutIconType.check
                      : CornerCutIconType.info,
                  size: 18,
                  color: selected ? AppTheme.primary : AppTheme.textMuted,
                ),
                const SizedBox(width: AppTheme.space12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTheme.bodyStyle.copyWith(
                          fontSize: 13.5,
                          color: selected
                              ? AppTheme.primary
                              : AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.labelStyle.copyWith(
                          fontSize: 11.5,
                          color: AppTheme.textTertiary,
                        ),
                      ),
                    ],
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

class _ImportSessionRow extends StatelessWidget {
  final ParsedSessionSummary session;
  final WcaEvent? mappedEvent;
  final bool selected;
  final int newCount;
  final VoidCallback onToggle;
  final VoidCallback onChangeEvent;

  const _ImportSessionRow({
    required this.session,
    required this.mappedEvent,
    required this.selected,
    required this.newCount,
    required this.onToggle,
    required this.onChangeEvent,
  });

  @override
  Widget build(BuildContext context) {
    final event = mappedEvent;
    final isMapped = event != null;
    final active = selected && isMapped;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(14),
        child: GlassPanel(
          borderRadius: 14,
          tone: active
              ? GlassTone.mint
              : (isMapped ? GlassTone.neutral : GlassTone.amber),
          emphasized: active,
          diagonalSheen: false,
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.space12,
            vertical: 10,
          ),
          child: Row(
            children: [
              // Selection check dot
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active ? AppTheme.primary : Colors.transparent,
                  border: Border.all(
                    color: active ? AppTheme.primary : AppTheme.borderStrong,
                    width: 1.5,
                  ),
                ),
                child: active
                    ? const Center(
                        child: CornerCutIcon(
                          CornerCutIconType.check,
                          size: 11,
                          color: AppTheme.onPrimary,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: AppTheme.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.bodyStyle.copyWith(fontSize: 13.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isMapped
                          ? '$newCount new · ${session.solveCount} total'
                          : '${session.solveCount} solves · tap to assign puzzle',
                      style: AppTheme.monoDeltaStyle.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        color: isMapped
                            ? AppTheme.textTertiary
                            : AppTheme.inspection,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTheme.space8),
              // Target puzzle badge (tappable to override / assign)
              GestureDetector(
                onTap: onChangeEvent,
                child: GlassPanel(
                  borderRadius: 999,
                  tone: isMapped ? GlassTone.mint : GlassTone.amber,
                  diagonalSheen: false,
                  height: 30,
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (event != null) ...[
                        PuzzleGlyph(
                          event: event,
                          size: 12,
                          color: AppTheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          event.shortLabel,
                          style: AppTheme.monoDeltaStyle.copyWith(
                            fontSize: 10.5,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ] else
                        Text(
                          'Pick',
                          style: AppTheme.monoDeltaStyle.copyWith(
                            fontSize: 10.5,
                            color: AppTheme.inspection,
                          ),
                        ),
                      const SizedBox(width: 2),
                      CornerCutIcon(
                        CornerCutIconType.chevronDown,
                        size: 11,
                        color: isMapped
                            ? AppTheme.primary
                            : AppTheme.inspection,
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
