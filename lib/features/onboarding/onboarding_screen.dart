import 'dart:math' as math;

import 'package:cornercut/core/models/wca_event.dart';
import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/widgets/cornercut_icons.dart';
import 'package:cornercut/core/widgets/event_picker_sheet.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/data/repositories/profile_repository.dart';
import 'package:cornercut/features/home/widgets/self_solving_cube.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Curated, grounded speedcubing quotes shown on first-time setup.
const List<String> kOnboardingCubingQuotes = [
  'Slow down in F2L. Speed follows lookahead.',
  'Smooth turning beats frantic TPS.',
  'Every PB starts as a messy scramble.',
  'One calm cross at a time.',
  'Respect the inspection. Trust the first pair.',
  'Consistency builds fast averages before luck ever does.',
  'Pause less. Solve more.',
  'Your best solve is still waiting in the next scramble.',
];

/// Shows [OnboardingScreen] once on fresh installs when `onboardingCompleted`
/// is false, then reveals [child] (`AppShell`).
///
/// While settings are still loading, renders [child] directly so returning
/// users never see a flash of the setup screen.
class OnboardingGate extends ConsumerWidget {
  final bool enabled;
  final Widget child;

  const OnboardingGate({
    super.key,
    this.enabled = true,
    required this.child,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!enabled) {
      return child;
    }
    final settingsAsync = ref.watch(settingsStreamProvider);
    final showOnboarding =
        settingsAsync.hasValue && !settingsAsync.requireValue.onboardingCompleted;
    if (!showOnboarding) {
      return child;
    }
    return const OnboardingScreen();
  }
}

/// Full-screen editorial first-time setup matching CornerCut's obsidian canvas,
/// living 3D cube hero, and zero-noise typography.
///
/// Works 100% offline: never asks for an email or password, and honestly labels
/// `@handle` as local until online accounts launch.
class OnboardingScreen extends ConsumerStatefulWidget {
  /// Optional quote override for deterministic tests.
  final String? initialQuote;

  const OnboardingScreen({
    super.key,
    this.initialQuote,
  });

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _handleController = TextEditingController();
  late final AnimationController _entranceController;
  late final String _quote;
  WcaEvent _focusEvent = WcaEvent.three33;
  String? _handleError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _quote = widget.initialQuote ??
        kOnboardingCubingQuotes[
            math.Random().nextInt(kOnboardingCubingQuotes.length)];
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    )..forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _nameController.dispose();
    _handleController.dispose();
    super.dispose();
  }

  Widget _stagger(int index, Widget child, bool reduceMotion) {
    if (reduceMotion) {
      return child;
    }
    final start = (index * 0.14).clamp(0.0, 0.52);
    final end = (start + 0.52).clamp(0.0, 1.0);
    final curved = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, end, curve: AppTheme.motionEaseOut),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }

  Future<void> _pickFocusEvent() async {
    await showEventPickerSheet(
      context,
      selectedEvent: _focusEvent,
      title: 'PB TO CHASE ON HOME',
      onSelected: (selected) {
        if (mounted) {
          setState(() => _focusEvent = selected);
        }
      },
    );
  }

  Future<void> _completeSetup() async {
    if (_isSaving) {
      return;
    }
    final rawHandle = _handleController.text;
    final validationError = validateUsernameFormat(rawHandle, allowEmpty: true);
    if (validationError != null) {
      setState(() => _handleError = validationError);
      return;
    }
    setState(() {
      _handleError = null;
      _isSaving = true;
    });
    try {
      final profileRepo = ref.read(profileRepositoryProvider);
      final settingsRepo = ref.read(settingsRepositoryProvider);
      await profileRepo.updateProfileDetails(
        displayName: _nameController.text,
        username: rawHandle,
      );
      await settingsRepo.setFocusEvent(_focusEvent.id);
      await settingsRepo.setOnboardingCompleted(true);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _skip() async {
    if (_isSaving) {
      return;
    }
    setState(() => _isSaving = true);
    try {
      await ref.read(settingsRepositoryProvider).setOnboardingCompleted(true);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      body: AmbientBackdrop(
        topLeftMist: true,
        timerCenterGlow: true,
        bottomCoralMist: false,
        ambientPulse: true,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(
                  AppTheme.screenPadding + 4,
                  AppTheme.space12,
                  AppTheme.screenPadding + 4,
                  AppTheme.space24,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(
                      0.0,
                      constraints.maxHeight -
                          AppTheme.space12 -
                          AppTheme.space24,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. Quiet top brand bar + Skip
                      _stagger(
                        0,
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: AppTheme.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'CORNERCUT',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.sectionLabelStyle.copyWith(
                                  fontSize: 11,
                                  letterSpacing: 2.2,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            ),
                            TextButton(
                              key: const ValueKey('onboarding_skip_button'),
                              onPressed: _isSaving ? null : _skip,
                              style: TextButton.styleFrom(
                                minimumSize: const Size(
                                  AppTheme.minTouchTarget,
                                  AppTheme.minTouchTarget,
                                ),
                                foregroundColor: AppTheme.textMuted,
                              ),
                              child: const Text('Skip'),
                            ),
                          ],
                        ),
                        reduceMotion,
                      ),

                      // 2. Hero living cube + editorial title + cubing quote
                      _stagger(
                        1,
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppTheme.space16,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const LoopingScrambleCube(size: 108),
                              const SizedBox(height: AppTheme.space16),
                              Text(
                                'Make it yours.',
                                textAlign: TextAlign.center,
                                style: AppTheme.titleStyle.copyWith(
                                  fontSize: 34,
                                  height: 1.08,
                                  letterSpacing: -0.9,
                                ),
                              ),
                              const SizedBox(height: AppTheme.space12),
                              Container(
                                width: 32,
                                height: 2,
                                decoration: BoxDecoration(
                                  color:
                                      AppTheme.primary.withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              const SizedBox(height: AppTheme.space12),
                              ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 320),
                                child: Text(
                                  '“$_quote”',
                                  key: const ValueKey('onboarding_quote'),
                                  textAlign: TextAlign.center,
                                  style: AppTheme.labelStyle.copyWith(
                                    fontSize: 13.5,
                                    fontStyle: FontStyle.italic,
                                    color: AppTheme.textMuted,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        reduceMotion,
                      ),

                      // 3. Open canvas setup fields (no giant floating dialog box)
                      _stagger(
                        2,
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              key: const ValueKey('onboarding_name_field'),
                              controller: _nameController,
                              textCapitalization: TextCapitalization.words,
                              maxLength: 24,
                              style: AppTheme.bodyStyle.copyWith(fontSize: 15),
                              decoration: glassInputDecoration(
                                labelText: 'Display name',
                                hintText: 'Cuber',
                              ).copyWith(counterText: ''),
                            ),
                            const SizedBox(height: AppTheme.space12),
                            TextField(
                              key: const ValueKey('onboarding_handle_field'),
                              controller: _handleController,
                              autocorrect: false,
                              enableSuggestions: false,
                              style:
                                  AppTheme.monoBodyStyle.copyWith(fontSize: 14),
                              onChanged: (_) {
                                if (_handleError != null) {
                                  setState(() => _handleError = null);
                                }
                              },
                              decoration: glassInputDecoration(
                                labelText: 'Local @handle (optional)',
                                hintText: 'cuber',
                                errorText: _handleError,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Padding(
                              padding: const EdgeInsets.only(left: 4),
                              child: Text(
                                'Stored locally for now. Global uniqueness is '
                                'checked when online accounts launch.',
                                style: AppTheme.labelStyle.copyWith(
                                  fontSize: 11,
                                  color: AppTheme.textTertiary,
                                  height: 1.35,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppTheme.space16),
                            Text(
                              'PB TO CHASE ON HOME',
                              style: AppTheme.sectionLabelStyle.copyWith(
                                fontSize: 10,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: AppTheme.space8),
                            Material(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                              child: InkWell(
                                key: const ValueKey('onboarding_focus_event'),
                                borderRadius: BorderRadius.circular(14),
                                onTap: _pickFocusEvent,
                                child: GlassPanel(
                                  borderRadius: 14,
                                  tone: GlassTone.neutral,
                                  diagonalSheen: false,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppTheme.space12 + 2,
                                    vertical: AppTheme.space12 + 1,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          _focusEvent.label,
                                          style: AppTheme.bodyStyle.copyWith(
                                            fontSize: 14.5,
                                          ),
                                        ),
                                      ),
                                      const CornerCutIcon(
                                        CornerCutIconType.chevronDown,
                                        size: 16,
                                        color: AppTheme.textMuted,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        reduceMotion,
                      ),

                      // 4. Anchored bottom CTA
                      _stagger(
                        3,
                        Padding(
                          padding: const EdgeInsets.only(top: AppTheme.space24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              GlassActionButton(
                                key: const ValueKey('onboarding_start_button'),
                                height: 54,
                                tone: GlassTone.mint,
                                onPressed: _isSaving ? null : _completeSetup,
                                child: const Text('Start solving'),
                              ),
                              const SizedBox(height: AppTheme.space12),
                              Text(
                                '100% offline · No account needed · Edit anytime in Profile',
                                textAlign: TextAlign.center,
                                style: AppTheme.monoDeltaStyle.copyWith(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                  color: AppTheme.textTertiary,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        reduceMotion,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
