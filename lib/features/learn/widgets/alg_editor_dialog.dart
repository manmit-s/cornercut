import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/widgets/cornercut_icons.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/features/learn/domain/alg_cube_state.dart';
import 'package:cornercut/features/learn/domain/f2l_cases.dart';
import 'package:cornercut/features/learn/domain/oll_cases.dart';
import 'package:cornercut/features/learn/domain/pll_cases.dart';
import 'package:cornercut/features/learn/learn_providers.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the algorithm editor dialog and returns the normalized algorithm
/// string, or `null` if the user cancelled.
Future<String?> showAlgEditorDialog(
  BuildContext context, {
  PllCase? pllCase,
  OllCase? ollCase,
  F2lCase? f2lCase,
  required String title,
  String initialAlgorithm = '',
}) {
  assert(
    (pllCase != null ? 1 : 0) +
            (ollCase != null ? 1 : 0) +
            (f2lCase != null ? 1 : 0) ==
        1,
    'Provide exactly one of pllCase, ollCase, or f2lCase.',
  );
  return showDialog<String>(
    context: context,
    barrierColor: const Color(0xB807090A),
    builder: (_) => AlgEditorDialog(
      pllCase: pllCase,
      ollCase: ollCase,
      f2lCase: f2lCase,
      title: title,
      initialAlgorithm: initialAlgorithm,
    ),
  );
}

/// Frosted editor for adding a custom algorithm or customizing a built-in one.
///
/// Syntax errors disable saving; valid algorithms that do not solve the case
/// show an amber warning but can still be saved.
class AlgEditorDialog extends StatefulWidget {
  final PllCase? pllCase;
  final OllCase? ollCase;
  final F2lCase? f2lCase;
  final String title;
  final String initialAlgorithm;

  const AlgEditorDialog({
    super.key,
    this.pllCase,
    this.ollCase,
    this.f2lCase,
    required this.title,
    this.initialAlgorithm = '',
  }) : assert(
          (pllCase != null ? 1 : 0) +
                  (ollCase != null ? 1 : 0) +
                  (f2lCase != null ? 1 : 0) ==
              1,
          'Provide exactly one of pllCase, ollCase, or f2lCase.',
        );

  @override
  State<AlgEditorDialog> createState() => _AlgEditorDialogState();
}

class _AlgEditorDialogState extends State<AlgEditorDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialAlgorithm);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  AlgValidation? _validationFor(String raw) {
    if (raw.trim().isEmpty) {
      return null;
    }
    final f2l = widget.f2lCase;
    if (f2l != null) {
      return AlgCubeState.validateF2lAlgorithm(
        algorithm: raw,
        expectedState: f2l.expectedState,
      );
    }
    final oll = widget.ollCase;
    if (oll != null) {
      return AlgCubeState.validateOllAlgorithm(
        algorithm: raw,
        expectedState: oll.expectedState,
      );
    }
    return AlgCubeState.validateAlgorithm(
      algorithm: raw,
      expectedState: widget.pllCase!.expectedState,
    );
  }

  String get _subtitle {
    final f2l = widget.f2lCase;
    if (f2l != null) {
      return '${f2l.label} · ${f2lGroupLabel(f2l.group)}';
    }
    final oll = widget.ollCase;
    if (oll != null) {
      return '${oll.label} · ${ollGroupLabel(oll.group)}';
    }
    final pll = widget.pllCase!;
    return 'PLL ${pll.label} · ${pllGroupLabel(pll.group)}';
  }

  void _save(AlgValidation validation) {
    final normalized = validation.normalized;
    if (normalized == null || !validation.isValidSyntax) {
      return;
    }
    Navigator.of(context).pop(normalized);
  }

  @override
  Widget build(BuildContext context) {
    final validation = _validationFor(_controller.text);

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
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.screenPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.title, style: AppTheme.titleStyle),
                        const SizedBox(height: 4),
                        Text(
                          _subtitle,
                          style: AppTheme.monoDeltaStyle.copyWith(
                            color: AppTheme.primary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppTheme.space8),
                  GlassIconButton(
                    icon: CornerCutIconType.close,
                    tooltip: 'Close',
                    visualSize: 36,
                    iconSize: 16,
                    color: AppTheme.textMuted,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.space16),
              TextField(
                key: const ValueKey('alg_editor_field'),
                controller: _controller,
                autofocus: true,
                minLines: 2,
                maxLines: 4,
                autocorrect: false,
                enableSuggestions: false,
                style: AppTheme.monoBodyStyle.copyWith(
                  fontSize: 15,
                  height: 1.4,
                ),
                onChanged: (_) => setState(() {}),
                decoration: glassInputDecoration(
                  labelText: 'Algorithm',
                  hintText: "R U R' U' R' F R2 U' R' U' R U R' F'",
                  hintStyle: AppTheme.monoDeltaStyle.copyWith(
                    color: AppTheme.textTertiary,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.space12),
              if (validation == null)
                Text(
                  "Moves: U D L R F B, wide r/l/u/d/f/b (or Rw, Lw…), "
                  "slices M E S, rotations x y z, optional ' or 2. "
                  'Spaces and parentheses are ignored.',
                  style: AppTheme.labelStyle.copyWith(
                    fontSize: 11.5,
                    color: AppTheme.textTertiary,
                    height: 1.4,
                  ),
                )
              else if (!validation.isValidSyntax)
                _ValidationPanel(
                  key: const ValueKey('alg_validation_error'),
                  tone: GlassTone.coral,
                  color: AppTheme.duel,
                  icon: CornerCutIconType.warning,
                  message: validation.error ??
                      'Invalid algorithm notation for this case.',
                )
              else if (!validation.solvesCase)
                _ValidationPanel(
                  key: const ValueKey('alg_validation_warning'),
                  tone: GlassTone.amber,
                  color: AppTheme.inspection,
                  icon: CornerCutIconType.warning,
                  message: validation.warning ??
                      'Not solved: this algorithm does not solve this case '
                          '(even with a final U turn).',
                )
              else
                _ValidationPanel(
                  key: const ValueKey('alg_validation_ok'),
                  tone: GlassTone.mint,
                  color: AppTheme.primary,
                  icon: CornerCutIconType.check,
                  message: widget.ollCase != null
                      ? 'Orients this case.'
                      : 'Solves this case.',
                ),
              const SizedBox(height: AppTheme.space24),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Cancel'),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.space8),
                  Expanded(
                    flex: 2,
                    child: GlassActionButton(
                      key: const ValueKey('save_alg_button'),
                      height: AppTheme.minTouchTarget,
                      onPressed: validation != null && validation.isValidSyntax
                          ? () => _save(validation)
                          : null,
                      child: const Text('Save'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ValidationPanel extends StatelessWidget {
  final GlassTone tone;
  final Color color;
  final CornerCutIconType icon;
  final String message;

  const _ValidationPanel({
    super.key,
    required this.tone,
    required this.color,
    required this.icon,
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
            child: CornerCutIcon(icon, size: 16, color: color),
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
