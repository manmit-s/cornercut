import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/widgets/cornercut_icons.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/data/models/alg_progress.dart';
import 'package:cornercut/features/learn/domain/alg_cube_state.dart';
import 'package:cornercut/features/learn/domain/f2l_cases.dart';
import 'package:cornercut/features/learn/domain/oll_cases.dart';
import 'package:cornercut/features/learn/domain/pll_cases.dart';
import 'package:cornercut/features/learn/learn_providers.dart';
import 'package:cornercut/features/learn/widgets/alg_case_diagram.dart';
import 'package:cornercut/features/learn/widgets/alg_case_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// F2L algorithm browser: progress summary, search, group filters, and a
/// lazy responsive grid of all 41 cases with isometric diagrams.
class F2lSetScreen extends ConsumerStatefulWidget {
  const F2lSetScreen({super.key});

  @override
  ConsumerState<F2lSetScreen> createState() => _F2lSetScreenState();
}

class _F2lSetScreenState extends ConsumerState<F2lSetScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  F2lGroup? _group;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _group = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final progressMap =
        ref.watch(algProgressMapProvider).value ??
        const <String, AlgProgress>{};
    final allCustom = ref.watch(customAlgsProvider).value ?? const <CustomAlg>[];
    final summary = ref.watch(f2lProgressSummaryProvider);
    final filtered = filterF2lCases(
      f2lCases,
      group: _group,
      query: _query,
    );

    return AmbientBackdrop(
      topLeftMist: true,
      topRightMist: true,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          automaticallyImplyLeading: false,
          leadingWidth: 58,
          titleSpacing: 6,
          leading: Padding(
            padding: const EdgeInsets.only(left: 8),
            child: GlassIconButton(
              icon: CornerCutIconType.arrowBack,
              tooltip: 'Back',
              visualSize: 38,
              iconSize: 18,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          title: const Text('F2L'),
        ),
        body: SafeArea(
          bottom: true,
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppTheme.screenPadding,
                  AppTheme.space8,
                  AppTheme.screenPadding,
                  AppTheme.space8,
                ),
                sliver: SliverList.list(
                  children: [
                    _PllSummaryCard(
                      eyebrow: 'FIRST TWO LAYERS · FR SLOT',
                      summary: summary,
                    ),
                    const SizedBox(height: AppTheme.space12),
                    TextField(
                      key: const ValueKey('f2l_search_field'),
                      controller: _searchController,
                      onChanged: (value) => setState(() => _query = value),
                      textInputAction: TextInputAction.search,
                      style: AppTheme.bodyStyle.copyWith(fontSize: 14),
                      decoration: glassInputDecoration(
                        hintText: 'Search F2L number or algorithm',
                        prefixIcon: const Center(
                          widthFactor: 1,
                          child: Padding(
                            padding: EdgeInsets.only(left: 12, right: 8),
                            child: CornerCutIcon(
                              CornerCutIconType.search,
                              color: AppTheme.textTertiary,
                              size: 18,
                            ),
                          ),
                        ),
                        prefixIconConstraints: const BoxConstraints(
                          minWidth: 38,
                          minHeight: 38,
                        ),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                key: const ValueKey('clear_f2l_search'),
                                tooltip: 'Clear search',
                                icon: const CornerCutIcon(
                                  CornerCutIconType.close,
                                  size: 16,
                                  color: AppTheme.textMuted,
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: AppTheme.space12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _GroupChip(
                            key: const ValueKey('f2l_filter_all'),
                            label: 'All',
                            selected: _group == null,
                            onTap: () => setState(() => _group = null),
                          ),
                          for (final group in F2lGroup.values) ...[
                            const SizedBox(width: AppTheme.space8),
                            _GroupChip(
                              key: ValueKey('f2l_filter_${group.name}'),
                              label: f2lGroupLabel(group),
                              selected: _group == group,
                              onTap: () => setState(() => _group = group),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTheme.space12),
                    Padding(
                      padding: const EdgeInsets.only(left: 2),
                      child: Text(
                        '${filtered.length} of ${f2lCases.length} cases',
                        style: AppTheme.monoDeltaStyle.copyWith(
                          color: AppTheme.textTertiary,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (filtered.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.screenPadding,
                    0,
                    AppTheme.screenPadding,
                    AppTheme.space32,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: GlassPanel(
                      key: const ValueKey('f2l_no_results'),
                      borderRadius: AppTheme.cornerRadius,
                      blur: true,
                      padding: const EdgeInsets.all(AppTheme.space24),
                      child: Column(
                        children: [
                          Text(
                            'No F2L cases match.',
                            textAlign: TextAlign.center,
                            style: AppTheme.bodyStyle,
                          ),
                          const SizedBox(height: AppTheme.space8),
                          Text(
                            'Try a different search or group filter.',
                            textAlign: TextAlign.center,
                            style: AppTheme.labelStyle,
                          ),
                          const SizedBox(height: AppTheme.space16),
                          GlassActionButton(
                            key: const ValueKey('clear_f2l_filters'),
                            tone: GlassTone.neutral,
                            height: AppTheme.minTouchTarget,
                            expand: false,
                            onPressed: _clearFilters,
                            child: const Text('Clear filters'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverLayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = AppTheme.space12;
                    final width = constraints.crossAxisExtent -
                        AppTheme.screenPadding * 2;
                    final columns = width >= 620 ? 3 : 2;
                    final rowCount = (filtered.length / columns).ceil();
                    return SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        AppTheme.screenPadding,
                        0,
                        AppTheme.screenPadding,
                        AppTheme.space32,
                      ),
                      sliver: SliverList.builder(
                        itemCount: rowCount,
                        itemBuilder: (context, rowIndex) {
                          final start = rowIndex * columns;
                          return Padding(
                            padding: EdgeInsets.only(
                              bottom: rowIndex + 1 < rowCount ? spacing : 0,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (int col = 0; col < columns; col++) ...[
                                  if (col > 0)
                                    const SizedBox(width: spacing),
                                  Expanded(
                                    child: start + col < filtered.length
                                        ? _buildF2lCard(
                                            context,
                                            f2lCase: filtered[start + col],
                                            progressMap: progressMap,
                                            allCustom: allCustom,
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildF2lCard(
    BuildContext context, {
    required F2lCase f2lCase,
    required Map<String, AlgProgress> progressMap,
    required List<CustomAlg> allCustom,
  }) {
    final progress = progressMap[f2lCase.id] ?? AlgProgress.empty(f2lCase.id);
    final caseCustoms =
        allCustom.where((custom) => custom.caseId == f2lCase.id).toList();
    final resolved = resolveF2lAlgForCase(
      f2lCase: f2lCase,
      progress: progress,
      customAlgs: caseCustoms,
    );
    final selectedValidation = resolved.isCustom
        ? AlgCubeState.validateF2lAlgorithm(
            algorithm: resolved.algorithm,
            expectedState: f2lCase.expectedState,
          )
        : null;
    final hasWarning = resolved.isCustom &&
        (selectedValidation == null ||
            !selectedValidation.isValidSyntax ||
            !selectedValidation.solvesCase);

    return _PllCaseCard(
      key: ValueKey('f2l_case_${f2lCase.id}'),
      label: f2lCase.label,
      groupText: f2lGroupLabel(f2lCase.group),
      setName: 'F2L',
      diagram: F2lCaseDiagram(f2lCase: f2lCase),
      status: progress.status,
      isCustom: resolved.isCustom,
      hasWarning: hasWarning,
      onTap: () => showF2lCaseSheet(context, f2lCase),
    );
  }
}

/// OLL algorithm browser: progress summary, search, shape filters, and a
/// lazy responsive grid of all 57 cases with diagrams and learning status.
class OllSetScreen extends ConsumerStatefulWidget {
  const OllSetScreen({super.key});

  @override
  ConsumerState<OllSetScreen> createState() => _OllSetScreenState();
}

class _OllSetScreenState extends ConsumerState<OllSetScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  OllGroup? _group;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _group = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final progressMap =
        ref.watch(algProgressMapProvider).value ??
        const <String, AlgProgress>{};
    final allCustom = ref.watch(customAlgsProvider).value ?? const <CustomAlg>[];
    final summary = ref.watch(ollProgressSummaryProvider);
    final filtered = filterOllCases(
      ollCases,
      group: _group,
      query: _query,
    );

    return AmbientBackdrop(
      topLeftMist: true,
      topRightMist: true,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          automaticallyImplyLeading: false,
          leadingWidth: 58,
          titleSpacing: 6,
          leading: Padding(
            padding: const EdgeInsets.only(left: 8),
            child: GlassIconButton(
              icon: CornerCutIconType.arrowBack,
              tooltip: 'Back',
              visualSize: 38,
              iconSize: 18,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          title: const Text('OLL'),
        ),
        body: SafeArea(
          bottom: true,
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppTheme.screenPadding,
                  AppTheme.space8,
                  AppTheme.screenPadding,
                  AppTheme.space8,
                ),
                sliver: SliverList.list(
                  children: [
                    _PllSummaryCard(
                      eyebrow: 'ORIENTATION OF LAST LAYER',
                      summary: summary,
                    ),
                    const SizedBox(height: AppTheme.space12),
                    TextField(
                      key: const ValueKey('oll_search_field'),
                      controller: _searchController,
                      onChanged: (value) => setState(() => _query = value),
                      textInputAction: TextInputAction.search,
                      style: AppTheme.bodyStyle.copyWith(fontSize: 14),
                      decoration: glassInputDecoration(
                        hintText: 'Search OLL number or algorithm',
                        prefixIcon: const Center(
                          widthFactor: 1,
                          child: Padding(
                            padding: EdgeInsets.only(left: 12, right: 8),
                            child: CornerCutIcon(
                              CornerCutIconType.search,
                              color: AppTheme.textTertiary,
                              size: 18,
                            ),
                          ),
                        ),
                        prefixIconConstraints: const BoxConstraints(
                          minWidth: 38,
                          minHeight: 38,
                        ),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                key: const ValueKey('clear_oll_search'),
                                tooltip: 'Clear search',
                                icon: const CornerCutIcon(
                                  CornerCutIconType.close,
                                  size: 16,
                                  color: AppTheme.textMuted,
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: AppTheme.space12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _GroupChip(
                            key: const ValueKey('oll_filter_all'),
                            label: 'All',
                            selected: _group == null,
                            onTap: () => setState(() => _group = null),
                          ),
                          for (final group in OllGroup.values) ...[
                            const SizedBox(width: AppTheme.space8),
                            _GroupChip(
                              key: ValueKey('oll_filter_${group.name}'),
                              label: ollGroupLabel(group),
                              selected: _group == group,
                              onTap: () => setState(() => _group = group),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTheme.space12),
                    Padding(
                      padding: const EdgeInsets.only(left: 2),
                      child: Text(
                        '${filtered.length} of ${ollCases.length} cases',
                        style: AppTheme.monoDeltaStyle.copyWith(
                          color: AppTheme.textTertiary,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (filtered.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.screenPadding,
                    0,
                    AppTheme.screenPadding,
                    AppTheme.space32,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: GlassPanel(
                      key: const ValueKey('oll_no_results'),
                      borderRadius: AppTheme.cornerRadius,
                      blur: true,
                      padding: const EdgeInsets.all(AppTheme.space24),
                      child: Column(
                        children: [
                          Text(
                            'No OLL cases match.',
                            textAlign: TextAlign.center,
                            style: AppTheme.bodyStyle,
                          ),
                          const SizedBox(height: AppTheme.space8),
                          Text(
                            'Try a different search or shape filter.',
                            textAlign: TextAlign.center,
                            style: AppTheme.labelStyle,
                          ),
                          const SizedBox(height: AppTheme.space16),
                          GlassActionButton(
                            key: const ValueKey('clear_oll_filters'),
                            tone: GlassTone.neutral,
                            height: AppTheme.minTouchTarget,
                            expand: false,
                            onPressed: _clearFilters,
                            child: const Text('Clear filters'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverLayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = AppTheme.space12;
                    final width = constraints.crossAxisExtent -
                        AppTheme.screenPadding * 2;
                    final columns = width >= 620 ? 3 : 2;
                    final rowCount = (filtered.length / columns).ceil();
                    return SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        AppTheme.screenPadding,
                        0,
                        AppTheme.screenPadding,
                        AppTheme.space32,
                      ),
                      sliver: SliverList.builder(
                        itemCount: rowCount,
                        itemBuilder: (context, rowIndex) {
                          final start = rowIndex * columns;
                          return Padding(
                            padding: EdgeInsets.only(
                              bottom: rowIndex + 1 < rowCount ? spacing : 0,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (int col = 0; col < columns; col++) ...[
                                  if (col > 0)
                                    const SizedBox(width: spacing),
                                  Expanded(
                                    child: start + col < filtered.length
                                        ? _buildOllCard(
                                            context,
                                            ollCase: filtered[start + col],
                                            progressMap: progressMap,
                                            allCustom: allCustom,
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOllCard(
    BuildContext context, {
    required OllCase ollCase,
    required Map<String, AlgProgress> progressMap,
    required List<CustomAlg> allCustom,
  }) {
    final progress = progressMap[ollCase.id] ?? AlgProgress.empty(ollCase.id);
    final caseCustoms =
        allCustom.where((custom) => custom.caseId == ollCase.id).toList();
    final resolved = resolveOllAlgForCase(
      ollCase: ollCase,
      progress: progress,
      customAlgs: caseCustoms,
    );
    final selectedValidation = resolved.isCustom
        ? AlgCubeState.validateOllAlgorithm(
            algorithm: resolved.algorithm,
            expectedState: ollCase.expectedState,
          )
        : null;
    final hasWarning = resolved.isCustom &&
        (selectedValidation == null ||
            !selectedValidation.isValidSyntax ||
            !selectedValidation.solvesCase);

    return _PllCaseCard(
      key: ValueKey('oll_case_${ollCase.id}'),
      label: ollCase.label,
      groupText: ollGroupLabel(ollCase.group),
      setName: 'OLL',
      diagram: OllCaseDiagram(ollCase: ollCase),
      status: progress.status,
      isCustom: resolved.isCustom,
      hasWarning: hasWarning,
      onTap: () => showOllCaseSheet(context, ollCase),
    );
  }
}

/// PLL algorithm browser: progress summary, search, family filters, and a
/// responsive grid of all 21 cases with diagrams and learning status.
class AlgSetScreen extends ConsumerStatefulWidget {
  const AlgSetScreen({super.key});

  @override
  ConsumerState<AlgSetScreen> createState() => _AlgSetScreenState();
}

class _AlgSetScreenState extends ConsumerState<AlgSetScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  PllGroup? _group;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _group = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final progressMap =
        ref.watch(algProgressMapProvider).value ??
        const <String, AlgProgress>{};
    final allCustom = ref.watch(customAlgsProvider).value ?? const <CustomAlg>[];
    final summary = ref.watch(pllProgressSummaryProvider);
    final filtered = filterPllCases(
      pllCases,
      group: _group,
      query: _query,
    );

    return AmbientBackdrop(
      topLeftMist: true,
      topRightMist: true,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          automaticallyImplyLeading: false,
          leadingWidth: 58,
          titleSpacing: 6,
          leading: Padding(
            padding: const EdgeInsets.only(left: 8),
            child: GlassIconButton(
              icon: CornerCutIconType.arrowBack,
              tooltip: 'Back',
              visualSize: 38,
              iconSize: 18,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          title: const Text('PLL'),
        ),
        body: SafeArea(
          bottom: true,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              AppTheme.screenPadding,
              AppTheme.space8,
              AppTheme.screenPadding,
              AppTheme.space32,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PllSummaryCard(
                  eyebrow: 'PERMUTATION OF LAST LAYER',
                  summary: summary,
                ),
                const SizedBox(height: AppTheme.space12),
                TextField(
                  key: const ValueKey('pll_search_field'),
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  textInputAction: TextInputAction.search,
                  style: AppTheme.bodyStyle.copyWith(fontSize: 14),
                  decoration: glassInputDecoration(
                    hintText: 'Search cases or algorithms',
                    prefixIcon: const Center(
                      widthFactor: 1,
                      child: Padding(
                        padding: EdgeInsets.only(left: 12, right: 8),
                        child: CornerCutIcon(
                          CornerCutIconType.search,
                          color: AppTheme.textTertiary,
                          size: 18,
                        ),
                      ),
                    ),
                    prefixIconConstraints: const BoxConstraints(
                      minWidth: 38,
                      minHeight: 38,
                    ),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            key: const ValueKey('clear_pll_search'),
                            tooltip: 'Clear search',
                            icon: const CornerCutIcon(
                              CornerCutIconType.close,
                              size: 16,
                              color: AppTheme.textMuted,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: AppTheme.space12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _GroupChip(
                        key: const ValueKey('pll_filter_all'),
                        label: 'All',
                        selected: _group == null,
                        onTap: () => setState(() => _group = null),
                      ),
                      for (final group in PllGroup.values) ...[
                        const SizedBox(width: AppTheme.space8),
                        _GroupChip(
                          key: ValueKey('pll_filter_${group.name}'),
                          label: pllGroupLabel(group),
                          selected: _group == group,
                          onTap: () => setState(() => _group = group),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppTheme.space12),
                Padding(
                  padding: const EdgeInsets.only(left: 2),
                  child: Text(
                    '${filtered.length} of ${pllCases.length} cases',
                    style: AppTheme.monoDeltaStyle.copyWith(
                      color: AppTheme.textTertiary,
                      fontSize: 11,
                    ),
                  ),
                ),
                const SizedBox(height: AppTheme.space8),
                if (filtered.isEmpty)
                  GlassPanel(
                    key: const ValueKey('pll_no_results'),
                    borderRadius: AppTheme.cornerRadius,
                    blur: true,
                    padding: const EdgeInsets.all(AppTheme.space24),
                    child: Column(
                      children: [
                        Text(
                          'No PLL cases match.',
                          textAlign: TextAlign.center,
                          style: AppTheme.bodyStyle,
                        ),
                        const SizedBox(height: AppTheme.space8),
                        Text(
                          'Try a different search or family filter.',
                          textAlign: TextAlign.center,
                          style: AppTheme.labelStyle,
                        ),
                        const SizedBox(height: AppTheme.space16),
                        GlassActionButton(
                          key: const ValueKey('clear_pll_filters'),
                          tone: GlassTone.neutral,
                          height: AppTheme.minTouchTarget,
                          expand: false,
                          onPressed: _clearFilters,
                          child: const Text('Clear filters'),
                        ),
                      ],
                    ),
                  )
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      const spacing = AppTheme.space12;
                      final columns = constraints.maxWidth >= 620 ? 3 : 2;
                      final cardWidth =
                          (constraints.maxWidth - spacing * (columns - 1)) /
                              columns;
                      return Wrap(
                        spacing: spacing,
                        runSpacing: spacing,
                        children: [
                          for (final pllCase in filtered)
                            SizedBox(
                              width: cardWidth,
                              child: Builder(
                                builder: (context) {
                                  final progress =
                                      progressMap[pllCase.id] ??
                                      AlgProgress.empty(pllCase.id);
                                  final caseCustoms = allCustom
                                      .where(
                                        (custom) =>
                                            custom.caseId == pllCase.id,
                                      )
                                      .toList();
                                  final resolved = resolveAlgForCase(
                                    pllCase: pllCase,
                                    progress: progress,
                                    customAlgs: caseCustoms,
                                  );
                                  final selectedValidation = resolved.isCustom
                                      ? AlgCubeState.validateAlgorithm(
                                          algorithm: resolved.algorithm,
                                          expectedState: pllCase.expectedState,
                                        )
                                      : null;
                                  final hasWarning =
                                      resolved.isCustom &&
                                      (selectedValidation == null ||
                                          !selectedValidation.isValidSyntax ||
                                          !selectedValidation.solvesCase);
                                  return _PllCaseCard(
                                    key: ValueKey('pll_case_${pllCase.id}'),
                                    label: pllCase.label,
                                    groupText: pllGroupLabel(pllCase.group),
                                    setName: 'PLL',
                                    diagram: AlgCaseDiagram(pllCase: pllCase),
                                    status: progress.status,
                                    isCustom: resolved.isCustom,
                                    hasWarning: hasWarning,
                                    onTap: () =>
                                        showAlgCaseSheet(context, pllCase),
                                  );
                                },
                              ),
                            ),
                        ],
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PllSummaryCard extends StatelessWidget {
  final String eyebrow;
  final PllProgressSummary summary;

  const _PllSummaryCard({
    required this.eyebrow,
    required this.summary,
  });

  @override
  Widget build(BuildContext context) {
    final percent = (summary.fraction * 100).round();
    return GlassPanel(
      borderRadius: 16,
      tone: GlassTone.mint,
      diagonalSheen: true,
      padding: const EdgeInsets.all(AppTheme.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      eyebrow,
                      style: AppTheme.sectionLabelStyle.copyWith(
                        fontSize: 10,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${summary.mastered} / ${summary.total} mastered',
                      style: AppTheme.bodyStyle.copyWith(
                        fontSize: 17,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTheme.space8),
              GlassPanel(
                borderRadius: 999,
                tone: GlassTone.mint,
                emphasized: true,
                diagonalSheen: false,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                child: Text(
                  '$percent%',
                  style: AppTheme.monoDeltaStyle.copyWith(
                    color: AppTheme.primary,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.space12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 8,
              decoration: BoxDecoration(
                color: const Color(0x66161E21),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: const Color(0x52809299),
                  width: 0.8,
                ),
              ),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: summary.fraction.clamp(0.0, 1.0),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: const LinearGradient(
                      colors: [AppTheme.primaryLedge, AppTheme.primary],
                    ),
                  ),
                  child: const SizedBox(height: 8),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppTheme.space8),
          Wrap(
            spacing: AppTheme.space12,
            runSpacing: 4,
            children: [
              Text(
                '${summary.learning} learning',
                style: AppTheme.monoDeltaStyle.copyWith(
                  fontSize: 11,
                  color: AppTheme.inspection,
                ),
              ),
              Text(
                '${summary.notStarted} not started',
                style: AppTheme.monoDeltaStyle.copyWith(
                  fontSize: 11,
                  color: AppTheme.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GroupChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _GroupChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: GlassPanel(
            borderRadius: 10,
            tone: selected ? GlassTone.mint : GlassTone.neutral,
            emphasized: selected,
            diagonalSheen: false,
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.space12 + 1,
              vertical: 8,
            ),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: AppTheme.monoDeltaStyle.copyWith(
                  fontSize: 12,
                  color: selected ? AppTheme.primary : AppTheme.textMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PllCaseCard extends StatelessWidget {
  final String label;
  final String groupText;
  final String setName;
  final Widget diagram;
  final AlgProgressStatus status;
  final bool isCustom;
  final bool hasWarning;
  final VoidCallback onTap;

  const _PllCaseCard({
    super.key,
    required this.label,
    required this.groupText,
    required this.setName,
    required this.diagram,
    required this.status,
    required this.isCustom,
    required this.hasWarning,
    required this.onTap,
  });

  String _statusLabel(AlgProgressStatus status) {
    return switch (status) {
      AlgProgressStatus.notStarted => 'Not started',
      AlgProgressStatus.learning => 'Learning',
      AlgProgressStatus.mastered => 'Mastered',
    };
  }

  Color _statusColor(AlgProgressStatus status) {
    return switch (status) {
      AlgProgressStatus.notStarted => AppTheme.textMuted,
      AlgProgressStatus.learning => AppTheme.inspection,
      AlgProgressStatus.mastered => AppTheme.primary,
    };
  }

  GlassTone _tone(AlgProgressStatus status) {
    return switch (status) {
      AlgProgressStatus.notStarted => GlassTone.neutral,
      AlgProgressStatus.learning => GlassTone.amber,
      AlgProgressStatus.mastered => GlassTone.mint,
    };
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(status);
    final statusLabel = _statusLabel(status);
    final semanticLabel =
        '$label $setName case, $statusLabel'
        '${isCustom ? ', custom algorithm selected' : ''}'
        '${hasWarning ? ', selected algorithm warning' : ''}. '
        'Tap for details.';

    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: GlassPanel(
            borderRadius: 16,
            tone: _tone(status),
            emphasized: status != AlgProgressStatus.notStarted,
            diagonalSheen: false,
            padding: const EdgeInsets.all(AppTheme.space8 + 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          label,
                          style: AppTheme.titleStyle.copyWith(
                            fontSize: 21,
                            color: AppTheme.textPrimary,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppTheme.space4),
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: status == AlgProgressStatus.notStarted
                            ? Colors.transparent
                            : statusColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: statusColor, width: 1.5),
                      ),
                    ),
                    if (isCustom) ...[
                      const SizedBox(width: 5),
                      const CornerCutIcon(
                        CornerCutIconType.edit,
                        size: 12,
                        color: AppTheme.primary,
                      ),
                    ],
                    if (hasWarning) ...[
                      const SizedBox(width: 4),
                      const CornerCutIcon(
                        CornerCutIconType.warning,
                        size: 13,
                        color: AppTheme.inspection,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                diagram,
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          statusLabel,
                          maxLines: 1,
                          style: AppTheme.monoDeltaStyle.copyWith(
                            fontSize: 10.5,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      flex: 2,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          groupText,
                          maxLines: 1,
                          style: AppTheme.monoDeltaStyle.copyWith(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.textTertiary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
