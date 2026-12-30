import 'dart:math' as math;

import 'package:cornercut/app.dart';
import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/widgets/cornercut_icons.dart';
import 'package:cornercut/core/widgets/cornercut_toast.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/features/learn/alg_set_screen.dart';
import 'package:cornercut/features/learn/learn_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Learn hub hosted in the fourth dock tab: active PLL set, coming-next OLL
/// and F2L cards, and a frosted ZBLL teaser.
class LearnScreen extends ConsumerWidget {
  /// When true, scroll content flows behind the floating dock while reserving
  /// bottom scroll padding so the last card rests cleanly above it.
  final bool embedded;

  const LearnScreen({super.key, this.embedded = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pllSummary = ref.watch(pllProgressSummaryProvider);
    final ollSummary = ref.watch(ollProgressSummaryProvider);

    return AmbientBackdrop(
      topLeftMist: true,
      topRightMist: true,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          automaticallyImplyLeading: false,
          titleSpacing: AppTheme.screenPadding,
          title: const Text('Learn'),
        ),
        body: SafeArea(
          bottom: !embedded,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              AppTheme.screenPadding,
              AppTheme.space8,
              AppTheme.screenPadding,
              AppTheme.space32 +
                  (embedded
                      ? MediaQuery.viewPaddingOf(context).bottom +
                          BottomDockScope.insetOf(context)
                      : 0.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 2),
                  child: Text(
                    'CFOP ALGORITHMS',
                    style: AppTheme.sectionLabelStyle.copyWith(
                      fontSize: 11,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                const SizedBox(height: AppTheme.space4),
                Padding(
                  padding: const EdgeInsets.only(left: 2),
                  child: Text(
                    'Drill one case at a time, track mastery, and keep your '
                    'own finger-trick friendly alternatives.',
                    style: AppTheme.labelStyle.copyWith(
                      fontSize: 13,
                      color: AppTheme.textMuted,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: AppTheme.space16),
                _PllSetCard(
                  key: const ValueKey('learn_pll_card'),
                  code: 'PLL',
                  title: 'Permutation of the Last Layer',
                  caption: '21 cases · edges, corners, G-perms',
                  summary: pllSummary,
                  onOpen: () {
                    Navigator.of(context).push(
                      buildAppRoute(const AlgSetScreen()),
                    );
                  },
                ),
                const SizedBox(height: AppTheme.space12),
                _PllSetCard(
                  key: const ValueKey('learn_oll_card'),
                  code: 'OLL',
                  title: 'Orientation of the Last Layer',
                  caption: '57 cases · dot, cross, shapes',
                  summary: ollSummary,
                  onOpen: () {
                    Navigator.of(context).push(
                      buildAppRoute(const OllSetScreen()),
                    );
                  },
                ),
                const SizedBox(height: AppTheme.space12),
                const _UpcomingSetCard(
                  key: ValueKey('learn_f2l_card'),
                  label: 'F2L',
                  subtitle: 'First Two Layers',
                  caseCount: '41 cases',
                ),
                const SizedBox(height: AppTheme.space12),
                const _ZbllTeaserCard(),
                const SizedBox(height: AppTheme.space16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text(
                    'Every set is independently verified against its expected '
                    'case state before it ships.',
                    style: AppTheme.labelStyle.copyWith(
                      fontSize: 11.5,
                      color: AppTheme.textTertiary,
                      height: 1.4,
                    ),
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

class _PllSetCard extends StatelessWidget {
  final String code;
  final String title;
  final String caption;
  final PllProgressSummary summary;
  final VoidCallback onOpen;

  const _PllSetCard({
    super.key,
    required this.code,
    required this.title,
    required this.caption,
    required this.summary,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final percent = (summary.fraction * 100).round();
    return Semantics(
      button: true,
      label: '$code, ${summary.total} cases, ${summary.mastered} mastered. '
          'Open $code browser.',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onOpen,
          child: GlassPanel(
            borderRadius: 18,
            tone: GlassTone.mint,
            diagonalSheen: true,
            padding: const EdgeInsets.all(AppTheme.space16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    GlassPanel(
                      borderRadius: 14,
                      tone: GlassTone.mint,
                      emphasized: true,
                      diagonalSheen: false,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Text(
                        code,
                        style: AppTheme.titleStyle.copyWith(
                          fontSize: 22,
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
                            title,
                            style: AppTheme.bodyStyle.copyWith(
                              fontSize: 14,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            caption,
                            style: AppTheme.monoDeltaStyle.copyWith(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppTheme.space8),
                    Transform.rotate(
                      angle: math.pi,
                      child: const CornerCutIcon(
                        CornerCutIconType.arrowBack,
                        size: 18,
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.space16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${summary.mastered} / ${summary.total} mastered',
                        style: AppTheme.bodyStyle.copyWith(
                          fontSize: 15,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppTheme.space8),
                    Text(
                      '$percent%',
                      style: AppTheme.monoDeltaStyle.copyWith(
                        fontSize: 12,
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.space8),
                _HubProgressBar(value: summary.fraction),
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
          ),
        ),
      ),
    );
  }
}

class _HubProgressBar extends StatelessWidget {
  final double value;

  const _HubProgressBar({required this.value});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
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
          widthFactor: value.clamp(0.0, 1.0),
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
    );
  }
}

class _UpcomingSetCard extends StatelessWidget {
  final String label;
  final String subtitle;
  final String caseCount;

  const _UpcomingSetCard({
    super.key,
    required this.label,
    required this.subtitle,
    required this.caseCount,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label, $caseCount, coming next',
      child: GlassPanel(
        borderRadius: 16,
        tone: GlassTone.neutral,
        diagonalSheen: false,
        padding: const EdgeInsets.all(AppTheme.space16),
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
                        fontSize: 20,
                        color: AppTheme.textMuted,
                        height: 1.0,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppTheme.space8),
                GlassPanel(
                  borderRadius: 999,
                  tone: GlassTone.neutral,
                  diagonalSheen: false,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  child: Text(
                    'COMING NEXT',
                    style: AppTheme.monoDeltaStyle.copyWith(
                      fontSize: 9.5,
                      color: AppTheme.textMuted,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space8),
            Text(
              '$subtitle · $caseCount',
              style: AppTheme.labelStyle.copyWith(
                fontSize: 12.5,
                color: AppTheme.textTertiary,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ZbllTeaserCard extends StatelessWidget {
  const _ZbllTeaserCard();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'ZBLL, one-look last layer, soon',
      child: Opacity(
        opacity: 0.78,
        child: GlassPanel(
          key: const ValueKey('learn_zbll_card'),
          borderRadius: 16,
          blur: true,
          tone: GlassTone.neutral,
          diagonalSheen: true,
          padding: const EdgeInsets.all(AppTheme.space16),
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
                        'ZBLL',
                        style: AppTheme.titleStyle.copyWith(
                          fontSize: 20,
                          color: AppTheme.textMuted,
                          height: 1.0,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.space8),
                  GlassPanel(
                    borderRadius: 999,
                    tone: GlassTone.neutral,
                    blur: true,
                    blurSigma: 8,
                    diagonalSheen: false,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    child: Text(
                      'SOON',
                      style: AppTheme.monoDeltaStyle.copyWith(
                        fontSize: 9.5,
                        color: AppTheme.textMuted,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.space8),
              Text(
                'One-look last layer · frozen for now',
                style: AppTheme.labelStyle.copyWith(
                  fontSize: 12.5,
                  color: AppTheme.textTertiary,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
