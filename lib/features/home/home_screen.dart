import 'dart:io';

import 'package:chronospin/app.dart';
import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/core/utils/time_formatter.dart';
import 'package:chronospin/core/widgets/chunky_button.dart';
import 'package:chronospin/data/models/profile.dart';
import 'package:chronospin/data/models/solve.dart';
import 'package:chronospin/features/home/home_providers.dart';
import 'package:chronospin/features/profile/profile_screen.dart';
import 'package:chronospin/features/profile/widgets/solve_detail_sheet.dart';
import 'package:chronospin/features/timer/timer_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

/// Phase 1 Home screen (`SPEC.md` §4, `UI-FLOW.md` §4).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(homeViewDataProvider);
    final now = ref.watch(homeNowProvider)();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final ao5Stat = data.summary.currentAo5.stat;
    final ao5Items = data.summary.currentAo5.items;
    final breakdownText = ao5Items
        .map((item) => item.isDropped ? '(${item.display})' : item.display)
        .join(' ');
    final remainingForAo5 = 5 - data.totalSolves;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text('CornerCut', style: AppTheme.titleStyle),
                    ),
                  ),
                  const SizedBox(width: AppTheme.space8),
                  Semantics(
                    label: 'Streak ${data.streakDays} days',
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.space8,
                        vertical: AppTheme.space8 / 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius:
                            BorderRadius.circular(AppTheme.cornerRadius),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Lottie.asset(
                            AppTheme.streakFlameLottie,
                            width: AppTheme.space24,
                            height: AppTheme.space24,
                            animate: !reduceMotion && data.streakDays > 0,
                          ),
                          const SizedBox(width: AppTheme.space8 / 2),
                          Text(
                            '${data.streakDays}',
                            style: AppTheme.monoBodyStyle.copyWith(
                              color: AppTheme.streak,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.space8),
                  _ProfileAvatarButton(
                    profile: data.profile,
                    onTap: () {
                      Navigator.of(context).push(
                        buildAppRoute(const ProfileScreen()),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.space16),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppTheme.space16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Current Ao5', style: AppTheme.labelStyle),
                              const SizedBox(height: AppTheme.space8),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  ao5Stat.format(),
                                  style: AppTheme.heroStatStyle.copyWith(
                                    color: ao5Stat.isDnf
                                        ? AppTheme.holding
                                        : AppTheme.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppTheme.space8),
                              if (data.totalSolves >= 5)
                                Text(
                                  breakdownText,
                                  style: AppTheme.labelStyle.copyWith(
                                    fontFamily: AppTheme.monoFontFamily,
                                  ),
                                )
                              else
                                Text(
                                  '$remainingForAo5 more ${remainingForAo5 == 1 ? 'solve' : 'solves'} for your first Ao5',
                                  style: AppTheme.labelStyle,
                                ),
                              const SizedBox(height: AppTheme.space16),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      'Best single',
                                      style: AppTheme.labelStyle,
                                    ),
                                  ),
                                  const SizedBox(width: AppTheme.space8),
                                  Text(
                                    data.summary.bestSingle.format(),
                                    style: AppTheme.monoBodyStyle.copyWith(
                                      color: data.summary.bestSingle.isDnf
                                          ? AppTheme.holding
                                          : AppTheme.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppTheme.space24),
                      if (data.recentSolves.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppTheme.space24,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Lottie.asset(
                                AppTheme.emptyStateLottie,
                                width: 88,
                                height: 88,
                                animate: !reduceMotion,
                              ),
                              const SizedBox(height: AppTheme.space8),
                              Text(
                                'No solves yet. Your times will show up here.',
                                textAlign: TextAlign.center,
                                style: AppTheme.labelStyle,
                              ),
                            ],
                          ),
                        )
                      else ...[
                        Text('Recent solves', style: AppTheme.labelStyle),
                        const SizedBox(height: AppTheme.space8),
                        for (final solve in data.recentSolves) ...[
                          _RecentSolveTile(
                            solve: solve,
                            now: now,
                            onTap: () => showSolveDetailSheet(context, solve.id),
                          ),
                          const SizedBox(height: AppTheme.space8),
                        ],
                      ],
                    ],
                  ),
                ),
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
        ),
      ),
    );
  }
}

class _ProfileAvatarButton extends StatelessWidget {
  final Profile profile;
  final VoidCallback onTap;

  const _ProfileAvatarButton({
    required this.profile,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final avatarPath = profile.avatarPath;
    final hasFile = avatarPath != null && File(avatarPath).existsSync();

    return Semantics(
      button: true,
      label: 'Profile',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.minTouchTarget / 2),
        child: SizedBox(
          width: AppTheme.minTouchTarget,
          height: AppTheme.minTouchTarget,
          child: Center(
            child: CircleAvatar(
              radius: AppTheme.space16,
              backgroundColor: AppTheme.surfaceRaised,
              backgroundImage: hasFile ? FileImage(File(avatarPath)) : null,
              child: hasFile
                  ? null
                  : Text(
                      profile.initial,
                      style: AppTheme.bodyStyle,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RecentSolveTile extends StatelessWidget {
  final Solve solve;
  final DateTime now;
  final VoidCallback onTap;

  const _RecentSolveTile({
    required this.solve,
    required this.now,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final formatted = formatSingle(solve.rawMs, solve.penalty);
    final age = formatRelativeTime(solve.createdAt, now);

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
                const SizedBox(width: AppTheme.space8),
                Flexible(
                  child: Text(
                    age,
                    textAlign: TextAlign.end,
                    style: AppTheme.labelStyle,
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
