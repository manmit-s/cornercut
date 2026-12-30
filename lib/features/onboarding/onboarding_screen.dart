import 'package:cornercut/core/models/wca_event.dart';
import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/widgets/cornercut_icons.dart';
import 'package:cornercut/core/widgets/event_picker_sheet.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/data/repositories/profile_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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

/// Optional single-screen first-time setup for local profile details.
///
/// Works 100% offline: never asks for an email or password, and honestly labels
/// `@handle` as local until online accounts launch.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _handleController = TextEditingController();
  WcaEvent _focusEvent = WcaEvent.three33;
  String? _handleError;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _handleController.dispose();
    super.dispose();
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
    return Scaffold(
      body: AmbientBackdrop(
        topLeftMist: true,
        timerCenterGlow: true,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppTheme.screenPadding),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: GlassPanel(
                  borderRadius: AppTheme.sheetRadius,
                  blur: true,
                  mintBottomRim: true,
                  padding: const EdgeInsets.all(AppTheme.space24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          GlassPanel(
                            borderRadius: 12,
                            tone: GlassTone.mint,
                            emphasized: true,
                            diagonalSheen: false,
                            padding: const EdgeInsets.all(10),
                            child: const CornerCutIcon(
                              CornerCutIconType.bolt,
                              size: 20,
                              color: AppTheme.primary,
                            ),
                          ),
                          const SizedBox(width: AppTheme.space12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'WELCOME TO CORNERCUT',
                                  style: AppTheme.sectionLabelStyle.copyWith(
                                    fontSize: 10,
                                    letterSpacing: 1.0,
                                    color: AppTheme.primary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Set up your profile',
                                  style: AppTheme.titleStyle.copyWith(
                                    fontSize: 22,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.space8),
                      Text(
                        'Pure timing, 100% offline. You can change all of this '
                        'anytime in Profile.',
                        style: AppTheme.labelStyle.copyWith(
                          fontSize: 12.5,
                          color: AppTheme.textMuted,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: AppTheme.space24),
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
                        style: AppTheme.monoBodyStyle.copyWith(fontSize: 14),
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
                      Text(
                        'Stored locally for now. Global uniqueness will be '
                        'checked when online accounts launch.',
                        style: AppTheme.labelStyle.copyWith(
                          fontSize: 11,
                          color: AppTheme.textTertiary,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: AppTheme.space16),
                      Text(
                        'PB TO CHASE ON HOME',
                        style: AppTheme.sectionLabelStyle.copyWith(
                          fontSize: 10,
                          letterSpacing: 0.9,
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
                              horizontal: AppTheme.space12,
                              vertical: AppTheme.space12,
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
                      const SizedBox(height: AppTheme.space24),
                      GlassActionButton(
                        key: const ValueKey('onboarding_start_button'),
                        height: AppTheme.minTouchTarget,
                        tone: GlassTone.mint,
                        onPressed: _isSaving ? null : _completeSetup,
                        child: const Text('Start solving'),
                      ),
                      const SizedBox(height: AppTheme.space8),
                      TextButton(
                        key: const ValueKey('onboarding_skip_button'),
                        onPressed: _isSaving ? null : _skip,
                        child: const Text('Skip for now'),
                      ),
                    ],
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
