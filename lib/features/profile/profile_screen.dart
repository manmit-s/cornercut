import 'dart:io';

import 'package:chronospin/app.dart';
import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/core/utils/time_formatter.dart';
import 'package:chronospin/core/widgets/chunky_button.dart';
import 'package:chronospin/data/models/solve.dart';
import 'package:chronospin/data/repositories/database_providers.dart';
import 'package:chronospin/features/profile/profile_providers.dart';
import 'package:chronospin/features/profile/widgets/edit_profile_dialog.dart';
import 'package:chronospin/features/profile/widgets/solve_detail_sheet.dart';
import 'package:chronospin/features/timer/timer_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

/// Local Profile, bests, day-grouped history, and Inspection setting (`SPEC.md` §4, `UI-FLOW.md` §4).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(profileViewDataProvider);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final avatarPath = data.profile.avatarPath;
    final hasAvatar = avatarPath != null && File(avatarPath).existsSync();

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppTheme.screenPadding),
          children: [
            Semantics(
              button: true,
              label: 'Edit profile',
              excludeSemantics: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
                onTap: () {
                  showDialog<void>(
                    context: context,
                    builder: (_) =>
                        EditProfileDialog(initialProfile: data.profile),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(AppTheme.space16),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: AppTheme.space24,
                        backgroundColor: AppTheme.surfaceRaised,
                        backgroundImage:
                            hasAvatar ? FileImage(File(avatarPath)) : null,
                        child: hasAvatar
                            ? null
                            : Text(
                                data.profile.initial,
                                style: AppTheme.titleStyle,
                              ),
                      ),
                      const SizedBox(width: AppTheme.space16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              data.profile.displayName,
                              style: AppTheme.titleStyle,
                            ),
                            const SizedBox(height: AppTheme.space8 / 2),
                            Text('Tap to edit', style: AppTheme.labelStyle),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.edit_outlined,
                        color: AppTheme.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppTheme.space16),
            Row(
              children: [
                Expanded(
                  child: _ProfileStatCard(
                    label: 'Streak',
                    value: '${data.streakDays}',
                    valueColor: AppTheme.streak,
                    leading: Lottie.asset(
                      AppTheme.streakFlameLottie,
                      width: AppTheme.space24,
                      height: AppTheme.space24,
                      animate: !reduceMotion && data.streakDays > 0,
                    ),
                  ),
                ),
                const SizedBox(width: AppTheme.space8),
                Expanded(
                  child: _ProfileStatCard(
                    label: 'Best single',
                    value: data.summary.bestSingle.format(),
                    valueColor: data.summary.bestSingle.isDnf
                        ? AppTheme.holding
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
                    label: 'Best Ao5',
                    value: data.summary.bestAo5.format(),
                    valueColor: data.summary.bestAo5.isDnf
                        ? AppTheme.holding
                        : AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(width: AppTheme.space8),
                Expanded(
                  child: _ProfileStatCard(
                    label: 'Best Ao12',
                    value: data.summary.bestAo12.format(),
                    valueColor: data.summary.bestAo12.isDnf
                        ? AppTheme.holding
                        : AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space24),
            Text('Settings', style: AppTheme.labelStyle),
            const SizedBox(height: AppTheme.space8),
            Card(
              child: SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.space16,
                  vertical: AppTheme.space8 / 2,
                ),
                title: Text('Inspection', style: AppTheme.bodyStyle),
                subtitle: Text(
                  '15-second WCA countdown before starting',
                  style: AppTheme.labelStyle,
                ),
                value: data.inspectionEnabled,
                activeThumbColor: AppTheme.primary,
                onChanged: (enabled) {
                  ref
                      .read(settingsRepositoryProvider)
                      .setInspectionEnabled(enabled);
                },
              ),
            ),
            const SizedBox(height: AppTheme.space24),
            Text('History', style: AppTheme.labelStyle),
            const SizedBox(height: AppTheme.space8),
            if (data.historyGroups.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppTheme.space24),
                child: Column(
                  children: [
                    Lottie.asset(
                      AppTheme.emptyStateLottie,
                      width: 88,
                      height: 88,
                      animate: !reduceMotion,
                    ),
                    const SizedBox(height: AppTheme.space8),
                    Text(
                      'Solve your first scramble to start your history.',
                      textAlign: TextAlign.center,
                      style: AppTheme.labelStyle,
                    ),
                    const SizedBox(height: AppTheme.space16),
                    ChunkyButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          buildAppRoute(const TimerScreen()),
                        );
                      },
                      child: const Text('Start solving'),
                    ),
                  ],
                ),
              )
            else
              for (final group in data.historyGroups) ...[
                Padding(
                  padding: const EdgeInsets.only(
                    top: AppTheme.space16,
                    bottom: AppTheme.space8,
                  ),
                  child: Text(group.label, style: AppTheme.labelStyle),
                ),
                for (final solve in group.solves) ...[
                  _HistorySolveTile(
                    solve: solve,
                    onTap: () => showSolveDetailSheet(context, solve.id),
                  ),
                  const SizedBox(height: AppTheme.space8),
                ],
              ],
          ],
        ),
      ),
    );
  }
}

class _ProfileStatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final Widget? leading;

  const _ProfileStatCard({
    required this.label,
    required this.value,
    required this.valueColor,
    this.leading,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppTheme.labelStyle),
            const SizedBox(height: AppTheme.space8),
            Row(
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: AppTheme.space8 / 2),
                ],
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      style: AppTheme.titleStyle.copyWith(
                        fontFamily: AppTheme.monoFontFamily,
                        color: valueColor,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HistorySolveTile extends StatelessWidget {
  final Solve solve;
  final VoidCallback onTap;

  const _HistorySolveTile({
    required this.solve,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final formatted = formatSingle(solve.rawMs, solve.penalty);
    final timeOfDay = DateFormat('HH:mm').format(solve.createdAt.toLocal());

    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppTheme.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.space16,
              vertical: AppTheme.space8,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  formatted,
                  style: AppTheme.monoBodyStyle.copyWith(
                    color: solve.penalty == SolvePenalty.dnf
                        ? AppTheme.holding
                        : AppTheme.textPrimary,
                  ),
                ),
                Text(timeOfDay, style: AppTheme.labelStyle),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
