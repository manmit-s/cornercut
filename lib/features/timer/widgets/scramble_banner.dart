import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/core/widgets/chunky_button.dart';
import 'package:chronospin/features/timer/scramble_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Formats a scramble into lines of 5 moves for readability (`UI-FLOW.md` §4).
String formatScrambleInGroupsOfFive(String scramble) {
  final moves = scramble
      .trim()
      .split(RegExp(r'\s+'))
      .where((m) => m.isNotEmpty)
      .toList();
  if (moves.isEmpty) {
    return '';
  }
  final lines = <String>[];
  for (int i = 0; i < moves.length; i += 5) {
    final end = (i + 5 < moves.length) ? i + 5 : moves.length;
    lines.add(moves.sublist(i, end).join('  '));
  }
  return lines.join('\n');
}

/// Displays the current 3x3 scramble, loading placeholder, or retry prompt on error.
class ScrambleBanner extends ConsumerWidget {
  const ScrambleBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scrambleAsync = ref.watch(scrambleControllerProvider);

    return scrambleAsync.when(
      loading: () => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppTheme.space16),
        child: Text(
          'Getting scramble…',
          textAlign: TextAlign.center,
          style: AppTheme.labelStyle,
        ),
      ),
      error: (_, _) => Container(
        padding: const EdgeInsets.all(AppTheme.space16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Couldn't create a scramble.",
              textAlign: TextAlign.center,
              style: AppTheme.bodyStyle,
            ),
            const SizedBox(height: AppTheme.space16),
            ChunkyButton(
              variant: ChunkyButtonVariant.secondary,
              height: AppTheme.minTouchTarget,
              expand: false,
              onPressed: () {
                ref.read(scrambleControllerProvider.notifier).loadNext();
              },
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
      data: (scramble) => Semantics(
        label: 'Scramble: $scramble',
        child: Text(
          formatScrambleInGroupsOfFive(scramble),
          textAlign: TextAlign.center,
          style: AppTheme.scrambleStyle,
        ),
      ),
    );
  }
}
