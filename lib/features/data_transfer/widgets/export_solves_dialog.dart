import 'package:cornercut/core/models/wca_event.dart';
import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/widgets/cornercut_icons.dart';
import 'package:cornercut/core/widgets/cornercut_toast.dart';
import 'package:cornercut/core/widgets/event_picker_sheet.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/data/models/alg_progress.dart';
import 'package:cornercut/data/models/profile.dart';
import 'package:cornercut/data/models/solve.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/features/data_transfer/data/transfer_file_service.dart';
import 'package:cornercut/features/data_transfer/domain/solve_exporters.dart';
import 'package:cornercut/features/data_transfer/domain/transfer_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the frosted-glass export dialog letting the user pick a format and
/// choose specific puzzles (with `Select all` / `Deselect all`).
Future<void> showExportSolvesDialog(BuildContext context) async {
  final savedPath = await showDialog<String>(
    context: context,
    barrierColor: const Color(0xBA06080A),
    builder: (_) => const _ExportSolvesDialog(),
  );
  if (savedPath == null || !context.mounted) {
    return;
  }
  CornerCutToast.show(
    context,
    message: 'Saved to $savedPath',
    tone: CornerCutToastTone.info,
    icon: CornerCutIconType.exportData,
    duration: const Duration(milliseconds: 3600),
  );
}

class _ExportSolvesDialog extends ConsumerStatefulWidget {
  const _ExportSolvesDialog();

  @override
  ConsumerState<_ExportSolvesDialog> createState() =>
      _ExportSolvesDialogState();
}

class _ExportSolvesDialogState extends ConsumerState<_ExportSolvesDialog> {
  ExportFormat _format = ExportFormat.cornerCutJson;
  bool _loading = true;
  bool _busy = false;
  List<Solve> _allSolves = const [];
  List<AlgProgress> _learnProgress = const [];
  List<CustomAlg> _customAlgs = const [];
  Profile? _profile;
  bool _includeLearn = true;
  bool _includeProfile = true;
  Map<String, int> _countsByEvent = const {};
  final Set<String> _selectedEvents = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final solves = await ref.read(solveRepositoryProvider).getAllActiveSolves();
    final algRepo = ref.read(algRepositoryProvider);
    final learnProgress = await algRepo.getAllProgress();
    final customAlgs = await algRepo.getAllActiveCustomAlgs();
    final profile = await ref.read(profileRepositoryProvider).getProfile();
    if (!mounted) {
      return;
    }
    final counts = <String, int>{};
    for (final s in solves) {
      counts[s.event] = (counts[s.event] ?? 0) + 1;
    }
    setState(() {
      _allSolves = solves;
      _learnProgress = learnProgress;
      _customAlgs = customAlgs;
      _profile = profile;
      _includeLearn = learnProgress.isNotEmpty || customAlgs.isNotEmpty;
      _countsByEvent = counts;
      _selectedEvents
        ..clear()
        ..addAll(counts.keys);
      _loading = false;
    });
  }

  void _toggleSelectAll() {
    final allKeys = _countsByEvent.keys.toSet();
    final allSelected =
        allKeys.isNotEmpty && allKeys.every(_selectedEvents.contains);
    setState(() {
      if (allSelected) {
        _selectedEvents.clear();
      } else {
        _selectedEvents
          ..clear()
          ..addAll(allKeys);
      }
    });
  }

  List<Solve> get _selectedSolves {
    return _allSolves
        .where((s) => _selectedEvents.contains(s.event))
        .toList(growable: false);
  }

  bool get _hasLearnData =>
      _learnProgress.isNotEmpty || _customAlgs.isNotEmpty;

  bool get _canExport {
    final solves = _selectedSolves;
    if (_format == ExportFormat.cornerCutJson) {
      return solves.isNotEmpty ||
          (_includeLearn && _hasLearnData) ||
          (_includeProfile && _profile != null);
    }
    return solves.isNotEmpty;
  }

  Future<void> _runExport({required bool share}) async {
    final solves = _selectedSolves;
    if (_busy || !_canExport) {
      return;
    }
    setState(() => _busy = true);
    final fileService = ref.read(transferFileServiceProvider);

    try {
      final now = DateTime.now();
      final isJson = _format == ExportFormat.cornerCutJson;
      final content = exportSolves(
        solves,
        _format,
        exportedAt: now.toUtc(),
        learnProgress: (isJson && _includeLearn) ? _learnProgress : const [],
        customAlgs: (isJson && _includeLearn) ? _customAlgs : const [],
        profile: (isJson && _includeProfile) ? _profile : null,
      );
      final fileName = buildExportFileName(
        _format,
        exportedAt: now,
        selectedEvents: _selectedEvents,
      );
      final mimeType = mimeTypeForExportFormat(_format);

      if (share) {
        await fileService.shareExportFile(
          fileName: fileName,
          content: content,
          mimeType: mimeType,
        );
        if (mounted) {
          Navigator.of(context).pop();
        }
      } else {
        final savedPath = await fileService.saveExportFile(
          fileName: fileName,
          content: content,
          mimeType: mimeType,
        );
        if (savedPath != null && mounted) {
          Navigator.of(context).pop(savedPath);
        }
      }
    } catch (error) {
      if (mounted) {
        CornerCutToast.show(
          context,
          message: 'Export failed: $error',
          tone: CornerCutToastTone.danger,
          icon: CornerCutIconType.warning,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final allKeys = _countsByEvent.keys.toList()
      ..sort((a, b) => (_countsByEvent[b] ?? 0).compareTo(_countsByEvent[a] ?? 0));
    final allSelected =
        allKeys.isNotEmpty && allKeys.every(_selectedEvents.contains);
    final selectedCount = _selectedSolves.length;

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
        mintBottomRim: true,
        constraints: BoxConstraints(
          maxWidth: 440,
          maxHeight: MediaQuery.sizeOf(context).height * 0.82,
        ),
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text('Export solves', style: AppTheme.titleStyle)),
                GlassIconButton(
                  icon: CornerCutIconType.close,
                  tooltip: 'Close',
                  visualSize: 34,
                  iconSize: 15,
                  color: AppTheme.textMuted,
                  onPressed: () {
                    if (!_busy) {
                      Navigator.of(context).pop();
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space12),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppTheme.space24),
                child: Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: AppTheme.primary,
                  ),
                ),
              )
            else if (_allSolves.isEmpty && !_hasLearnData && _profile == null) ...[
              GlassPanel(
                borderRadius: 14,
                diagonalSheen: false,
                padding: const EdgeInsets.all(AppTheme.space24),
                child: Text(
                  'No solves to export yet. Complete a solve first.',
                  textAlign: TextAlign.center,
                  style: AppTheme.labelStyle,
                ),
              ),
              const SizedBox(height: AppTheme.space16),
              GlassActionButton(
                height: AppTheme.minTouchTarget,
                tone: GlassTone.neutral,
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ] else ...[
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. Puzzle selection with Select all / Deselect all
                      if (_allSolves.isNotEmpty) ...[
                        Row(
                          children: [
                            Text(
                              'PUZZLES',
                              style: AppTheme.sectionLabelStyle.copyWith(
                                fontSize: 10.5,
                                color: AppTheme.textTertiary,
                              ),
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: _toggleSelectAll,
                              style: TextButton.styleFrom(
                                minimumSize: const Size(0, 32),
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                              ),
                              child: Text(
                                allSelected ? 'Deselect all' : 'Select all',
                                style: AppTheme.labelStyle.copyWith(
                                  fontSize: 12,
                                  color: AppTheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppTheme.space4),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final eventId in allKeys)
                              _ExportEventChip(
                                event: WcaEvent.fromId(eventId),
                                count: _countsByEvent[eventId] ?? 0,
                                selected: _selectedEvents.contains(eventId),
                                onTap: () {
                                  setState(() {
                                    if (_selectedEvents.contains(eventId)) {
                                      _selectedEvents.remove(eventId);
                                    } else {
                                      _selectedEvents.add(eventId);
                                    }
                                  });
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: AppTheme.space16),
                      ],

                      // 2. Format selection
                      Text(
                        'FORMAT',
                        style: AppTheme.sectionLabelStyle.copyWith(
                          fontSize: 10.5,
                          color: AppTheme.textTertiary,
                        ),
                      ),
                      const SizedBox(height: AppTheme.space8),
                      for (final fmt in ExportFormat.values) ...[
                        _ExportFormatTile(
                          format: fmt,
                          selected: _format == fmt,
                          onTap: () => setState(() => _format = fmt),
                        ),
                        const SizedBox(height: AppTheme.space8),
                      ],

                      // 3. Extra backup sections (CornerCut JSON v2 only)
                      if (_format == ExportFormat.cornerCutJson) ...[
                        const SizedBox(height: AppTheme.space8),
                        Text(
                          'ALSO INCLUDE',
                          style: AppTheme.sectionLabelStyle.copyWith(
                            fontSize: 10.5,
                            color: AppTheme.textTertiary,
                          ),
                        ),
                        const SizedBox(height: AppTheme.space8),
                        if (_hasLearnData) ...[
                          _BackupOptionRow(
                            key: const ValueKey('export_include_learn'),
                            title: 'Learn progress & custom algs',
                            subtitle:
                                '${_learnProgress.length} ${_learnProgress.length == 1 ? 'case' : 'cases'} · ${_customAlgs.length} custom ${_customAlgs.length == 1 ? 'alg' : 'algs'}',
                            selected: _includeLearn,
                            onTap: () =>
                                setState(() => _includeLearn = !_includeLearn),
                          ),
                          const SizedBox(height: AppTheme.space8),
                        ],
                        if (_profile != null)
                          _BackupOptionRow(
                            key: const ValueKey('export_include_profile'),
                            title: 'Profile name & handle',
                            subtitle:
                                '${_profile!.displayName} (${_profile!.handle}) · photos excluded',
                            selected: _includeProfile,
                            onTap: () => setState(
                              () => _includeProfile = !_includeProfile,
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.space8),
              Text(
                '$selectedCount ${selectedCount == 1 ? 'solve' : 'solves'} selected across ${_selectedEvents.length} ${_selectedEvents.length == 1 ? 'puzzle' : 'puzzles'}',
                textAlign: TextAlign.center,
                style: AppTheme.monoDeltaStyle.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textTertiary,
                ),
              ),
              const SizedBox(height: AppTheme.space12),
              Row(
                children: [
                  Expanded(
                    child: GlassActionButton(
                      height: AppTheme.minTouchTarget,
                      tone: GlassTone.neutral,
                      onPressed: (_busy || !_canExport)
                          ? null
                          : () => _runExport(share: false),
                      child: const Text('Save'),
                    ),
                  ),
                  const SizedBox(width: AppTheme.space8),
                  Expanded(
                    child: GlassActionButton(
                      height: AppTheme.minTouchTarget,
                      onPressed: (_busy || !_canExport)
                          ? null
                          : () => _runExport(share: true),
                      child: const Text('Share'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BackupOptionRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _BackupOptionRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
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
                selected ? CornerCutIconType.check : CornerCutIconType.info,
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
    );
  }
}

class _ExportEventChip extends StatelessWidget {
  final WcaEvent event;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _ExportEventChip({
    required this.event,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: GlassPanel(
          borderRadius: 12,
          tone: selected ? GlassTone.mint : GlassTone.neutral,
          emphasized: selected,
          diagonalSheen: false,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PuzzleGlyph(
                event: event,
                size: 13,
                color: selected ? AppTheme.primary : AppTheme.textMuted,
              ),
              const SizedBox(width: 5),
              Text(
                event.shortLabel,
                style: AppTheme.monoDeltaStyle.copyWith(
                  fontSize: 11.5,
                  color: selected ? AppTheme.textPrimary : AppTheme.textMuted,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                '$count',
                style: AppTheme.monoDeltaStyle.copyWith(
                  fontSize: 10.5,
                  color: selected ? AppTheme.primary : AppTheme.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExportFormatTile extends StatelessWidget {
  final ExportFormat format;
  final bool selected;
  final VoidCallback onTap;

  const _ExportFormatTile({
    required this.format,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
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
                CornerCutIconType.fileCode,
                size: 18,
                color: selected ? AppTheme.primary : AppTheme.textMuted,
              ),
              const SizedBox(width: AppTheme.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            format.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.bodyStyle.copyWith(
                              fontSize: 13.5,
                              color: selected
                                  ? AppTheme.primary
                                  : AppTheme.textPrimary,
                            ),
                          ),
                        ),
                        if (format.recommended) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.mintWash,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              'BEST',
                              style: AppTheme.monoDeltaStyle.copyWith(
                                fontSize: 8.5,
                                color: AppTheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      format.description,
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
    );
  }
}
