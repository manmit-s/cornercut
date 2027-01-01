import 'dart:async';

import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/widgets/cornercut_icons.dart';
import 'package:cornercut/core/widgets/cornercut_toast.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/data/models/alg_progress.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/features/learn/domain/alg_cube_state.dart';
import 'package:cornercut/features/learn/domain/built_in_alg.dart';
import 'package:cornercut/features/learn/domain/f2l_cases.dart';
import 'package:cornercut/features/learn/domain/oll_cases.dart';
import 'package:cornercut/features/learn/domain/pll_cases.dart';
import 'package:cornercut/features/learn/learn_providers.dart';
import 'package:cornercut/features/learn/widgets/alg_case_diagram.dart';
import 'package:cornercut/features/learn/widgets/alg_editor_dialog.dart';
import 'package:cornercut/features/timer/domain/cube_net_state.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Opens a PLL case's detail sheet as a frosted floating dialog.
Future<void> showAlgCaseSheet(BuildContext context, PllCase pllCase) {
  return showDialog<void>(
    context: context,
    barrierColor: const Color(0xB807090A),
    builder: (dialogContext) {
      final maxHeight = MediaQuery.sizeOf(dialogContext).height * 0.88;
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
          constraints: BoxConstraints(maxWidth: 420, maxHeight: maxHeight),
          child: AlgCaseSheet(pllCase: pllCase),
        ),
      );
    },
  );
}

/// Opens an OLL case's detail sheet as a frosted floating dialog.
Future<void> showOllCaseSheet(BuildContext context, OllCase ollCase) {
  return showDialog<void>(
    context: context,
    barrierColor: const Color(0xB807090A),
    builder: (dialogContext) {
      final maxHeight = MediaQuery.sizeOf(dialogContext).height * 0.88;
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
          constraints: BoxConstraints(maxWidth: 420, maxHeight: maxHeight),
          child: AlgCaseSheet(ollCase: ollCase),
        ),
      );
    },
  );
}

/// Opens an F2L case's detail sheet as a frosted floating dialog.
Future<void> showF2lCaseSheet(BuildContext context, F2lCase f2lCase) {
  return showDialog<void>(
    context: context,
    barrierColor: const Color(0xB807090A),
    builder: (dialogContext) {
      final maxHeight = MediaQuery.sizeOf(dialogContext).height * 0.88;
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
          constraints: BoxConstraints(maxWidth: 420, maxHeight: maxHeight),
          child: AlgCaseSheet(f2lCase: f2lCase),
        ),
      );
    },
  );
}

/// Detail sheet for one algorithm case: diagram, learning status, algorithm
/// variants (built-in + custom), live validation warnings, and notes.
class AlgCaseSheet extends ConsumerStatefulWidget {
  final PllCase? pllCase;
  final OllCase? ollCase;
  final F2lCase? f2lCase;

  const AlgCaseSheet({
    super.key,
    this.pllCase,
    this.ollCase,
    this.f2lCase,
  }) : assert(
          (pllCase != null ? 1 : 0) +
                  (ollCase != null ? 1 : 0) +
                  (f2lCase != null ? 1 : 0) ==
              1,
          'Provide exactly one of pllCase, ollCase, or f2lCase.',
        );

  @override
  ConsumerState<AlgCaseSheet> createState() => _AlgCaseSheetState();
}

class _AlgCaseSheetState extends ConsumerState<AlgCaseSheet> {
  late final TextEditingController _noteController;
  bool _noteInitialized = false;
  bool _noteDirty = false;
  String? _syncedNote;

  bool get _isOll => widget.ollCase != null;
  bool get _isF2l => widget.f2lCase != null;
  String get _caseId => _isF2l
      ? widget.f2lCase!.id
      : (_isOll ? widget.ollCase!.id : widget.pllCase!.id);
  String get _caseLabel => _isF2l
      ? widget.f2lCase!.label
      : (_isOll ? widget.ollCase!.label : widget.pllCase!.label);
  String get _groupLabel => _isF2l
      ? f2lGroupLabel(widget.f2lCase!.group)
      : (_isOll
            ? ollGroupLabel(widget.ollCase!.group)
            : pllGroupLabel(widget.pllCase!.group));
  String get _standardAlgorithm => _isF2l
      ? widget.f2lCase!.standardAlgorithm
      : (_isOll
            ? widget.ollCase!.standardAlgorithm
            : widget.pllCase!.standardAlgorithm);
  List<BuiltInAlg> get _builtInOptions => _isF2l
      ? widget.f2lCase!.allBuiltInAlgorithms
      : (_isOll
            ? widget.ollCase!.allBuiltInAlgorithms
            : widget.pllCase!.allBuiltInAlgorithms);
  CubeNetState get _expectedState => _isF2l
      ? widget.f2lCase!.expectedState
      : (_isOll ? widget.ollCase!.expectedState : widget.pllCase!.expectedState);

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController();
    unawaited(_loadInitialNote());
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialNote() async {
    final progress =
        await ref.read(algRepositoryProvider).getProgress(_caseId);
    if (!mounted) {
      return;
    }
    _applyNoteFromProgress(progress.note);
  }

  void _applyNoteFromProgress(String? note) {
    if (_noteDirty) {
      return;
    }
    if (_noteInitialized && note == _syncedNote) {
      return;
    }
    _noteInitialized = true;
    _syncedNote = note;
    final text = note ?? '';
    if (_noteController.text != text) {
      _noteController.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
  }

  Future<void> _runAction(
    Future<void> Function() action, {
    String? failureMessage,
  }) async {
    try {
      await action();
    } catch (_) {
      if (!mounted) {
        return;
      }
      CornerCutToast.show(
        context,
        message: failureMessage ?? "Couldn't save change. Try again.",
        tone: CornerCutToastTone.danger,
        icon: CornerCutIconType.warning,
      );
    }
  }

  Future<void> _setStatus(AlgProgressStatus status) async {
    await _runAction(() async {
      await ref.read(algRepositoryProvider).setStatus(_caseId, status);
    });
  }

  Future<void> _saveNote() async {
    final raw = _noteController.text;
    final normalized = raw.trim().isEmpty ? null : raw.trim();
    await _runAction(
      () async {
        await ref.read(algRepositoryProvider).setNote(_caseId, raw);
        if (!mounted) {
          return;
        }
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() {
          _noteDirty = false;
          _noteInitialized = true;
          _syncedNote = normalized;
          if (_noteController.text != (normalized ?? '')) {
            _noteController.value = TextEditingValue(
              text: normalized ?? '',
              selection: TextSelection.collapsed(
                offset: (normalized ?? '').length,
              ),
            );
          }
        });
        CornerCutToast.show(
          context,
          message: 'Note saved',
          tone: CornerCutToastTone.info,
          icon: CornerCutIconType.check,
          duration: const Duration(milliseconds: 1800),
        );
      },
      failureMessage: "Couldn't save note. Try again.",
    );
  }

  Future<void> _copyAlgorithm(String algorithm) async {
    await Clipboard.setData(ClipboardData(text: algorithm));
    if (!mounted) {
      return;
    }
    CornerCutToast.show(
      context,
      message: 'Algorithm copied',
      tone: CornerCutToastTone.info,
      icon: CornerCutIconType.copy,
      duration: const Duration(milliseconds: 1800),
    );
  }

  Future<void> _selectBuiltIn([String? algId]) async {
    await _runAction(
      () => ref.read(algRepositoryProvider).selectAlg(_caseId, algId),
    );
  }

  Future<void> _selectCustom(CustomAlg custom) async {
    await _runAction(
      () => ref.read(algRepositoryProvider).selectAlg(_caseId, custom.id),
    );
  }

  Future<void> _addCustom() async {
    final algorithm = await showAlgEditorDialog(
      context,
      pllCase: widget.pllCase,
      ollCase: widget.ollCase,
      f2lCase: widget.f2lCase,
      title: 'Add custom algorithm',
    );
    if (algorithm == null || !mounted) {
      return;
    }
    await _runAction(
      () async {
        final repo = ref.read(algRepositoryProvider);
        final created = await repo.addCustomAlg(
          caseId: _caseId,
          algorithm: algorithm,
        );
        await repo.selectAlg(_caseId, created.id);
        if (mounted) {
          CornerCutToast.show(
            context,
            message: 'Custom algorithm saved',
            tone: CornerCutToastTone.info,
            icon: CornerCutIconType.check,
            duration: const Duration(milliseconds: 1800),
          );
        }
      },
      failureMessage: "Couldn't add custom algorithm. Try again.",
    );
  }

  Future<void> _customizeBuiltIn([String? sourceAlgorithm]) async {
    final algorithm = await showAlgEditorDialog(
      context,
      pllCase: widget.pllCase,
      ollCase: widget.ollCase,
      f2lCase: widget.f2lCase,
      title: 'Customize $_caseLabel',
      initialAlgorithm: sourceAlgorithm ?? _standardAlgorithm,
    );
    if (algorithm == null || !mounted) {
      return;
    }
    await _runAction(
      () async {
        final repo = ref.read(algRepositoryProvider);
        final created = await repo.addCustomAlg(
          caseId: _caseId,
          algorithm: algorithm,
        );
        await repo.selectAlg(_caseId, created.id);
        if (mounted) {
          CornerCutToast.show(
            context,
            message: 'Custom algorithm saved',
            tone: CornerCutToastTone.info,
            icon: CornerCutIconType.check,
            duration: const Duration(milliseconds: 1800),
          );
        }
      },
      failureMessage: "Couldn't save custom algorithm. Try again.",
    );
  }

  Future<void> _editCustom(CustomAlg custom) async {
    final algorithm = await showAlgEditorDialog(
      context,
      pllCase: widget.pllCase,
      ollCase: widget.ollCase,
      f2lCase: widget.f2lCase,
      title: 'Edit custom algorithm',
      initialAlgorithm: custom.algorithm,
    );
    if (algorithm == null || !mounted) {
      return;
    }
    await _runAction(
      () async {
        final updated = await ref
            .read(algRepositoryProvider)
            .updateCustomAlg(custom.id, algorithm);
        if (updated == null) {
          return;
        }
        if (mounted) {
          CornerCutToast.show(
            context,
            message: 'Algorithm updated',
            tone: CornerCutToastTone.info,
            icon: CornerCutIconType.check,
            duration: const Duration(milliseconds: 1800),
          );
        }
      },
      failureMessage: "Couldn't update algorithm. Try again.",
    );
  }

  Future<void> _deleteCustom(CustomAlg custom) async {
    final repo = ref.read(algRepositoryProvider);
    DeletedCustomAlg? deleted;
    await _runAction(
      () async {
        deleted = await repo.softDeleteCustomAlg(custom.id);
      },
      failureMessage: "Couldn't delete algorithm. Try again.",
    );
    final snapshot = deleted;
    if (!mounted || snapshot == null) {
      return;
    }
    CornerCutToast.show(
      context,
      message: 'Custom algorithm deleted',
      tone: CornerCutToastTone.danger,
      actionLabel: 'Undo',
      onAction: () {
        unawaited(
          repo.restoreCustomAlg(
            snapshot.id,
            restoreSelection: snapshot.wasSelected,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final progressMap =
        ref.watch(algProgressMapProvider).value ??
        const <String, AlgProgress>{};
    ref.listen<AsyncValue<Map<String, AlgProgress>>>(
      algProgressMapProvider,
      (_, next) {
        _applyNoteFromProgress(next.value?[_caseId]?.note);
      },
    );

    final allCustom = ref.watch(customAlgsProvider).value ?? const <CustomAlg>[];
    final progress = progressMap[_caseId] ?? AlgProgress.empty(_caseId);
    final customForCase = allCustom
        .where((custom) => custom.caseId == _caseId)
        .toList();
    final resolved = _isF2l
        ? resolveF2lAlgForCase(
            f2lCase: widget.f2lCase!,
            progress: progress,
            customAlgs: customForCase,
          )
        : (_isOll
              ? resolveOllAlgForCase(
                  ollCase: widget.ollCase!,
                  progress: progress,
                  customAlgs: customForCase,
                )
              : resolveAlgForCase(
                  pllCase: widget.pllCase!,
                  progress: progress,
                  customAlgs: customForCase,
                ));
    final validation = _isF2l
        ? AlgCubeState.validateF2lAlgorithm(
            algorithm: resolved.algorithm,
            expectedState: _expectedState,
          )
        : (_isOll
              ? AlgCubeState.validateOllAlgorithm(
                  algorithm: resolved.algorithm,
                  expectedState: _expectedState,
                )
              : AlgCubeState.validateAlgorithm(
                  algorithm: resolved.algorithm,
                  expectedState: _expectedState,
                ));

    String? selectedWarning;
    if (resolved.isCustom) {
      if (!validation.isValidSyntax) {
        selectedWarning =
            validation.error ?? 'Invalid custom algorithm notation.';
      } else if (!validation.solvesCase) {
        selectedWarning =
            validation.warning ?? 'This custom algorithm does not solve this case.';
      }
    }

    return SafeArea(
      child: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(AppTheme.screenPadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 40),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GlassPanel(
                        borderRadius: 14,
                        tone: GlassTone.mint,
                        emphasized: true,
                        diagonalSheen: false,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        child: Text(
                          _caseLabel,
                          key: const ValueKey('case_sheet_title'),
                          style: AppTheme.titleStyle.copyWith(
                            fontSize: 26,
                            color: AppTheme.primary,
                            height: 1.0,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTheme.space12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isF2l
                                  ? 'F2L CASE'
                                  : (_isOll ? 'OLL CASE' : 'PLL CASE'),
                              style: AppTheme.sectionLabelStyle.copyWith(
                                fontSize: 10,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _groupLabel,
                              style: AppTheme.bodyStyle.copyWith(fontSize: 15),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _isF2l
                                  ? 'Solve FR pair without breaking cross or slots.'
                                  : (_isOll
                                        ? 'Orient yellow face while keeping F2L.'
                                        : 'Arrows show where pieces move to solve.'),
                              style: AppTheme.labelStyle.copyWith(
                                fontSize: 11.5,
                                color: AppTheme.textTertiary,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            const SizedBox(height: AppTheme.space12),
            Center(
              child: SizedBox(
                height: 176,
                child: _isF2l
                    ? F2lCaseDiagram(f2lCase: widget.f2lCase!)
                    : (_isOll
                          ? OllCaseDiagram(ollCase: widget.ollCase!)
                          : AlgCaseDiagram(pllCase: widget.pllCase!)),
              ),
            ),
            const SizedBox(height: AppTheme.space16),
            Text(
              'LEARNING STATUS',
              style: AppTheme.sectionLabelStyle.copyWith(fontSize: 10.5),
            ),
            const SizedBox(height: AppTheme.space8),
            Wrap(
              spacing: AppTheme.space8,
              runSpacing: AppTheme.space8,
              children: [
                _StatusPill(
                  key: const ValueKey('status_notStarted'),
                  label: 'Not started',
                  selected: progress.status == AlgProgressStatus.notStarted,
                  tone: GlassTone.neutral,
                  accent: AppTheme.textPrimary,
                  onTap: () => _setStatus(AlgProgressStatus.notStarted),
                ),
                _StatusPill(
                  key: const ValueKey('status_learning'),
                  label: 'Learning',
                  selected: progress.status == AlgProgressStatus.learning,
                  tone: GlassTone.amber,
                  accent: AppTheme.inspection,
                  onTap: () => _setStatus(AlgProgressStatus.learning),
                ),
                _StatusPill(
                  key: const ValueKey('status_mastered'),
                  label: 'Mastered',
                  selected: progress.status == AlgProgressStatus.mastered,
                  tone: GlassTone.mint,
                  accent: AppTheme.primary,
                  onTap: () => _setStatus(AlgProgressStatus.mastered),
                ),
              ],
            ),
            if (selectedWarning != null) ...[
              const SizedBox(height: AppTheme.space12),
              _WarningBanner(
                key: const ValueKey('selected_alg_warning'),
                tone: validation.isValidSyntax
                    ? GlassTone.amber
                    : GlassTone.coral,
                color: validation.isValidSyntax
                    ? AppTheme.inspection
                    : AppTheme.duel,
                message: selectedWarning,
              ),
            ],
            const SizedBox(height: AppTheme.space16),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppTheme.space8,
              runSpacing: AppTheme.space8,
              children: [
                Text(
                  'ALGORITHMS',
                  style: AppTheme.sectionLabelStyle.copyWith(fontSize: 10.5),
                ),
                GlassActionButton(
                  key: const ValueKey('add_custom_alg'),
                  expand: false,
                  height: 44,
                  borderRadius: 12,
                  tone: GlassTone.mint,
                  emphasized: false,
                  onPressed: _addCustom,
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CornerCutIcon(CornerCutIconType.bolt, size: 14),
                      SizedBox(width: 6),
                      Text('Add custom'),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space8),
            for (int i = 0; i < _builtInOptions.length; i++) ...[
              if (i > 0) const SizedBox(height: AppTheme.space8),
              _AlgorithmCard(
                key: _builtInOptions[i].isPrimary
                    ? const ValueKey('builtin_alg_card')
                    : ValueKey('builtin_alg_${_builtInOptions[i].id}'),
                title: _builtInOptions[i].isPrimary ? 'Built-in' : 'Alt $i',
                tag: _builtInOptions[i].tag,
                algorithm: _builtInOptions[i].algorithm,
                selected: !resolved.isCustom &&
                    resolved.builtInId == _builtInOptions[i].id,
                onSelect: () => _selectBuiltIn(_builtInOptions[i].id),
                actions: [
                  GlassIconButton(
                    key: _builtInOptions[i].isPrimary
                        ? const ValueKey('copy_builtin_alg')
                        : ValueKey('copy_builtin_alg_${_builtInOptions[i].id}'),
                    icon: CornerCutIconType.copy,
                    tooltip: _builtInOptions[i].isPrimary
                        ? 'Copy built-in algorithm'
                        : 'Copy alternative algorithm',
                    visualSize: 34,
                    iconSize: 15,
                    color: AppTheme.textMuted,
                    onPressed: () =>
                        _copyAlgorithm(_builtInOptions[i].algorithm),
                  ),
                  GlassIconButton(
                    key: _builtInOptions[i].isPrimary
                        ? const ValueKey('customize_builtin_alg')
                        : ValueKey(
                            'customize_builtin_alg_${_builtInOptions[i].id}',
                          ),
                    icon: CornerCutIconType.edit,
                    tooltip: _builtInOptions[i].isPrimary
                        ? 'Customize built-in algorithm'
                        : 'Customize alternative algorithm',
                    visualSize: 34,
                    iconSize: 15,
                    color: AppTheme.textMuted,
                    onPressed: () =>
                        _customizeBuiltIn(_builtInOptions[i].algorithm),
                  ),
                ],
              ),
            ],
            for (int i = 0; i < customForCase.length; i++) ...[
              const SizedBox(height: AppTheme.space8),
              _AlgorithmCard(
                key: ValueKey('custom_alg_${customForCase[i].id}'),
                title: 'Custom ${i + 1}',
                algorithm: customForCase[i].algorithm,
                selected: resolved.custom?.id == customForCase[i].id,
                onSelect: () => _selectCustom(customForCase[i]),
                actions: [
                  GlassIconButton(
                    key: ValueKey('copy_custom_alg_${customForCase[i].id}'),
                    icon: CornerCutIconType.copy,
                    tooltip: 'Copy custom algorithm',
                    visualSize: 34,
                    iconSize: 15,
                    color: AppTheme.textMuted,
                    onPressed: () =>
                        _copyAlgorithm(customForCase[i].algorithm),
                  ),
                  GlassIconButton(
                    key: ValueKey('edit_custom_alg_${customForCase[i].id}'),
                    icon: CornerCutIconType.edit,
                    tooltip: 'Edit custom algorithm',
                    visualSize: 34,
                    iconSize: 15,
                    color: AppTheme.textMuted,
                    onPressed: () => _editCustom(customForCase[i]),
                  ),
                  GlassIconButton(
                    key: ValueKey('delete_custom_alg_${customForCase[i].id}'),
                    icon: CornerCutIconType.delete,
                    tooltip: 'Delete custom algorithm',
                    visualSize: 34,
                    iconSize: 15,
                    color: AppTheme.duel,
                    onPressed: () => _deleteCustom(customForCase[i]),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppTheme.space16),
            Text(
              'NOTES',
              style: AppTheme.sectionLabelStyle.copyWith(fontSize: 10.5),
            ),
            const SizedBox(height: AppTheme.space8),
            TextField(
              key: const ValueKey('alg_note_field'),
              controller: _noteController,
              minLines: 2,
              maxLines: 4,
              style: AppTheme.bodyStyle.copyWith(fontSize: 14),
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) {
                _noteDirty = true;
              },
              decoration: glassInputDecoration(
                hintText: 'Add a trigger, setup, or memory cue…',
              ),
            ),
            const SizedBox(height: AppTheme.space8),
            GlassActionButton(
              key: const ValueKey('save_note_button'),
              height: AppTheme.minTouchTarget,
              tone: GlassTone.neutral,
              emphasized: false,
              onPressed: _saveNote,
              child: const Text('Save note'),
            ),
              ],
            ),
          ),
          Positioned(
            top: AppTheme.space12,
            right: AppTheme.space12,
            child: GlassIconButton(
              icon: CornerCutIconType.close,
              tooltip: 'Close',
              visualSize: 36,
              iconSize: 16,
              color: AppTheme.textMuted,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final bool selected;
  final GlassTone tone;
  final Color accent;
  final VoidCallback onTap;

  const _StatusPill({
    super.key,
    required this.label,
    required this.selected,
    required this.tone,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: GlassPanel(
            borderRadius: 12,
            tone: selected ? tone : GlassTone.neutral,
            emphasized: selected,
            diagonalSheen: false,
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.space12 + 2,
            ),
            child: Center(
              widthFactor: 1,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: AppTheme.labelStyle.copyWith(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? accent : AppTheme.textMuted,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WarningBanner extends StatelessWidget {
  final GlassTone tone;
  final Color color;
  final String message;

  const _WarningBanner({
    super.key,
    required this.tone,
    required this.color,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      borderRadius: 12,
      tone: tone,
      diagonalSheen: false,
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.space12,
        vertical: 10,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: CornerCutIcon(
              CornerCutIconType.warning,
              size: 16,
              color: color,
            ),
          ),
          const SizedBox(width: AppTheme.space8),
          Expanded(
            child: Text(
              message,
              style: AppTheme.labelStyle.copyWith(
                color: color,
                fontSize: 12,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AlgorithmCard extends StatelessWidget {
  final String title;
  final String? tag;
  final String algorithm;
  final bool selected;
  final VoidCallback onSelect;
  final List<Widget> actions;

  const _AlgorithmCard({
    super.key,
    required this.title,
    this.tag,
    required this.algorithm,
    required this.selected,
    required this.onSelect,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onSelect,
        child: GlassPanel(
          borderRadius: 14,
          tone: selected ? GlassTone.mint : GlassTone.neutral,
          emphasized: selected,
          diagonalSheen: false,
          padding: const EdgeInsets.fromLTRB(
            AppTheme.space12,
            AppTheme.space8,
            AppTheme.space8,
            AppTheme.space12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? AppTheme.primary : Colors.transparent,
                      border: Border.all(
                        color: selected
                            ? AppTheme.primary
                            : AppTheme.borderStrong,
                        width: 1.5,
                      ),
                    ),
                    child: selected
                        ? const Center(
                            child: CornerCutIcon(
                              CornerCutIconType.check,
                              size: 11,
                              color: AppTheme.onPrimary,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: AppTheme.space8),
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.labelStyle.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: selected
                                  ? AppTheme.primary
                                  : AppTheme.textPrimary,
                            ),
                          ),
                        ),
                        if (tag != null && tag!.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppTheme.mintWash
                                  : AppTheme.surfaceRaised,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: selected
                                    ? AppTheme.primary.withValues(alpha: 0.45)
                                    : AppTheme.borderStrong,
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              tag!,
                              maxLines: 1,
                              style: AppTheme.monoDeltaStyle.copyWith(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                                color: selected
                                    ? AppTheme.primary
                                    : AppTheme.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  ...actions,
                ],
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(right: AppTheme.space4),
                child: Text(
                  algorithm,
                  style: AppTheme.monoDeltaStyle.copyWith(
                    fontSize: 13,
                    height: 1.45,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textPrimary,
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
