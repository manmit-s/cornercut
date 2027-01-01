import 'dart:io';

import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/widgets/cornercut_icons.dart';
import 'package:cornercut/core/widgets/cornercut_toast.dart';
import 'package:cornercut/core/widgets/event_picker_sheet.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/features/data_transfer/widgets/export_solves_dialog.dart';
import 'package:cornercut/features/data_transfer/widgets/import_solves_dialog.dart';
import 'package:cornercut/features/profile/profile_providers.dart';
import 'package:cornercut/features/profile/widgets/edit_profile_dialog.dart';
import 'package:cornercut/features/profile/widgets/share_profile_card_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

/// Social-style local Profile: banner, overlapping PFP, display name,
/// `@username`, personal stats, upcoming WCA stats card, and settings.
///
/// Solve history lives exclusively on `HistoryScreen`.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _entranceController.value = 1.0;
    } else if (_entranceController.status == AnimationStatus.dismissed &&
        _entranceController.value == 0.0) {
      _entranceController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  Widget _stagger(int index, Widget child, bool reduceMotion) {
    if (reduceMotion) {
      return child;
    }
    final start = (index * 0.14).clamp(0.0, 0.56);
    final end = (start + 0.44).clamp(0.0, 1.0);
    final curved = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, end, curve: AppTheme.motionEaseOut),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }

  void _openEdit(BuildContext context, ProfileViewData data) {
    showDialog<void>(
      context: context,
      barrierColor: const Color(0xB30B0C0F),
      builder: (_) => EditProfileDialog(initialProfile: data.profile),
    );
  }

  void _showWcaComingSoon(BuildContext context) {
    CornerCutToast.show(
      context,
      message: 'WCA linking arrives soon.',
      tone: CornerCutToastTone.info,
      icon: CornerCutIconType.globe,
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(profileViewDataProvider);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final topInset = MediaQuery.paddingOf(context).top;

    final avatarPath = data.profile.avatarPath;
    final hasAvatar = avatarPath != null && File(avatarPath).existsSync();
    final bannerPath = data.profile.bannerPath;
    final hasBanner = bannerPath != null && File(bannerPath).existsSync();
    final hasStreak = data.streakDays > 0;

    const double bannerHeight = 148;
    const double avatarRadius = 40;

    return Scaffold(
      body: AmbientBackdrop(
        topRightMist: true,
        ambientPulse: true,
        child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Cover banner + overlapping PFP + floating actions
            SizedBox(
              height: topInset + bannerHeight + avatarRadius + 8,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Banner background
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: topInset + bannerHeight,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (hasBanner)
                          Image.file(
                            File(bannerPath),
                            fit: BoxFit.cover,
                          )
                        else
                          const CustomPaint(
                            painter: _DefaultBannerPainter(),
                          ),
                        // Smooth vignette into Void canvas
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0x660B0C0F),
                                Color(0x000B0C0F),
                                Color(0xCC0B0C0F),
                                AppTheme.bg,
                              ],
                              stops: [0.0, 0.35, 0.82, 1.0],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Floating top back button
                  Positioned(
                    top: topInset + AppTheme.space8,
                    left: AppTheme.space12,
                    child: GlassIconButton(
                      icon: CornerCutIconType.arrowBack,
                      tooltip: 'Back',
                      visualSize: 42,
                      iconSize: 20,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ),

                  // Floating top-right share profile card button
                  Positioned(
                    top: topInset + AppTheme.space8,
                    right: AppTheme.space12,
                    child: GlassIconButton(
                      key: const ValueKey('profile_share_card_button'),
                      icon: CornerCutIconType.share,
                      tooltip: 'Share profile card',
                      visualSize: 42,
                      iconSize: 19,
                      onPressed: () => showShareProfileCardSheet(context),
                    ),
                  ),

                  // Overlapping PFP with luminous mint halo ring
                  Positioned(
                    left: AppTheme.screenPadding,
                    top: topInset + bannerHeight - avatarRadius,
                    child: Semantics(
                      button: true,
                      label: 'Change profile picture',
                      excludeSemantics: true,
                      child: GestureDetector(
                        onTap: () => _openEdit(context, data),
                        child: AvatarHaloRing(
                          padding: 3,
                          child: Container(
                            padding: const EdgeInsets.all(2.5),
                            decoration: const BoxDecoration(
                              color: Color(0xFF0A0D0E),
                              shape: BoxShape.circle,
                            ),
                            child: CircleAvatar(
                              radius: avatarRadius - 6,
                              backgroundColor: AppTheme.surfaceRaised,
                              backgroundImage: hasAvatar
                                  ? FileImage(File(avatarPath))
                                  : null,
                              child: hasAvatar
                                  ? null
                                  : Text(
                                      data.profile.initial,
                                      style: AppTheme.titleStyle.copyWith(
                                        fontSize: 28,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Edit profile frosted glass pill aligned beside overlapping PFP
                  Positioned(
                    right: AppTheme.screenPadding,
                    top: topInset + bannerHeight + AppTheme.space8,
                    child: Semantics(
                      button: true,
                      label: 'Edit profile',
                      excludeSemantics: true,
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                        child: InkWell(
                          onTap: () => _openEdit(context, data),
                          borderRadius: BorderRadius.circular(999),
                          child: GlassPanel(
                            borderRadius: 999,
                            constraints: const BoxConstraints(minHeight: 38),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppTheme.space16,
                              vertical: 8,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const CornerCutIcon(
                                  CornerCutIconType.edit,
                                  size: 15,
                                  color: AppTheme.textPrimary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Edit profile',
                                  style: AppTheme.labelStyle.copyWith(
                                    color: AppTheme.textPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 2. Identity & content body
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.screenPadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: AppTheme.space8),
                  Text(
                    data.profile.displayName,
                    style: AppTheme.titleStyle.copyWith(fontSize: 24),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          data.profile.handle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.monoDeltaStyle.copyWith(
                            color: AppTheme.textMuted,
                            fontWeight: FontWeight.w500,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTheme.space8),
                      const EventPickerPill(compact: true),
                    ],
                  ),
                  const SizedBox(height: AppTheme.space12),
                  // Compact momentum metadata strip (streak + solve count)
                  Wrap(
                    spacing: AppTheme.space16,
                    runSpacing: AppTheme.space8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Semantics(
                        label: 'Streak ${data.streakDays} days',
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            DecoratedBox(
                              decoration: hasStreak
                                  ? BoxDecoration(
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppTheme.streak
                                              .withValues(alpha: 0.42),
                                          blurRadius: 12,
                                          spreadRadius: 1,
                                        ),
                                      ],
                                    )
                                  : const BoxDecoration(),
                              child: Lottie.asset(
                                AppTheme.streakFlameLottie,
                                width: 20,
                                height: 20,
                                animate: !reduceMotion && hasStreak,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${data.streakDays}',
                              style: AppTheme.monoBodyStyle.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: hasStreak
                                    ? AppTheme.streak
                                    : AppTheme.textMuted,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                'day streak',
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.labelStyle.copyWith(
                                  color: AppTheme.textTertiary,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${data.totalSolves}',
                            style: AppTheme.monoBodyStyle.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            data.totalSolves == 1 ? 'solve' : 'solves',
                            style: AppTheme.labelStyle.copyWith(
                              color: AppTheme.textTertiary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.space24),

                  // 3. Personal Stats 2x2 grid (staggered entrance)
                  _stagger(
                    0,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(left: AppTheme.space4),
                          child:
                              Text('STATS', style: AppTheme.sectionLabelStyle),
                        ),
                        const SizedBox(height: AppTheme.space8),
                        Row(
                          children: [
                            Expanded(
                              child: _ProfileStatCard(
                                label: 'BEST SINGLE',
                                value: data.summary.bestSingle.format(),
                                valueColor: data.summary.bestSingle.isDnf
                                    ? AppTheme.duel
                                    : (!data.summary.bestSingle.isMissing
                                        ? AppTheme.primary
                                        : AppTheme.textPrimary),
                                heroMint: !data.summary.bestSingle.isMissing &&
                                    !data.summary.bestSingle.isDnf,
                              ),
                            ),
                            const SizedBox(width: AppTheme.space8),
                            Expanded(
                              child: _ProfileStatCard(
                                label: 'BEST AO5',
                                value: data.summary.bestAo5.format(),
                                valueColor: data.summary.bestAo5.isDnf
                                    ? AppTheme.duel
                                    : AppTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppTheme.space8),
                        Row(
                          children: [
                            Expanded(
                              child: _ProfileStatCard(
                                label: 'BEST AO12',
                                value: data.summary.bestAo12.format(),
                                valueColor: data.summary.bestAo12.isDnf
                                    ? AppTheme.duel
                                    : AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(width: AppTheme.space8),
                            Expanded(
                              child: _ProfileStatCard(
                                label: 'MEAN',
                                value: data.summary.mean.format(),
                                valueColor: data.summary.mean.isDnf
                                    ? AppTheme.duel
                                    : AppTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    reduceMotion,
                  ),
                  const SizedBox(height: AppTheme.space24),

                  // 4. WCA Stats card (staggered entrance)
                  _stagger(
                    1,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  left: AppTheme.space4,
                                ),
                                child: Text(
                                  'WCA STATS',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.sectionLabelStyle,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppTheme.space8),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.surfaceRaised,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: AppTheme.borderStrong,
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    'SOON',
                                    style: AppTheme.monoDeltaStyle.copyWith(
                                      fontSize: 9.5,
                                      color: AppTheme.textMuted,
                                      letterSpacing: 0.7,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppTheme.space8),
                        GlassPanel(
                          borderRadius: 18,
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: _WcaMetricCell(
                                      label: '3×3 SINGLE',
                                      value: '--',
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 56,
                                    color: const Color(0x2E7D8D93),
                                  ),
                                  Expanded(
                                    child: _WcaMetricCell(
                                      label: '3×3 AVG',
                                      value: '--',
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 56,
                                    color: const Color(0x2E7D8D93),
                                  ),
                                  Expanded(
                                    child: _WcaMetricCell(
                                      label: 'WORLD RANK',
                                      value: '--',
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                height: 1,
                                color: const Color(0x2E7D8D93),
                              ),
                              Material(
                                color: const Color(0x1400E5A0),
                                borderRadius: const BorderRadius.vertical(
                                  bottom: Radius.circular(18),
                                ),
                                child: InkWell(
                                  borderRadius: const BorderRadius.vertical(
                                    bottom: Radius.circular(18),
                                  ),
                                  onTap: () => _showWcaComingSoon(context),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppTheme.space16,
                                      vertical: AppTheme.space12 + 2,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const CornerCutIcon(
                                          CornerCutIconType.link,
                                          size: 17,
                                          color: AppTheme.primary,
                                        ),
                                        const SizedBox(width: AppTheme.space8),
                                        Flexible(
                                          child: Text(
                                            'Link WCA ID',
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTheme.bodyStyle.copyWith(
                                              fontSize: 14,
                                              color: AppTheme.primary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    reduceMotion,
                  ),
                  const SizedBox(height: AppTheme.space24),

                  // 5. Settings (staggered entrance)
                  _stagger(
                    2,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(left: AppTheme.space4),
                          child: Text(
                            'SETTINGS',
                            style: AppTheme.sectionLabelStyle,
                          ),
                        ),
                        const SizedBox(height: AppTheme.space8),
                        GlassPanel(
                          borderRadius: 18,
                          child: Column(
                            children: [
                              SwitchListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: AppTheme.space16,
                                  vertical: AppTheme.space4,
                                ),
                                title: Text(
                                  'Inspection',
                                  style: AppTheme.bodyStyle,
                                ),
                                subtitle: Text(
                                  '15-second WCA countdown before starting',
                                  style: AppTheme.labelStyle,
                                ),
                                value: data.inspectionEnabled,
                                onChanged: (enabled) {
                                  ref
                                      .read(settingsRepositoryProvider)
                                      .setInspectionEnabled(enabled);
                                },
                              ),
                              Container(
                                height: 1,
                                color: const Color(0x2E7D8D93),
                              ),
                              Builder(
                                builder: (context) {
                                  final focusEvent =
                                      ref.watch(focusEventProvider);
                                  return ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: AppTheme.space16,
                                      vertical: AppTheme.space4,
                                    ),
                                    title: Text(
                                      'PB to chase',
                                      style: AppTheme.bodyStyle,
                                    ),
                                    subtitle: Text(
                                      'Shown under your greeting on Home',
                                      style: AppTheme.labelStyle,
                                    ),
                                    trailing: GlassPanel(
                                      borderRadius: 999,
                                      tone: GlassTone.mint,
                                      diagonalSheen: false,
                                      height: 32,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          PuzzleGlyph(
                                            event: focusEvent,
                                            size: 13,
                                            color: AppTheme.primary,
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            focusEvent.shortLabel,
                                            style: AppTheme.monoDeltaStyle
                                                .copyWith(
                                              fontSize: 11.5,
                                              height: 1.0,
                                              color: AppTheme.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(width: 3),
                                          const CornerCutIcon(
                                            CornerCutIconType.chevronDown,
                                            size: 12,
                                            color: AppTheme.primary,
                                          ),
                                        ],
                                      ),
                                    ),
                                    onTap: () {
                                      showEventPickerSheet(
                                        context,
                                        title: 'PB TO CHASE',
                                        selectedEvent: focusEvent,
                                        onSelected: (event) {
                                          ref
                                              .read(settingsRepositoryProvider)
                                              .setFocusEvent(event.id);
                                        },
                                      );
                                    },
                                  );
                                },
                              ),
                              Container(
                                height: 1,
                                color: const Color(0x2E7D8D93),
                              ),
                              ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: AppTheme.space16,
                                  vertical: AppTheme.space4,
                                ),
                                leading: const CornerCutIcon(
                                  CornerCutIconType.importData,
                                  size: 20,
                                  color: AppTheme.primary,
                                ),
                                title: Text(
                                  'Import solves',
                                  style: AppTheme.bodyStyle,
                                ),
                                subtitle: Text(
                                  'csTimer, CubeDesk, Twisty, or CornerCut',
                                  style: AppTheme.labelStyle,
                                ),
                                trailing: const CornerCutIcon(
                                  CornerCutIconType.chevronDown,
                                  size: 14,
                                  color: AppTheme.textTertiary,
                                ),
                                onTap: () =>
                                    startImportSolvesFlow(context, ref),
                              ),
                              Container(
                                height: 1,
                                color: const Color(0x2E7D8D93),
                              ),
                              ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: AppTheme.space16,
                                  vertical: AppTheme.space4,
                                ),
                                leading: const CornerCutIcon(
                                  CornerCutIconType.exportData,
                                  size: 20,
                                  color: AppTheme.textPrimary,
                                ),
                                title: Text(
                                  'Export solves',
                                  style: AppTheme.bodyStyle,
                                ),
                                subtitle: Text(
                                  'Back up all or selected puzzles',
                                  style: AppTheme.labelStyle,
                                ),
                                trailing: const CornerCutIcon(
                                  CornerCutIconType.chevronDown,
                                  size: 14,
                                  color: AppTheme.textTertiary,
                                ),
                                onTap: () => showExportSolvesDialog(context),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    reduceMotion,
                  ),
                  const SizedBox(height: AppTheme.space32),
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

class _ProfileStatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final bool heroMint;

  const _ProfileStatCard({
    required this.label,
    required this.value,
    required this.valueColor,
    this.heroMint = false,
  });

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      borderRadius: 18,
      tone: heroMint ? GlassTone.mint : GlassTone.neutral,
      emphasized: heroMint,
      topBottomGlow: heroMint,
      padding: const EdgeInsets.all(AppTheme.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              style: AppTheme.sectionLabelStyle.copyWith(
                fontSize: 10.5,
                color: heroMint
                    ? AppTheme.textPrimary.withValues(alpha: 0.72)
                    : AppTheme.textTertiary,
              ),
            ),
          ),
          const SizedBox(height: AppTheme.space8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTheme.statValueStyle.copyWith(
                color: valueColor,
                shadows: heroMint
                    ? [
                        Shadow(
                          color: AppTheme.primary.withValues(alpha: 0.45),
                          blurRadius: 14,
                        ),
                      ]
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WcaMetricCell extends StatelessWidget {
  final String label;
  final String value;

  const _WcaMetricCell({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.space8,
        vertical: AppTheme.space12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: AppTheme.sectionLabelStyle.copyWith(
                fontSize: 9.5,
                letterSpacing: 0.6,
                color: AppTheme.textTertiary,
              ),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: AppTheme.monoBodyStyle.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Default geometric dark CornerCut banner when no custom cover photo is set.
class _DefaultBannerPainter extends CustomPainter {
  const _DefaultBannerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Deep forest-void gradient base
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0E231D),
            Color(0xFF101319),
            Color(0xFF17131A),
          ],
        ).createShader(Offset.zero & size),
    );

    // Subtle precision coordinate grid
    final gridPaint = Paint()
      ..color = AppTheme.borderStrong.withValues(alpha: 0.35)
      ..strokeWidth = 1;
    const double step = 28;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Subtle diagonal chamfered mint accent wedge on top right
    final wedge = Path()
      ..moveTo(size.width * 0.68, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.72)
      ..close();
    canvas.drawPath(
      wedge,
      Paint()..color = AppTheme.primary.withValues(alpha: 0.08),
    );
    canvas.drawLine(
      Offset(size.width * 0.68, 0),
      Offset(size.width, size.height * 0.72),
      Paint()
        ..color = AppTheme.primary.withValues(alpha: 0.28)
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _DefaultBannerPainter oldDelegate) => false;
}
